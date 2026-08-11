# Query: Análise de Remessas — Espelho SISGEAP × TMS (final)

> Arquivo: `queries\Query's\Análise remessas - final sigeapxtms.txt`
> Uso: comparar remessas da TMS (TopSaúde) com o SISGEAP (faturamento) para um
> **contratado** — situação, valores (informado × calculado × glosa), recursos/
> reversões e devoluções. Versão "final" da reconciliação, com o contratado
> `27002110` fixado no WHERE.

---

## 1. Objetivo

Para o contratado `27002110`, a query monta o "espelho" de cada GSP/remessa nos
dois sistemas lado a lado:

| Lado | Origem | O que representa |
|---|---|---|
| **TS** (TMS) | `bronze.ts_ctm_nr_contas` | Contas de remessa registradas na TMS (extrato de NR) |
| **SISGEAP** | `prata.faturamento_consolidado` | Remessas faturadas/pagas no SISGEAP |

A ponte entre os mundos é a **GSP numérica**: no SISGEAP já existe
(`F.Nrogsp`); na TMS é derivada com o offset fixo `cod_ts_conta + 6000000000`.

O resultado permite responder:
- "A remessa X existe nos dois lados? Quais os valores de cada lado?"
- "Qual a situação da conta no SISGEAP?" (`Aguardando Liberação`, `Processando Liberação`, `Remessa quitada (Pago)`, `Sem Finalização`, ...)
- "A conta foi estornada/revertida?" → `Tem_Recurso` + colunas `*Rec*` (SIGEAP e TMS)
- "A remessa foi devolvida?" → `dt_devolucao` / `obs_devolucao`

---

## 2. Fluxo geral (CTEs)

```
ts_ctm_nr_contas (TMS)                     faturamento_consolidado (SISGEAP)
│  cod_ts_conta + 6000000000 = Nrogsp      │  nrotpogsp <> 18 (remessas diretas)
│  cod_ts_conta_srcrev IS NULL (originais) │  + TI028 / TI029 / TI026
│  + ts_ctm_nr / ts_situacao_remessa       ▼
│  + ts_prestador_servico                  SISGEAP (situação via CASE)
▼
TS ─────────────────────────────► SOMA_TS (agrega por nrogsp+remessa+situação)
                                  SOMA_S
                                         │
                   FINAL = SOMA_TS FULL JOIN SOMA_S ON nrogsp
                                         │
        ┌────────────────────────────────┴─────────────────┐
        ▼                                                  ▼
Recurso_Geap (nrotpogsp=18, agrupado   Recurso_TMS (conta com
por NroGspVinculada)                   cod_ts_conta_srcrev)
Devolvidas (ts_ctm_nr com dt_devolucao)                    │
        └────────────► SELECT final (joins F1/C dims + D024 nome)
                       WHERE coalesce(Nrocontratado) = 27002110
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_ctm_nr_contas` | bronze | Contas TMS; `cod_ts_conta_srcrev` distingue original × reversão | 21.167.447 |
| `ts_ctm_nr` | bronze | Remessa NR: situação, `ind_uso`, `dt_devolucao`, `obs_devolucao`, `data_solicitacao_rev` | 2.042.831 |
| `ts_situacao_remessa` | bronze | Dicionário `ind_situacao` → `nome_situacao` | 52 |
| `ts_prestador_servico` | bronze | Traduz `cod_prestador_ts` → `cod_prestador` (nrocontratado) | 95.608 |
| `faturamento_consolidado` | prata | Remessas SISGEAP; `nrotpogsp` separa remessa direta (≠18) de recurso (18) | ~226M |
| `geap_ti026_recepcao_tercerizada` | bronze | Recepção de guia (terceirizada) — usado no CASE de situação | — |
| `geap_ti028_guia_finalizada_tercerizada` | bronze | Guia finalizada × protocolo externo — join morto | — |
| `geap_ti029_batimento_remessa_tms` | bronze | Batimento remessa TMS ↔ GSP — join morto | — |
| `geap_d024_contratado` | bronze | Nome do contratado (`nmecontratado`) | — |

