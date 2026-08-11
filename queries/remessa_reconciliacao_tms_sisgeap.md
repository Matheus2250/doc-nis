# Query: Reconciliação de Remessas TMS × SISGEAP (Demandas de Remessa)

> Arquivo: `queries\sql\remessa_reconciliacao_tms_sisgeap.sql`
> Uso: resolver **demandas de remessa** — comparar o que a TMS (TopSaúde) enviou/processou
> contra o que o SISGEAP (faturamento) registrou, para uma conta/contratado, e identificar
> situação, valores (informado × calculado × glosa), **recursos** (reversões/vinculadas) e
> **devoluções** de remessa.

---

## 1. Objetivo

Para um contratado (`Nrocontratado`), a query monta o "espelho" de cada remessa
nos **dois sistemas** lado a lado:

| Lado | Origem | O que representa |
|---|---|---|
| **TS** (TMS) | `bronze.ts_ctm_nr_contas` | Contas de remessa registradas na TMS (extrato de NR) |
| **SISGEAP** | `prata.faturamento_consolidado` | Remessas faturadas/pagas no SISGEAP |

O par é feito pela **GSP** (Número de Guia de Solicitação de Pagamento), o
identificador comum: no SISGEAP a GSP já existe (`faturamento_consolidado.Nrogsp`);
na TMS ela é **derivada**: `Nrogsp = cod_ts_conta + 6000000000`.

O resultado permite responder, por exemplo:
- "A remessa X existe nos dois lados? Quais os valores de cada lado?"
- "Por que a conta não foi paga?" → situação no SISGEAP (`Aguardando Liberação`,
  `Processando Liberação`, `Remessa quitada (Pago)`, `Sem Finalização`, ...)
- "A conta foi estornada/revertida?" → `Tem_Recurso` + colunas `*Rec*`
- "A remessa foi devolvida?" → `dt_devolucao` / `obs_devolucao`

---

## 2. Fluxo geral (CTEs)

```
ts_ctm_nr_contas (TMS)                     faturamento_consolidado (SISGEAP)
│  cod_ts_conta + 6000000000 = Nrogsp      │  nrotpogsp <> 18  (remessas diretas)
│  cod_ts_conta_srcrev IS NULL (originais) │  + TI028 / TI029 / TI026
│  + ts_ctm_nr / ts_situacao_remessa       │
│  + ts_prestador_servico                  ▼
▼                                          SISGEAP (situação via CASE)
TS ────────────────────────────────► SOMA_TS (agrega por nrogsp+remessa+situação)
                                          SOMA_S
                                                    │
                          FINAL = SOMA_TS FULL JOIN SOMA_S ON nrogsp
                                                    │
        ┌───────────────────────────────┬───────────┴───────────────┐
        ▼                               ▼                           ▼
Recurso_Geap (nrotpogsp=18,           Recurso_TMS (conta com      Devolvidas (ts_ctm_nr
agrupado por NroGspVinculada)         cod_ts_conta_srcrev)        com dt_devolucao)
        │                               │                           │
        └──────────────► SELECT final (joins de enriquecimento:
                         F1 dims SISGEAP, C dims TMS, D024 nome do contratado)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_ctm_nr_contas` | bronze | Contas TMS (origem de tudo do lado TS); `cod_ts_conta_srcrev` distingue conta original × reversão | 21.167.447 |
