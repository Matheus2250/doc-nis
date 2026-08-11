# Query: Reconcilição de Remessas com Recurso Consolidado ("Calabreso")

> Arquivo: `queries\Query's\Calabreso.txt`
> Uso: espelho TMS × SISGEAP por GSP/remessa, com **recurso consolidado** (SISGEAP
> com prioridade sobre TMS), quantidade e validação de recursos — versão usada para
> rastrear contas com recurso a partir da remessa do recurso (`RemessaRecurso`).

---

## 1. Objetivo

Evolução da reconciliação "final" (`analise_remessas_final_sigeapxtms`), que além
do espelho TMS × SISGEAP:

- Traz colunas do contratado no SISGEAP (`nrolotecontratado`, `nrogspcontratado`).
- Consolida os recursos de **SISGEAP e TMS** em um único bloco
  (`Recurso_Consolidado`) com **prioridade SISGEAP** e `Fonte_Principal`.
- Conta recursos (`Qtd_Recursos`) e valida se o valor do recurso cobre a glosa
  da conta original (`Validacao`).
- Filtra por **remessa do recurso** (`RC.RemessaRecurso = '58472322'` — hardcoded
  na entrega atual).

Permite responder: "a conta X tem recurso? O valor do recurso é maior que a glosa?
De onde veio (SISGEAP ou TopSaúde)? Qual a remessa/GSP/protocolo do recurso?"

---

## 2. Fluxo geral (CTEs)

```
ts_ctm_nr_contas (TMS)                     faturamento_consolidado (SISGEAP)
│  cod_ts_conta + 6000000000 = Nrogsp      │  nrotpogsp <> 18
│  cod_ts_conta_srcrev IS NULL             │  + TI028 / TI029 / TI026
▼                                          ▼
TS ─────────────────────────► SOMA_TS      SISGEAP (CASE de situação)
                              SOMA_S
                                    │
                FINAL = SOMA_TS FULL JOIN SOMA_S ON nrogsp
                                    │
        ┌───────────────────────────┴────────────────────┐
        ▼                                                ▼
Recurso_Geap (nrotpogsp=18,           Recurso_TMS (contas com srcrev;
por NroGspVinculada, com NroProtocolo  glosa calculada na query)
e contagem de recursos)                                   │
        └──────────► Recurso_Consolidado (FULL JOIN, prioridade SISGEAP)
Devolvidas (ts_ctm_nr com dt_devolucao)                   │
        └──────────► SELECT final (F1/C dims + D024)
                      WHERE RC.RemessaRecurso = '58472322' (hardcoded)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_ctm_nr_contas` | bronze | Contas TMS (originais + recursos); `val_informado_revisao`/`val_total_aprovado_dif` no recurso | 21.167.447 |
| `ts_ctm_nr` | bronze | Remessa NR: situação, `dt_devolucao`, `obs_devolucao` | 2.042.831 |
| `ts_situacao_remessa` | bronze | Dicionário `ind_situacao` → `nome_situacao` | 52 |
| `ts_prestador_servico` | bronze | `cod_prestador_ts` → `cod_prestador` | 95.608 |
| `faturamento_consolidado` | prata | Remessas (≠18) e recursos (=18) SISGEAP | ~226M |
| `geap_ti026_recepcao_tercerizada` | bronze | CASE de situação (usado) | — |
| `geap_ti028_guia_finalizada_tercerizada` | bronze | Join morto no CTE SISGEAP | — |
| `geap_ti029_batimento_remessa_tms` | bronze | Join morto no CTE SISGEAP | — |
| `geap_d024_contratado` | bronze | Nome do contratado | — |
| `geap_ti003_erro_recepcao`, `geap_ti001_recepcao` | bronze | **Apenas no bloco UNION ALL comentado** (código morto) | — |

---

## 4. Chave de junção: `Nrogsp = cod_ts_conta + 6000000000`

- SISGEAP: `faturamento_consolidado.Nrogsp` (GSP numérica).
- TMS: `CAST(cod_ts_conta AS BIGINT) + 6000000000`.
- Recurso: GSP original via `NroGspVinculada` (SISGEAP) / `cod_ts_conta_srcrev`
  (TMS) → a mesma GSP numérica.

---

## 5. Detalhamento (CTE a CTE)

### `TS`
- `cod_ts_conta_srcrev IS NULL` (só originais); traduções via `ts_ctm_nr`/
  `ts_situacao_remessa`/`ts_prestador_servico`; `NroProtocolo`/`DtaQuitada` = NULL.
- **Código morto**: subquery `src` (contas de recurso) LEFT JOINada e nunca usada.
- Filtros comentados: `c.cod_prestador IN ('19075634')`, `num_grd IN (36008535)`.