> As tabelas `ts_*`/`geap_ti*`/`geap_d024` possuem documentação própria em
> `bronze\` (seção "Domínio ts/remessa TMS").

---

## 4. Chave de junção: `Nrogsp = cod_ts_conta + 6000000000`

- SISGEAP trabalha com GSP numérica (`faturamento_consolidado.Nrogsp`).
- TMS trabalha com `cod_ts_conta`; a ponte é o offset fixo 6.000.000.000
  (`CAST((cod_ts_conta + 6000000000) AS BIGINT)`).
- O batimento oficial já está materializado em `geap_ti029_batimento_remessa_tms`
  (não utilizado na prática — join morto).

---

## 5. Detalhamento (CTE a CTE)

### `TS` — contas originais no TMS
- `ts_ctm_nr_contas` com `cod_ts_conta_srcrev IS NULL` (só originais; contas de
  recurso entram em `Recurso_TMS`).
- Traduções: `ts_ctm_nr` (remessa) + `ts_situacao_remessa` (situação) +
  `ts_prestador_servico` (prestador).
- `NroProtocolo` e `DtaQuitada` recebem `NULL` (não existem na TMS).
- Coluna extra `ind_situacao` selecionada mas não usada no final.
- **Código morto**: a subquery `src` (contas de recurso) é LEFT JOINada mas nunca
  usada — não altera o resultado.

### `SISGEAP` — remessas diretas no SISGEAP
- `faturamento_consolidado` com `nrotpogsp <> 18` (exclui recursos/vinculadas).
- LEFT JOINs: `geap_ti028` e `geap_ti029` — **joins mortos** (nenhuma coluna usada);
  `geap_ti026` — usado no CASE de situação.
- Situação derivada por CASE (ver §7).

### `SOMA_S` / `SOMA_TS` — agregação
- `GROUP BY (nrogsp, remessa, situação)` com `SUM` de `VlrInformado`, `VlrCalculado`,
  `VlrGlosa`. Uma GSP com várias remessas/situações vira várias linhas.

### `FINAL` — o espelho
- `SOMA_TS FULL JOIN SOMA_S ON nrogsp`:
  - **Par** → GSP nos dois sistemas (valores coalescem no SELECT final).
  - **Só TS** → GSP na TMS sem correspondência no SISGEAP.
  - **Só SISGEAP** → GSP no SISGEAP sem correspondência na TMS.

### `Recurso_Geap_1` / `Recurso_Geap` — recursos vistos pelo SISGEAP
- `faturamento_consolidado` com `nrotpogsp = 18` (contas de recurso/vinculadas).
- Agrupado por `NroGspVinculada` (a GSP original) e depois agregado com
  `array_join(array_agg(DISTINCT ...), ' | ')` — uma GSP original pode ter vários
  recursos; valores somados.
- Situação reusa o mesmo CASE do `SISGEAP`, sem acentos nos rótulos.

### `Recurso_TMS` — recursos vistos pelo TMS
- Contas com `cod_ts_conta_srcrev IS NOT NULL` (apontam a conta original).
- Agrupado por `cod_ts_conta_srcrev + 6000000000` (GSP original).
- **Glosa calculada na query**: `SUM(val_informado_revisao) − SUM(val_total_aprovado_dif)`.
- `TRANSLATE` remove acentos das situações.

### `Devolvidas` — remessas devolvidas
- `ts_ctm_nr` com `ind_uso = 'A'` e `dt_devolucao IS NOT NULL`; self-join com a
  revisão (`ind_uso = 'R'`) via `num_grd`/`cod_prestador`; `row_number()` por
  `data_solicitacao_rev DESC` pega a última revisão. **Os joins (b, c, R, b1) não
  influenciam a seleção** — apenas `A.dt_devolucao`, `A.obs_devolucao` e `num_grd`.

### `SELECT` final
- Enriquece com `F1` (dims do SISGEAP), `C` (dims da TMS) e `D024` (nome do
  contratado) e monta as colunas de recurso/devolução (§8).
- **Filtro hardcoded**: `WHERE coalesce(F1.Nrocontratado, C.Nrocontratado) = 27002110`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `cod_ts_conta_srcrev IS NULL` | CTE `TS` | hardcoded — só contas originais |
| `F.nrotpogsp <> 18` | CTE `SISGEAP` | hardcoded — só remessas diretas |
| `coalesce(F1.Nrocontratado, C.Nrocontratado) = 27002110` | SELECT final | **hardcoded** — trocar pelo contratado da demanda |
| `c.cod_prestador IN ('27002110')` | comentado (TS) | restringir por prestador no lado TS (string) |
| `CAST(CTM.num_grd AS INT) IN (10943585)` | comentado (TS) | restringir por remessa no lado TS |
| `F.Nrocontratado IN (27002110)` | comentado (SISGEAP) | restringir por prestador no lado SISGEAP (inteiro) |
| `nrolote IN (10943585)` | comentado (SISGEAP) | restringir por remessa no lado SISGEAP |

> **Atenção**: esta versão **não** traz filtro de data (nem comentado) — sem
> restrição de remessa/contratado o scan é do histórico inteiro.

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

No CTE `Recurso_Geap_1` o mesmo CASE é repetido com rótulos sem acento
(`Aguardando Liberacao`, `Processando Liberacao`, ...).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Nrocontratado`, `nmecontratado` | Prestador (coalesce TS/SISGEAP) e nome via D024 |
| `nroprotocolo`, `Nrolote`, `NroGsp` | Identificação da remessa/GSP |
| `Dtaentrada`, `DtaQuitada` | Datas (`substr(...,1,10)` normaliza p/ `yyyy-MM-dd`) |
| `VlrInformado`, `VlrCalculado`, `Glosa` | Valores do lado presente (coalesce TS/SISGEAP) |
| `Situacao_Sisgeap` | Situação do CASE (SISGEAP, sem acentos) |
| `SituacaoTMS` | `'Devolvida'` se houver devolução; senão situação TMS sem acentos |
| `Tem_Recurso` | `'S'` se há recurso no SISGEAP **ou** na TMS; `'N'` caso contrário |
| `NroGspRecSIGEAP`, `RemessaRecSIGEAP`, `Situacao_Rec_Sisgeap`, `DtaQuitada_Rec` | Recurso(s) do lado SISGEAP (`|`-separados) |
| `NroGspRecTMS`, `RemessaRecTMS`, `Situacao_Rec_TMS`, `dtaentrada_ReC` | Recurso(s) do lado TMS (`|`-separados) |
| `VlrInformado_Rec`, `VlrCalculado_Rec`, `VlrGlosa_Rec` | Valores do recurso (coalesce SISGEAP/TMS) |
| `dt_devolucao`, `obs_devolucao` | Devolução da remessa TMS (última revisão) |

