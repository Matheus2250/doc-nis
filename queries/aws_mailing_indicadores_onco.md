# Query: Mailing de Indicadores de Rastreio Oncológico (12m/24m)

> Arquivo: `queries\Query's\AWS - Mailling indicadores onco.txt`
> Uso: gerar a base de **mailing de rastreio oncológico** — para cada beneficiário ativo
> da UA 23 (carteira dos últimos 24 meses), informar a elegibilidade (por sexo e faixa
> etária) e a realização de mamografia, HPV molecular, sangue oculto nas fezes (SOF),
> colonoscopia e retossigmoidoscopia em janelas de 12 e 24 meses, com datas do último
> procedimento, e-mail e celular para contato.

---

## 1. Objetivo

Para a população de beneficiários da UA 23 (fonte: `geap_ft001_bi_carteira_beneficiario`,
situações 1–4 e sem reciprocidade, cargas dos últimos 24 meses), a query combina:

- **Elegibilidade** (SIM/NÃO) por faixa etária e sexo: mamografia (feminino, 40+),
  HPV (25–60), SOF/colonoscopia/retrossigmoidoscopia (50–75);
- **Realização** (SIM/NÃO) em 12 e 24 meses, com a data do último procedimento, a partir
  do `faturamento_consolidado` (listas de `nroservico` hardcoded);
- **Contato**: e-mail e celular (via `geap_vw_beneficiario`, somente ativos).

Permite responder: "quantas mulheres 40–69 elegíveis NÃO fizeram mamografia nos
últimos 12/24 meses?", "quem devo incluir na campanha de rastreio de câncer
colorretal (SOF/colonoscopia vencidas)?" — com os dados de contato para o envio.

---

## 2. Fluxo geral (CTEs)

```
params (current_date; −12m; −24m; anomes_carteira_ini)
   │
   ▼
carteira (geap_ft001_bi_carteira_beneficiario, anomescarga >= ini,
          NroStaReciprocidade=0, NroDetSitBeneficiario IN (1,2,3,4), nroua=23)
   │
   ▼
claims (faturamento_consolidado, 24m, flags is_mamografia/is_hpv/is_sof/is_colono/is_retossig)
   │
   ├─► util_12m_benef (MAX flags + última data, janela 12m, por inscrição+seq)
   └─► util_24m_benef (MAX flags + última data, janela 24m)
   │
   ▼
pop_elegivel (carteira + faixas etárias: 40-49/50-69/70-74/75+, 25-60, 50-75)
   │
   ▼
SELECT DISTINCT: pop_elegivel LEFT u12 LEFT u24 LEFT geap_vw_beneficiario b
WHERE b.situacao = 'Ativo'  ORDER BY nroinscricao
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_ft001_bi_carteira_beneficiario` | bronze | População base (carteira por competência: sexo, idade, UA, plano) | — |
| `faturamento_consolidado` | prata | Utilização (procedimentos de rastreio por `nroservico`) | ~226M |
| `geap_vw_beneficiario` | bronze | Enriquecimento (contato, situação, endereço) — só ativos | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Carteira × utilização | `nroinscricao + seqcliente` (via agregações `util_12m`/`util_24m`) |
| População × contato | `pop_elegivel (nroinscricao, seqcliente) = geap_vw_beneficiario (nroinscricao, seqcliente)` |

---

## 5. Detalhamento (CTE a CTE)

### `params`
- `dt_fim = current_date`; `dt_inicio_12m`/`dt_inicio_24m` = data − 12/24 meses;
- `anomes_carteira_ini` = anomes (yyyyMM) de 24 meses atrás — limita as cargas de carteira.

### `carteira`
- Cargas de `anomescarga >= anomes_carteira_ini`;
- `NroStaReciprocidade = 0` e `NroDetSitBeneficiario IN (1,2,3,4)` (situação do beneficiário na carga);
- **`c.nroua = 23`** (hardcoded — unidade administrativa da demanda).

### `claims`
- `faturamento_consolidado` com `dtaatendimento` entre `dt_inicio_24m` e `dt_fim`;
- 5 flags por `nroservico` (listas hardcoded):
  - `is_mamografia`: `32080050, 40808033, 40808041, 40808173, 83310355, 83310800, 97850306`;
  - `is_hpv_molecular`: `28062213, 40314154, 40314421`;
  - `is_sof`: `28030176, 40303136, 40303250`;
  - `is_colonoscopia`: 17 códigos `9830xxxx/984xxxxx`;
  - `is_retossig`: 21 códigos (inclui colonoscopias altas `98304380` etc.).

### `util_12m_benef` / `util_24m_benef`
- Agregação por `(nroinscricao, seqcliente)`: `MAX(flag)` (fez ou não) + `MAX(CASE WHEN flag=1 THEN dt_atend END)` (data do último procedimento);
- `util_12m` restringe `claims` à janela de 12 meses; `util_24m` usa todos os `claims` (que já são 24m).

### `pop_elegivel`
- Reusa a carteira e cria faixas: `40-49`, `50-69`, `70-74`, `75+` (mamografia);
  `25-60` (HPV); `50-75` (SOF/colonoscopia/retossig).