### `SISGEAP`
- `nrotpogsp <> 18`; LEFT JOINs TI028/TI029 (**mortos**) e TI026 (CASE de situação).
- Filtros comentados: `F.Nrocontratado IN (19075634)`, `nrolote IN (36008535)`.

### `SOMA_S` / `SOMA_TS` / `FINAL`
- Agregação por (nrogsp, remessa, situação) e FULL JOIN por nrogsp. `SOMA_S`
  carrega `nrolotecontratado`/`nrogspcontratado` (lote/GSP do contratado no
  SISGEAP) até o SELECT final.

### `Recurso_Geap_1` / `Recurso_Geap` (SISGEAP)
- `nrotpogsp = 18`; agrupado por `NroGspVinculada` + GSP/lote do recurso +
  `NroProtocolo`; soma valores (DECIMAL(18,2)); `COUNT(NroGspRecSIGEAP)` =
  `Recursos`; situação pelo mesmo CASE (sem acentos).

### `Recurso_TMS` (TMS)
- `cod_ts_conta_srcrev IS NOT NULL`; agregado por GSP original; glosa calculada
  (`val_informado_revisao − val_total_aprovado_dif`); `COUNT(...)` = `Recursos`.
- Situações com `TRANSLATE` (sem acentos).

### `Recurso_Consolidado`
- `Recurso_Geap FULL JOIN Recurso_TMS` pela GSP original.
- **Prioridade SISGEAP**: quando o recurso SISGEAP existe, usa ele
  (`NroGspRecurso`, `RemessaRecurso`, `DtaEntradaRecurso`); senão usa TMS.
- `NroGspRecurso` etc. são deduplicados: `split(' | ') → trim → array_distinct →
  array_sort → concat_ws`.
- `Fonte_Principal` = `'SISGEAP'` ou `'TOPSAUDE'`; `QtdRecursos` =
  `COALESCE(R.Recursos, T.Recursos, 0)`.
- Filtro interno: `WHERE COALESCE(R.VlrCalculado, T.VlrCalculado) >= 0`.

### `Devolvidas`
- `ts_ctm_nr` com `ind_uso = 'A'` e `dt_devolucao IS NOT NULL`; último registro por
  remessa via `row_number()`; **joins (b, c, R, b1) não influenciam o resultado**.

### `SELECT` final
- Junta `FINAL` com `Recurso_Consolidado` (pela GSP), `Devolvidas` (remessa TS),
  `F1` (dims SISGEAP), `C` (dims TMS) e `D024` (nome).
- **Filtro hardcoded**: `WHERE RC.RemessaRecurso = '58472322'` (remessa do recurso).
- Bloco UNION ALL comentado ("Erro de Log" via `geap_ti003`/`geap_ti001`) —
  **código morto** (não executado).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `RC.RemessaRecurso = '58472322'` | SELECT final | **hardcoded** — remessa do recurso da demanda atual |
| `cod_ts_conta_srcrev IS NULL` / `IS NOT NULL` | TS / Recurso_TMS | separa originais × recursos |
| `F.nrotpogsp <> 18` / `= 18` | SISGEAP / Recurso_Geap_1 | separa remessas diretas × recursos |
| `COALESCE(R.VlrCalculado, T.VlrCalculado) >= 0` | Recurso_Consolidado | filtra recursos com valor calculado negativo |
| `c.cod_prestador IN ('19075634')` | comentado (TS) | prestador no lado TS |
| `CAST(CTM.num_grd AS INT) IN (36008535)` | comentado (TS) | remessa no lado TS |
| `F.Nrocontratado IN (19075634)` | comentado (SISGEAP) | prestador no lado SISGEAP |
| `nrolote IN (36008535)` | comentado (SISGEAP) | remessa no lado SISGEAP |
| `CAST(coalesce(NroLote_S,C.Nrolote) AS VARCHAR) = '44565956'` | comentado | filtro alternativo por lote |
| Sem filtro de data | — | histórico inteiro; cuidado com custo |

---

## 7. Regras de negócio

- **Situação da remessa**: mesmo CASE de prioridade da reconciliação (TI026 +
  `Tabela`): `Aguardando Liberação` → `Processando Liberação` → `Remessa quitada
  (Pago)` → `Sem Finalização` → `Remessa Automática` → `Situação não Prevista`.
- **Recurso consolidado**: se a GSP tem recurso nos dois sistemas, **o SISGEAP
  prevalece** (`Fonte_Principal` indica a origem); valores coalescem com
  prioridade SISGEAP.
- **`Validacao`**: `'S'` se `RC.VlrInformado > COALESCE(Glosa_S, Glosa_TS)` — valor
  do recurso maior que a glosa da conta original; senão `'N'`.
- **`Tem_Recurso`**: `'S'` se `RC.QtdRecursos > 0` (antes era por presença de
  coluna; aqui é por contagem).