| `ts_ctm_nr` | bronze | Remessa NR: situação (`ind_situacao`), `ind_uso` ('A' ativa / 'R' revisada), `dt_devolucao`, `obs_devolucao`, `num_grd_srcrev`, `data_solicitacao_rev` | 2.042.831 |
| `ts_situacao_remessa` | bronze | Dicionário `ind_situacao` → `nome_situacao` (52 status) | 52 |
| `ts_prestador_servico` | bronze | Traduz `cod_prestador_ts` → `cod_prestador` (nrocontratado) | 95.608 |
| `faturamento_consolidado` | prata | Remessas SISGEAP; `nrotpogsp` separa remessa direta (≠18) de recurso (18); `NroGspVinculada` aponta a GSP original | ~226M |
| `geap_ti026_recepcao_tercerizada` | bronze | Recepção de guia finalizada (terceirizada) — usado na lógica de situação | — |
| `geap_ti028_guia_finalizada_tercerizada` | bronze | Guia finalizada × protocolo externo (`NroProtocoloExterno`) | — |
| `geap_ti029_batimento_remessa_tms` | bronze | **Batimento** remessa TMS ↔ GSP (materializa o mapa `cod_ts_conta`/`nrogsp`/`num_grd`) | — |
| `geap_d024_contratado` | bronze | Dados cadastrais do contratado → `nmecontratado` | — |

