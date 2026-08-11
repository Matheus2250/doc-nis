# Query: População Elegível — Rastreio Oncológico (Mama, Colo do Útero, Colorretal)

> Arquivo: `queries\sql\populacao_elegivel_rastreio_oncologico.sql`
> Uso: extrair o **número atual de beneficiários vigentes**, segmentado por sexo e
> faixa etária, para servir de **denominador** no cálculo dos indicadores de
> cobertura mínima do rastreamento populacional dos cânceres de mama, colo do
> útero e colorretal.

---

## 1. Objetivo

Três recortes populacionais a partir da carteira vigente:

| # | Recorte | Rastreio associado |
|---|---|---|
| 1 | Mulheres, 50 a 69 anos | Mama (mamografia) |
| 2 | Mulheres, 25 a 60 anos | Colo do útero (HPV/citologia) |
| 3 | Homens + mulheres, > 50 anos | Colorretal |

Responde: "quantos beneficiários vigentes formam a base de cálculo (denominador)
de cada indicador de cobertura de rastreio oncológico?"

---

## 2. Fluxo geral

```
prata.beneficiario
   │  WHERE situacao IN ('A', 'S')
   │    AND stareciprocidade = 0
   ▼
SELECT direto (agregação condicional, sem CTE)
   → 1 linha com os 3 recortes + total de referência
```

Não há CTEs nem joins — um único `SELECT` agregado com `COUNT(DISTINCT CASE WHEN ...)`.

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `beneficiario` | prata | Fonte única — cadastro mestre de beneficiários (situação atual) | — |

> **Por que não `carteira_beneficiario_snapshot`**: essa tabela é uma série
> mensal (1 linha por beneficiário por competência), pensada para acompanhar o
> **crescimento da carteira ao longo do tempo**, e não filtra reciprocidade por
> padrão. Para a foto **atual** da população, `prata.beneficiario` é a fonte
> correta — 1 linha por beneficiário, sem duplicação temporal.

---

## 4. Chaves de junção

Não há junções (consulta de tabela única).

---

## 5. Detalhamento

- **Filtros** (WHERE):
  - `situacao IN ('A', 'S')` — Ativo ou Suspenso (não inclui Cancelado/Encerrado).
  - `stareciprocidade = 0` — exclui beneficiários de contrato de reciprocidade.
- **Deduplicação**: cada recorte usa
  `COUNT(DISTINCT CASE WHEN <condição> THEN CONCAT(nroinscricao, '-', seqcliente) END)`,
  seguindo a orientação de `prata\beneficiario.md` de nunca usar `COUNT(*)` puro
  para contar beneficiários (a chave é `nroinscricao + seqcliente`).
- **Idade**: `idadeatual` (idade calculada na execução da query, dinâmica).
- **Sexo**: `sglsexo` ('F'/'M').

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `situacao IN ('A', 'S')` | WHERE | hardcoded — Ativo **e** Suspenso |
| `stareciprocidade = 0` | WHERE | hardcoded — exclui reciprocidade |
| `idadeatual BETWEEN 50 AND 69` / `BETWEEN 25 AND 60` / `> 50` | CASE de cada recorte | hardcoded — faixas do indicador |
| `sglsexo = 'F'` | recortes 1 e 2 | recorte 3 não filtra sexo |

---

## 7. Regras de negócio

- **`situacao = 'S'` (Suspenso) está incluído por padrão** — decisão explícita
  para esta extração. **Dependendo do estudo, o Suspenso deve ser desconsiderado**
  (usar `situacao = 'A'` apenas); ajustar o `WHERE` conforme a demanda específica.
- Recortes 1 e 2 se sobrepõem (mulheres de 50–60 anos entram nos dois) — isso é
  esperado pela definição dos indicadores, não é erro.
- **Reciprocidade sempre excluída** (`stareciprocidade = 0`), independentemente
  do recorte de situação escolhido.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `fem_50_a_69` | (1) Mulheres de 50 a 69 anos — denominador rastreio de mama |
| `fem_25_a_60` | (2) Mulheres de 25 a 60 anos — denominador rastreio de colo do útero |
| `total_maior_50_anos` | (3) Total (M+F) acima de 50 anos — denominador rastreio colorretal |
| `total_vigente` | Total geral da carteira vigente (situação A/S, sem reciprocidade) — referência |

---

## 9. Cuidados e limitações

1. **`idadeatual` é dinâmica** — calculada no momento da execução; reexecutar em
   outra data pode mudar levemente os totais (aniversários).
2. **`situacao = 'S'` incluído** — revisar caso a caso conforme observação em §7.
3. Consulta sem filtro de data/partição: varre `prata.beneficiario` inteira
   (custo proporcional à tabela, mas tabela pequena o suficiente para scan direto).
4. **Próximo passo combinado com o solicitante**: quebrar os três recortes por
   plano (números de plano a confirmar) — ainda não incorporado nesta versão.

---

## 10. Como usar numa demanda

1. Se a análise exigir só Ativos, trocar `situacao IN ('A', 'S')` por
   `situacao = 'A'` no WHERE.
2. Para quebrar por plano/conveniada/UF, adicionar `cod_plano`/`nroconveniada`/
   `ufresidencia` ao `SELECT` e um `GROUP BY` (mantendo o mesmo padrão
   `COUNT(DISTINCT CASE WHEN ...)` por recorte).
3. Os totais desta query são **denominadores**; o numerador (quem de fato
   realizou o exame) precisa ser cruzado com `faturamento_consolidado` — ver
   `queries\indicadores_rastreio_oncologia_aws.md` para o padrão de cálculo de
   cobertura (numerador/denominador) já aplicado a outros exames de rastreio.

---

## 11. Resultado de referência (execução em 2026-08-07)

| fem_50_a_69 | fem_25_a_60 | total_maior_50_anos | total_vigente |
|---|---|---|---|
| 54.083 | 98.921 | 198.272 | 418.777 |

---

## 12. Referências relacionadas

- `prata\beneficiario.md` — estrutura e semântica da tabela `prata.beneficiario`
  (inclui a regra de deduplicação `nroinscricao + seqcliente`)
- `prata\carteira_beneficiario_snapshot.md` — série mensal (crescimento da
  carteira ao longo do tempo); não usada aqui por incluir reciprocidade e ser
  orientada a competência, não a foto atual
- `queries\indicadores_rastreio_oncologia_aws.md` — cálculo de cobertura
  (numerador × denominador) para mamografia/HPV/sangue oculto
- `queries\beneficiarios_ativos_prata.md` — outro exemplo de extração sobre
  `prata.beneficiario` com o mesmo padrão de filtro (`situacao IN ('A','S')`,
  `stareciprocidade = 0`)