### `SELECT` final
- `LEFT JOIN` das duas agregações e do `geap_vw_beneficiario`; `WHERE b.situacao = 'Ativo'`;
- Colunas `elig_*`, `*_12m`, `*_24m` (SIM/NÃO), `dt_ult_*_12m/24m`, `email`, `celular`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `c.nroua = 23` | CTE `carteira` | **hardcoded** — UA da população-alvo |
| `c.NroStaReciprocidade = 0` e `c.NroDetSitBeneficiario IN (1,2,3,4)` | CTE `carteira` | hardcoded — critério de situação na carga |
| `c.anomescarga >= p.anomes_carteira_ini` | CTE `carteira` | dinâmico (24 meses) |
| `CAST(f.dtaatendimento AS DATE) BETWEEN p.dt_inicio_24m AND p.dt_fim` | CTE `claims` | dinâmico (24 meses) |
| Listas de `nroservico` (mamografia/HPV/SOF/colonoscopia/retossig) | CTE `claims` | hardcoded — 5 listas |
| `b.situacao = 'Ativo'` | SELECT final | hardcoded — só beneficiários ativos no mailing |

---

## 7. Regras de negócio

- **Elegibilidade**:
  - Mamografia: `nrosexo = 1` (feminino) e idade `40-49`, `50-69`, `70-74` ou `75+`;
  - HPV: idade `25-60` (sem distinção de sexo);
  - SOF, colonoscopia e retossigmoidoscopia: idade `50-75` (**mesma faixa** para os três).
- **Realização**: SIM se houve ≥ 1 procedimento da lista na janela (12m ou 24m); a data do último é o `MAX(dt_atend)`.
- **Frequências recomendadas implícitas**: mamografia 12m/24m, SOF 12m/24m, colonoscopia 12m/24m (períodos de referência do rastreio — os thresholds das janelas são 12 e 24 meses).
- `email = COALESCE(email, email2)` e `celular = COALESCE(nrocelular1, nrocelular2)`.
- `SELECT DISTINCT` — o mesmo beneficiário pode aparecer em múltiplas cargas da carteira; o DISTINCT deduplica.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nroinscricao`, `seqcliente`, `nrocarteira` | Beneficiário |
| `situacao`, `sglsexo`, `idadeatual`, `ufresidencia`, `nmecidade` | Perfil e localização |
| `email`, `celular` | Contato (COALESCE de campos primário/alternativo) |
| `elig_mamografia`, `elig_hpv_molecular`, `elig_sof`, `elig_colonoscopia`, `elig_retossig` | Elegibilidade SIM/NÃO |
| `mamo_12m`, `hpv_molecular_12m`, `sof_12m`, `colonoscopia_12m`, `retossig_12m` | Realização em 12m |
| `mamo_24m`, `hpv_molecular_24m`, `sof_24m`, `colonoscopia_24m`, `retossig_24m` | Realização em 24m |
| `dt_ult_mamo_12m/24m`, `dt_ult_hpv_12m/24m`, `dt_ult_sof_12m/24m`, `dt_ult_colono_12m/24m`, `dt_ult_retossig_12m/24m` | Data do último procedimento por janela |

---

## 9. Cuidados e limitações

1. **UA 23 hardcoded** — a base é só dessa unidade; para outra UA, trocar o filtro.
2. **Elegibilidade sem sexo para HPV/SOF/colonoscopia/retossig**: a mamografia exige `nrosexo = 1`, mas os demais indicadores não diferenciam sexo (apenas idade) — revisar se a intenção clínica é essa.
3. **Faixa `50-75` reusada** para SOF, colonoscopia e retossigmoidoscopia — sem regras próprias por exame.
4. **Colunas mortas no `claims`**: `nroservico`, `nmeservico`, `nmecontratado`, `ufprestador`, `cidadeprestador`, `vlrcalculado`, `idade`, `idcliente` são selecionadas mas não usadas nas CTEs seguintes.
5. **Listas de `nroservico` fechadas**: novos códigos de procedimentos (ex.: novas tabelas de colonoscopia) não entram sem atualização manual.
6. **`current_date` dinâmico**: janelas de 12/24m flutuam a cada execução — para reproduzir um mailing histórico, fixar `params`.
7. **`geap_vw_beneficiario` com `situacao = 'Ativo'`**: beneficiário com cadastro duplicado pode gerar múltiplas linhas (DISTINCT mitiga parcialmente).
8. **Custo**: `claims` varre 24 meses do `faturamento_consolidado` (~226M linhas) sem filtro de serviço na leitura — o filtro é aplicado no CASE (não há pushdown por lista); o recorte por data é essencial.

---

## 10. Como usar numa demanda

1. Ajuste a UA em `carteira` (`nroua`) para o escopo da demanda de mailing.
2. Execute e leia o resultado:
   - **Elegíveis não rastreados**: `elig_mamografia = 'SIM' AND mamo_24m = 'NÃO'` (mamografia), `elig_sof = 'SIM' AND sof_24m = 'NÃO'` (colorretal);
   - **Vencidos**: elegíveis com `dt_ult_*_12m`/`24m` antigas (sem procedimento na janela).
3. Use `email`/`celular` para o disparo e `nroinscricao`/`nrocarteira` para o controle de retorno.
4. Para janelas diferentes de 12/24m, altere `params` (ou filtre externamente pelas datas de último procedimento).

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da fonte de utilização
- `relações\despesa.md` — junções de faturamento/guia (origem das colunas de serviço)
- `relações\cadastro.md` — contexto de beneficiários (carteira, contato)