> As tabelas `ts_*`/`geap_ti*`/`geap_d024` possuem documentação própria em
> `bronze\` (seção "Domínio ts/remessa TMS" do índice).

---

## 4. A "chave de ouro": `Nrogsp = cod_ts_conta + 6000000000`

- O SISGEAP trabalha com **GSP numérica** (`faturamento_consolidado.Nrogsp`).
- A TMS trabalha com `cod_ts_conta`; a ponte é o **offset fixo 6.000.000.000**
  (`CAST((cod_ts_conta + 6000000000) AS BIGINT)`).
- O batimento oficial entre os dois mundos já está materializado em
  `geap_ti029_batimento_remessa_tms` (`cod_ts_conta`, `nrogsp`, `num_grd`,
  `mes_ano_ref`, valores informado/aprovado/glosa). Nota: no CTE `SISGEAP` a
  query faz LEFT JOIN com a TI029 **mas não usa nenhuma coluna dela** (join morto).

---

## 5. CTE a CTE

### `TS` — contas originais no TMS
- `ts_ctm_nr_contas` com `cod_ts_conta_srcrev IS NULL` (só contas **originais**; contas
  de recurso saem daqui e entram em `Recurso_TMS`).
- Filtro principal: `c.cod_prestador IN ('20034750')` (**parâmetro do contratado**).
- Traduções: `num_grd` (remessa) via `ts_ctm_nr` + `ts_situacao_remessa` (situação);
  `cod_prestador_ts` → `cod_prestador` via `ts_prestador_servico`.
- `NroProtocolo` e `DtaQuitada` recebem `NULL` (não existem na TMS).
- **Código morto**: a subquery `src` (contas de recurso) é LEFT JOINada mas nunca
  filtrada nem selecionada — não altera o resultado.

### `SISGEAP` — remessas diretas no SISGEAP
- `faturamento_consolidado` com `nrotpogsp <> 18` (exclui recursos/vinculadas) e
  `F.Nrocontratado IN (20034750)`.
- LEFT JOINs: `geap_ti028` (guia finalizada), `geap_ti029` (batimento — não usado) e
  `geap_ti026` (recepção — usado no CASE de situação).
- Situação derivada por CASE (ver §7).

### `SOMA_S` / `SOMA_TS` — agregação
- `GROUP BY (nrogsp, remessa, situação)` com `SUM` de `VlrInformado`, `VlrCalculado`,
  `Glosa`. Uma GSP com várias remessas/situações vira várias linhas.

### `FINAL` — o espelho
- `SOMA_TS FULL JOIN SOMA_S ON nrogsp`:
  - **Par** → GSP existe nos dois sistemas (valores coalescem).
  - **Só TS** → GSP na TMS sem correspondência no SISGEAP (não faturada/ainda não enviada).
  - **Só SISGEAP** → GSP no SISGEAP sem correspondência na TMS.

### `Recurso_Geap_1` / `Recurso_Geap` — recursos vistos pelo SISGEAP
- `faturamento_consolidado` com **`nrotpogsp = 18`** (contas de recurso/vinculadas).
- Agrupado por `NroGspVinculada` (a GSP **original** que gerou o recurso) e depois
  agregado com `array_join(array_agg(DISTINCT ...), ' | ')` — uma GSP original pode
  ter **vários** recursos; os valores são somados.
- Situação reusa o mesmo CASE do `SISGEAP`, com acentos removidos nos rótulos.

### `Recurso_TMS` — recursos vistos pelo TMS
- Contas com `cod_ts_conta_srcrev IS NOT NULL` (a conta de recurso aponta para a
  conta original via `cod_ts_conta_srcrev`).
- Agrupado por `cod_ts_conta_srcrev + 6000000000` (a GSP original).
- **Glosa TMS calculada na query**: `SUM(val_informado_revisao) − SUM(val_total_aprovado_dif)`.
- `TRANSLATE` remove acentos das situações.

### `Devolvidas` — remessas devolvidas
- `ts_ctm_nr` com `ind_uso = 'A'` e `dt_devolucao IS NOT NULL`; self-join com a
  revisão (`ind_uso = 'R'`) via `num_grd`/`cod_prestador`; `row_number()` por
  `data_solicitacao_rev DESC` pega a **última revisão**.

### `SELECT` final
Enriquece com: `F1` (dims do SISGEAP: protocolo, data entrada, data quitação),
`C` (dims da TMS: contratado, remessa, data), `D024` (nome do contratado),
e monta as colunas de recurso/devolução (§8).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `c.cod_prestador IN ('20034750')` | CTE `TS` | **hardcoded** — trocar pelo contratado da demanda (nota: string no TS vs inteiro no SISGEAP) |
| `F.Nrocontratado IN (20034750)` | CTE `SISGEAP` | idem, inteiro |
| `nrolote IN (...)` (~80 valores) | comentado | restringir por remessa específica no lado SISGEAP |
| `CAST(CTM.num_grd AS INT) IN (...)` (~28 valores) | comentado | restringir por remessa específica no lado TS |
| `COALESCE(F1.dtaentrada, C.dtaentrada) >= '2024-01-01'` | comentado | limite de data — **recomendado para não varrer o histórico inteiro** |

---

## 7. Regra de negócio — Situação da remessa (CASE)

Avaliada por prioridade (a 1ª condição verdadeira vence):

| # | Condição | Situação |
|---|---|---|
| 1 | `TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL` **ou** `F.Tabela = 'Controle de Guias'` | `Aguardando Liberação` |
| 2 | `TI026.StaTransferido = 0` (com guia) **ou** (`Tabela IN ('FATURAMENTO','FATURAMENTO_OK')` e `Dtaquitada IS NULL`) | `Processando Liberação` |
| 3 | `TI026.StaTransferido = 1` com `UserId` e `DtaIntegracao` **ou** `Tabela = 'GUIA_QUITADA'` **ou** `Dtaquitada IS NOT NULL` | `Remessa quitada (Pago)` |
| 4 | `TI026.NroGuiaFinalizada IS NULL` | `Sem Finalização` |
| 5 | `TI026.StaTransferido = 1` com `UserId NULL` e `DtaIntegracao` preenchida | `Remessa Automática` |
| 6 | resto | `Situação não Prevista` |

Resumo do fluxo de negócio: **Controle de Guias** → **FATURAMENTO** → **GUIA_QUITADA**;
a TI026 marca o estado de transferência (`StaTransferido`) para a terceirizada.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Nrocontratado`, `nmecontratado` | Prestador (coalesce TS/SISGEAP) e nome via D024 |
| `nroprotocolo`, `Nrolote`, `NroGsp` | Identificação da remessa/GSP |
| `Dtaentrada`, `DtaQuitada` | Datas (`substr(...,1,10)` normaliza p/ `yyyy-MM-dd`) |
| `VlrInformado`, `VlrCalculado`, `Glosa` | Valores do lado presente (coalesce TS/SISGEAP) |
| `Situacao_Sisgeap` | Situação do CASE (lado SISGEAP) |
| `SituacaoTMS` | `'Devolvida'` se houver devolução; senão situação TMS sem acentos |
| `Tem_Recurso` | `'S'` se há recurso no SISGEAP **ou** na TMS; `'N'` caso contrário |
| `NroGspRecSIGEAP`, `RemessaRecSIGEAP`, `Situacao_Rec_Sisgeap`, `DtaQuitada_Rec` | Recurso(s) do lado SISGEAP (`|`-separados) |
| `NroGspRecTMS`, `RemessaRecTMS`, `Situacao_Rec_TMS`, `dtaentrada_ReC` | Recurso(s) do lado TMS (`|`-separados) |
| `VlrInformado_Rec`, `VlrCalculado_Rec`, `VlrGlosa_Rec` | Valores do recurso (coalesce SISGEAP/TMS) |
| `dt_devolucao`, `obs_devolucao` | Devolução da remessa TMS (última revisão) |