- **Glosa TMS do recurso** calculada na query: `SUM(val_informado_revisao) −
  SUM(val_total_aprovado_dif)`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Nrocontratado`, `nmecontratado`, `nroprotocolo` | Prestador/nome/protocolo (coalesce TS/SISGEAP) |
| `Nrolote`, `nrolotecontratado`, `nrogspcontratado` | Lote/GSP e os do contratado (SISGEAP) |
| `NroGsp`, `Dtaentrada`, `DtaQuitada` | GSP e datas (normalizadas `yyyy-MM-dd`) |
| `VlrInformado`, `VlrCalculado`, `Glosa` | Valores da conta original (coalesce) |
| `Situacao_Sisgeap`, `SituacaoTMS` | Situações (TMS vira `'Devolvida'` se devolvida) |
| `Tem_Recurso`, `Qtd_Recursos` | Tem recurso (S/N) e quantidade consolidada |
| `Validacao` | `'S'`/`'N'` — valor do recurso > glosa da conta |
| `NroGspRecurso`, `RemessaRecurso`, `NroProtocolo_Rec` | Recurso consolidado (prioridade SISGEAP) |
| `Situacao_Rec_SISGEAP`, `Situacao_Rec_TMS` | Situação do recurso por fonte |
| `dtaentrada_ReC`, `DtaQuitada_Rec` | Datas do recurso |
| `VlrInformado_Rec`, `VlrCalculado_Rec`, `VlrGlosa_Rec` | Valores do recurso (coalesce) |
| `Fonte_Principal` | `'SISGEAP'` ou `'TOPSAUDE'` |
| `dt_devolucao`, `obs_devolucao` | Devolução da remessa TMS |

---

## 9. Cuidados e limitações

1. **Filtro atual fixa a demanda**: `RC.RemessaRecurso = '58472322'` — funciona
   porque a comparação é com a string de remessas `|`-separadas; se o recurso
   tiver mais de uma remessa, usar `LIKE '%58472322%'`.
2. **`Recurso_Consolidado` agrega a GSP inteira**: recursos de qualquer remessa da
   GSP aparecem em todas as linhas daquela GSP no resultado.
3. **Full join por GSP**: GSP com N remessas gera N×M pares quando os lados
   divergem — cruzar por `NroLote`/`nrolotecontratado`.
4. **Código morto**: `src` (TS), TI028/TI029 (SISGEAP), joins de `Devolvidas`
   (b, c, R, b1) e o bloco UNION ALL comentado ("Erro de Log" com
   `geap_ti003`/`geap_ti001`) — nenhum altera o resultado.
5. **Valores**: lado direto com `DECIMAL(12,2)` (pode truncar totais grandes);
   recursos com `DECIMAL(18,2)`; `Recurso_Consolidado` filtra
   `VlrCalculado >= 0`.
6. **Sem filtro de data**: varre `faturamento_consolidado` (~226M) +
   `ts_ctm_nr_contas` (21M) — usar filtros de remessa/prestador sempre que
   possível.
7. **`Situacao_Sisgeap` aqui sai com acentos** (sem TRANSLATE no SELECT final, ao
   contrário das outras versões) — cuidado em comparações externas.

---

## 10. Como usar numa demanda

1. Substitua `RC.RemessaRecurso = '58472322'` pela remessa do recurso (ou use o
   filtro comentado por `Nrolote` se a busca for pela conta original).
2. Se a demanda for por contratado, descomente os filtros `'19075634'`/`(19075634)`
   nos CTEs TS e SISGEAP.
3. Leia o resultado: `Tem_Recurso = 'S'` indica recurso; `Fonte_Principal` diz de
   onde veio; `Validacao` mostra se o recurso cobre a glosa; `RemessaRecurso`/
   `NroGspRecurso` localizam a remessa/GSP do recurso.
4. Para ver o bloco "Erro de Log" (criticas de recepção), descomente o UNION ALL —
   ele consome `geap_ti003`/`geap_ti001`.

---

## 11. Referências relacionadas

- `queries\remessa_reconciliacao_tms_sisgeap.md` — versão de referência (mesmo
  CASE de situação e chave `+6000000000`)
- `queries\analise_remessas_final_sigeapxtms.md` — versão anterior desta análise
- `prata\faturamento_consolidado.md` — tabela central SISGEAP
- `relações\despesa.md` — junções de faturamento/remessa
- `bronze\ts_ctm_nr_contas.md`, `bronze\ts_ctm_nr.md`, `bronze\ts_situacao_remessa.md`,
  `bronze\ts_prestador_servico.md` — domínio TMS
- `bronze\geap_ti026_recepcao_tercerizada.md`, `bronze\geap_ti028_guia_finalizada_tercerizada.md`,
  `bronze\geap_ti029_batimento_remessa_tms.md`, `bronze\geap_d024_contratado.md` — integrações
