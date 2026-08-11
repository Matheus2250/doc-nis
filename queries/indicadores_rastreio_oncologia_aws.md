# Query: Indicadores de Rastreio de Oncologia (ONCOREDE) — Mamografia, HPV e Sangue Oculto

> Arquivo: `queries\Query's\Indicadores de Rastreio Oncologia AWS.txt`
> Uso: calcular **indicadores de rastreio oncológico** (mamografia, teste molecular
> de HPV e pesquisa de sangue oculto nas fezes) por faixa etária e janela (12m/24m),
> para a população elegível da **UA 23**, comparando utilização (`faturamento_consolidado`)
> contra a carteira de beneficiários.

---

## 1. Objetivo

A query une a **população elegível** (carteira de beneficiários com idade/sexo
adequados ao exame) à **utilização** (exames realizados em faturamento) e produz,
por indicador, o numerador (beneficiários que fizeram o exame) e o denominador
(população elegível), com percentual de cobertura.

Indicadores ativos na saída:

| Indicador | Faixa | Janela | População |
|---|---|---|---|
| `mammography_12m` / `mammography_24m` | 40-49, 50-69, 70-74, 75+ e total 40+ | 12m / 24m | mulheres (`nrosexo = 1`) |
| `hpv_25_60_12m` / `hpv_25_60_24m` | 25-60 | 12m / 24m | mulheres |
| `sof_50_75_12m` / `sof_50_75_24m` | 50-75 | 12m / 24m | ambos os sexos |

---

## 2. Fluxo geral (CTEs)

```
params (dt_fim = current_date, janelas 12m/24m, anomes_carteira_ini)
   │
   ├─► carteira (geap_ft001_bi_carteira_beneficiario: anomescarga >= ini;
   │      NroStaReciprocidade = 0; NroDetSitBeneficiario IN (1,2,3,4); nroua = 23)
   │         └─► pop_elegivel (faixas: mamo 40+, HPV 25-60, SOF 50-75)
   │
   └─► claims (faturamento_consolidado, 24m; flags de exame por NroServico)
            ├─► util_12m (DISTINCT beneficiário × flags, janela 12m)
            └─► util_24m (DISTINCT beneficiário × flags, janela 24m)

pop_elegivel × util_12m/util_24m (por NroInscricao + SeqCliente)
   ├─► mamo_12m / mamo_24m (por faixa) + mamo_*_total (40+)
   ├─► hpv_12m / hpv_24m
   └─► sof_12m / sof_24m
        ▼
SELECT final — UNION ALL dos 8 indicadores (indicador, faixa, num, den, percentual)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_ft001_bi_carteira_beneficiario` | bronze | Carteira mensal (fonte populacional): `anomescarga`, `nroidade`, `nrosexo`, `nroua`, situação | — |
| `faturamento_consolidado` | prata | Utilização: exames realizados (fonte de utilização) | ~226M |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| População × utilização | `NroInscricao` + `SeqCliente` |
| Carteira × janela | `anomescarga >= anomes_carteira_ini` (int `%Y%m` de 24 meses atrás) |
| Utilização × janela | `CAST(dtaatendimento AS DATE)` entre `dt_inicio_24m` e `dt_fim` |

---

## 5. CTE a CTE

### `params`
- `dt_fim = current_date`; `dt_inicio_12m` e `dt_inicio_24m` via `date_add('month', ...)`;
  `anomes_carteira_ini` = `%Y%m` de 24 meses atrás (para o filtro da carteira).

### `carteira`
- `geap_ft001_bi_carteira_beneficiario` com `anomescarga >= anomes_carteira_ini`,
  `NroStaReciprocidade = 0` (sem reciprocidade), `NroDetSitBeneficiario IN (1,2,3,4)`
  (situação de vínculo ativa) e **`nroua = 23`** (hardcoded — UA 23).
- Colunas: `anomescarga`, `nroinscricao`, `seqcliente`, `nrosexo`, `nroidade`, `nroua`, `nroplano`.

### `claims`
- `faturamento_consolidado` filtrado pela janela de 24m (join em `params`).
- Flags por lista de `nroservico` (hardcoded):
  - `is_mamografia`: 7 códigos (ex.: 32080050, 40808033, 83310355...);
  - `is_hpv_molecular`: 3 códigos (28062213, 40314154, 40314421);
  - `is_sof`: 3 códigos (28030176, 40303136, 40303250);
  - `is_colonoscopia`: 17 códigos;
  - `is_retossig`: 21 códigos.
- **Flags TODO sempre 0** (CASE com `FALSE`): `is_onco_consulta`, `is_multiprof`,
  `is_quimio_infusional`, `is_biopsia`, `is_inicio_trat_onc`.

### `pop_elegivel`
- Aplica faixas: `faixa_mamo_40plus` (40-49 / 50-69 / 70-74 / 75+), `faixa_hpv_25_60` (25-60),
  `faixa_sof_50_75` (50-75); fora da faixa → NULL.