---

## 9. Cuidados e limitações

1. **Full join só por GSP**: uma GSP com N remessas gera N×M pares quando os dois
   lados têm remessas diferentes (a remessa em si não participa do join). Use
   `NroLote`/`Nrolote` para cruzar a demanda específica.
2. **Filtro de remessa precisa ser aplicado nas duas pontas** (TS e SISGEAP)
   ou aceitar linhas só-TS/só-SISGEAP no resultado.
3. **`Recurso_*` agregam a GSP inteira**: se a GSP original tem várias remessas e uma
   delas gerou recurso, as colunas de recurso aparecem em todas as linhas daquela GSP.
4. **Valores com `CAST(AS DECIMAL(12,2))`** podem truncar totais muito grandes no
   lado SISGEAP (não em `Recurso_*`, que usa DECIMAL(18,2)).
5. **Tipos divergentes** (cast implícito): `num_grd` é `varchar` em `ts_ctm_nr` mas
   inteiro em `ts_ctm_nr_contas`; `cod_ts_conta` é `decimal(38,18)` (conteúdo inteiro);
   `cod_prestador` é string no TS e inteiro no SISGEAP.
6. **Joins mortos**: `src` no CTE `TS` e `TI029` no CTE `SISGEAP` (e o LEFT JOIN em
   `Devolvidas` não filtra nada) — inofensivos, mas indicam evolução futura
   (a TI029 é o batimento oficial e pode substituir o offset `+6000000000`).
7. **Custo**: sem filtro de data, varre `faturamento_consolidado` inteiro (~226M
   linhas) + `ts_ctm_nr_contas` (21M). **Ativar sempre** o filtro `dtaentrada`/`nrolote`.
8. **`SituacaoTMS`**: sem a devolução, é a situação da conta TS — situação *final*
   da remessa TMS (aprovado/glosa) só é visível pelos valores `VlrCalculado`/`Glosa`.

---

## 10. Como usar numa demanda

1. Substitua `'20034750'` / `20034750` pelo `Nrocontratado` da demanda (3 ocorrências).
2. Se a demanda for de remessa específica: descomente `nrolote IN (...)` (SISGEAP)
   e/ou `num_grd IN (...)` (TS) — ou faça o filtro numa consulta externa `WHERE ...`.
3. Descomente o filtro de data `>= 'AAAA-MM-DD'` (evita scan do histórico todo).
4. Leia o resultado:
   - `NroGsp` só de um lado (`Situacao_Sisgeap` NULL ou `SituacaoTMS` NULL) → remessa
     não chegou/ainda não consta no outro sistema.
   - `Tem_Recurso = 'S'` → conferir as colunas `*Rec*` para localizar a reversão.
   - `SituacaoTMS = 'Devolvida'` → ler `obs_devolucao`.
   - `VlrInformado ≠ VlrCalculado` → há glosa; comparar com o lado oposto.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da tabela central SISGEAP
- `relações\despesa.md` — junções de faturamento (incl. `faturamento_consolidado ↔ guia`, remessa)
- `prata\guia_prestador.md`, `prata\remessa.md` — contexto das remessas no SISGEAP
- `bronze\inpart\...` — não relacionado (terceirizadas INPART), mencionado apenas para não confundir com a TI028/29