---

## 9. Cuidados e limitações

1. **Full join só por GSP**: uma GSP com N remessas gera N×M pares quando os dois
   lados têm remessas diferentes (a remessa não participa do join). Use
   `NroLote`/`Nrolote` para cruzar a demanda específica.
2. **Filtro de remessa precisa ser aplicado nas duas pontas** (TS e SISGEAP) ou
   aceitar linhas só-TS/só-SISGEAP no resultado.
3. **`Recurso_*` agregam a GSP inteira**: se a GSP original tem várias remessas e uma
   gerou recurso, as colunas de recurso aparecem em todas as linhas daquela GSP.
4. **Valores com `CAST(AS DECIMAL(12,2))`** podem truncar totais muito grandes no
   lado SISGEAP (não em `Recurso_*`, que usa DECIMAL(18,2)).
5. **Tipos divergentes** (cast implícito): `num_grd` varchar em `ts_ctm_nr` vs
   inteiro em `ts_ctm_nr_contas`; `cod_ts_conta` é `decimal(38,18)`; `cod_prestador`
   é string no TS e inteiro no SISGEAP.
6. **Joins mortos**: `src` no CTE `TS`, TI028/TI029 no CTE `SISGEAP` e os joins do
   CTE `Devolvidas` (b, c, R, b1) — inofensivos, mas indicam evolução futura
   (a TI029 é o batimento oficial e pode substituir o offset `+6000000000`).
7. **Custo**: sem filtro de data, varre `faturamento_consolidado` inteiro (~226M
   linhas) + `ts_ctm_nr_contas` (21M). Esta versão não tem filtro de data — use
   sempre `nrolote`/`num_grd` ou filtre externamente.
8. **`SituacaoTMS`**: sem devolução, é a situação da conta TS; a situação *final*
   da remessa TMS (aprovado/glosa) só aparece pelos valores `VlrCalculado`/`Glosa`.

---

## 10. Como usar numa demanda

1. Substitua `27002110` (WHERE final e filtros comentados) pelo `Nrocontratado` da
   demanda.
2. Se a demanda for de remessa específica: descomente `nrolote IN (...)` (SISGEAP)
   e/ou `num_grd IN (...)` (TS) — ou faça o filtro numa consulta externa.
3. Leia o resultado:
   - `NroGsp` só de um lado (`Situacao_Sisgeap` NULL ou `SituacaoTMS` NULL) → remessa
     não consta no outro sistema.
   - `Tem_Recurso = 'S'` → conferir as colunas `*Rec*` para localizar a reversão.
   - `SituacaoTMS = 'Devolvida'` → ler `obs_devolucao`.
   - `VlrInformado ≠ VlrCalculado` → há glosa; comparar com o lado oposto.

---

## 11. Referências relacionadas

- `queries\remessa_reconciliacao_tms_sisgeap.md` — versão de referência da mesma
  reconciliação (com filtro de data comentado e mesmo CASE de situação)
- `prata\faturamento_consolidado.md` — estrutura e semântica da tabela central SISGEAP
- `relações\despesa.md` — junções de faturamento (incl. `faturamento_consolidado ↔ guia`, remessa)
- `bronze\ts_ctm_nr_contas.md`, `bronze\ts_ctm_nr.md`, `bronze\ts_situacao_remessa.md`,
  `bronze\ts_prestador_servico.md` — domínio TMS
- `bronze\geap_ti026_recepcao_tercerizada.md`, `bronze\geap_ti028_guia_finalizada_tercerizada.md`,
  `bronze\geap_ti029_batimento_remessa_tms.md`, `bronze\geap_d024_contratado.md` — integrações