### `util_12m` / `util_24m`
- `SELECT DISTINCT` por beneficiário com as flags de exame, restrito à janela
  (12m/24m) — deduplica múltiplos atendimentos do mesmo beneficiário.

### CTEs de indicadores
- `mamo_12m`, `mamo_12m_total`, `mamo_24m`, `mamo_24m_total`: numerador =
  `COUNT(DISTINCT CASE WHEN is_mamografia = 1 THEN idcliente END)`; denominador =
  `COUNT(DISTINCT nroinscricao-seqcliente)`; restrito a `faixa_mamo_40plus IS NOT NULL`
  e `nrosexo = 1`.
- `hpv_12m`/`hpv_24m`: idem para HPV, faixa 25-60, mulheres.
- `sof_12m`/`sof_24m`: idem para SOF, faixa 50-75, **sem filtro de sexo**.

### `SELECT` final
- UNION ALL de 8 blocos: `indicador` (rótulo fixo), `faixa_etaria`, `num_*`,
  `den_*`, `percentual = 100.0 * num / NULLIF(den, 0)`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nroua = 23` | CTE `carteira` | **hardcoded** — UA 23 (unidade de negócio) |
| `NroStaReciprocidade = 0` | CTE `carteira` | exclui beneficiários com reciprocidade |
| `NroDetSitBeneficiario IN (1,2,3,4)` | CTE `carteira` | situações de vínculo ativas |
| `nrosexo = 1` | CTEs mamo/hpv | só mulheres (SOF não filtra sexo) |
| Janelas 12m/24m | `params` + joins | janela móvel a partir de `current_date` |
| Listas de `nroservico` | CTE `claims` | hardcoded (ver §5) |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Cobertura | `100.0 * num / NULLIF(den, 0)` (evita divisão por zero) |
| Numerador | `COUNT(DISTINCT ... idcliente ...)` só com flag = 1 |
| Denominador | `COUNT(DISTINCT CAST(nroinscricao AS varchar) \|\| '-' \|\| CAST(seqcliente AS varchar))` |
| População elegível | carteira ativa (reciprocidade 0, situação 1-4) na faixa e sexo do exame |
| Janela | 12m/24m móveis a partir de `current_date` |
| Flags TODO | sempre 0 (`CASE WHEN FALSE`) — não influenciam a saída atual |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `indicador` | Rótulo do indicador (`mammography_12m`, `mammography_24m`, `hpv_25_60_12m`, `hpv_25_60_24m`, `sof_50_75_12m`, `sof_50_75_24m`) |
| `faixa_etaria` | Faixa (40-49/50-69/70-74/75+/40+/25-60/50-75) |
| `num_mamo` / `num_hpv` / `num_sof` | Beneficiários que realizaram o exame na janela |
| `den_mamo` / `den_hpv` / `den_sof` | População elegível na janela |
| `percentual` | Cobertura em % (100 × num/den) |

---

## 9. Cuidados e limitações

1. **`nroua = 23` hardcoded** — o indicador é da UA 23; trocar para outra UA altera a população.
2. **Flags TODO desativadas** (`is_onco_consulta`, `is_multiprof`, `is_quimio_infusional`,
   `is_biopsia`, `is_inicio_trat_onc` sempre 0) — as CTEs comentadas (`diag_data`,
   `trat_data`, `tempo_diag_trat_stats`, `onco_consulta`, `multiprof`) precisam dessas
   flags para funcionar; reativá-las exige preencher as listas de `nroservico`.
3. **Listas de serviços hardcoded** podem ficar defasadas da tabela TUSS/AMB.
4. **Colonoscopia e retossigmoidoscopia são calculadas mas não saem** no SELECT final
   (flags preparadas para uso futuro).
5. **Janela móvel**: executar em datas diferentes muda a população (carteira 24m).
6. **Custo**: varre `faturamento_consolidado` (226M) por 24m e a carteira mensal; sem
   filtro de contratado/serviço no momento da leitura.
7. **Denominador = DISTINCT de inscrição-seq**: beneficiários com múltiplas linhas na
   carteira no período são contados uma única vez (DISTINCT).

---

## 10. Como usar numa demanda

1. Confira se a UA desejada é a 23; caso contrário, altere `nroua` no CTE `carteira`.
2. Se o objetivo for tempo diagnóstico→tratamento, preencha as listas dos TODOs
   (consultas oncológicas, quimioterapia, biópsia) e descomente as CTEs de diag/trat.
3. Leia o resultado: cada linha é um indicador com cobertura; compare `12m × 24m`
   para ver a adesão ao rastreio em janelas diferentes.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte de utilização (exames)
- `prata\carteira_beneficiario.md` — contexto da carteira de beneficiários
- `queries\oncologia.md` — base de faturamento oncológico (mesmo domínio, extração por subgrupo SIP)
