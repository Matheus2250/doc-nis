# Query: Carteira APS Iron (Série Mensal de Captação/Enquadramento)

> Arquivo: `queries\Query's\AWS - Carteira APS IRON.txt`
> Uso: montar a série mensal do total de beneficiários da carteira APS na
> plataforma Iron — **captação APS** via `iron_resumo_saude` até 2024-08 e
> **enquadramento** (A–E) via `iron_enquadramento` a partir de 2024-09.

---

## 1. Objetivo

Gera a série temporal mensal (`ano_mes` = `yyyy-MM`) do **total de usuários
cativos** da carteira APS Iron. O resultado permite responder, por exemplo:

- "Quantos beneficiários foram captados/enquadrados na carteira APS por mês?"
- "Qual a evolução acumulada da carteira APS até ago/2024 e o movimento
  mensal a partir de set/2024?"
- "Houve descontinuidade na série na virada da metodologia (RS → IE)?"

A query documenta a **troca de fonte de dados**: até 2024-08 usa o flag
`usuario_aps_captado` do resumo de saúde; de 2024-09 em diante usa a tabela de
enquadramento (`enquadramento IN ('A','B','C','D','E')`).

---

## 2. Fluxo geral (CTEs)

```
iron_resumo_saude IRS (captação APS até 2024-08)
│  usuario_aps_captado = TRUE e dt_captacao < 2024-09-01
│  COUNT(DISTINCT usuario_cod) por mês de captação
▼
base1 (mes, ano_mes, qtd_mes)
│  soma acumulada (janela UNBOUNDED PRECEDING)
▼
base1_acum (mes, ano_mes, qtd_mes, acumulado)

iron_enquadramento IE (enquadramento a partir de 2024-09)
│  enquadramento IN (A,B,C,D,E), competencia >= 2024-09-01
│  COUNT(DISTINCT usuario_cod) por mês da competência
▼
base2 (mes, ano_mes, qtd_mes)

SELECT final:
base2 FULL OUTER JOIN base1_acum ON ano_mes
Total = COALESCE(b2.qtd_mes, b1.acumulado)
ORDER BY COALESCE(b2.mes, b1.mes)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_resumo_saude` | bronze | Captação APS até 2024-08 (`usuario_aps_captado`, `usuario_dt_captacao_aps`, `usuario_cod`) | — |
| `iron_enquadramento` | bronze | Enquadramento dos usuários a partir de 2024-09 (`usuario_cod`, `competencia` `'YYYYMM'`, `enquadramento` A–E) | — |

> As duas tabelas não possuem documentação própria em `bronze\`. Contexto da
> integração Iron em `relações\integracao_iron.md`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| `base2` × `base1_acum` (SELECT final) | `b2.ano_mes = b1.ano_mes` — `FULL OUTER JOIN` por mês (`'yyyy-MM'`) |
| União das fontes | Não há join por usuário: as duas fontes são contadas separadamente e apenas **concatenadas** por mês |

---

## 5. Detalhamento (CTE a CTE)

### `base1` — RS até 2024-08
- Mês = `date_trunc('month', usuario_dt_captacao_aps)`;
  `ano_mes` = `format_datetime(..., 'yyyy-MM')`.
- `COUNT(DISTINCT IRS.usuario_cod)` por mês — usuários distintos captados
  naquele mês.
- Filtros: `usuario_aps_captado = TRUE` **e**
  `usuario_dt_captacao_aps < DATE '2024-09-01'`.

### `base1_acum` — acumulado da RS
- `SUM(qtd_mes) OVER (ORDER BY mes ROWS BETWEEN UNBOUNDED PRECEDING AND
  CURRENT ROW)` — total acumulado de captações até cada mês.

### `base2` — IE a partir de 2024-09
- Mês = `date_trunc('month', date_parse(competencia, '%Y%m'))` (competência
  `'YYYYMM'` parseada); `ano_mes` idem.
- `COUNT(DISTINCT usuario_cod)` por mês.
- Filtros: `enquadramento IN ('A','B','C','D','E')`, `competencia IS NOT NULL`
  e `competencia >= '2024-09-01'` (o literal `2024-09-01` é comparado com o
  mês derivado, não com a string).

### `SELECT` final
- `FULL OUTER JOIN` por `ano_mes`: meses antigos vêm só de `base1_acum`,
  meses novos só de `base2` (janelas disjuntas).
- `Total = COALESCE(b2.qtd_mes, b1.acumulado)` — para meses a partir de
  2024-09 vale a **contagem mensal** (não acumulada); para meses anteriores
  vale o **acumulado**.
- `ORDER BY COALESCE(b2.mes, b1.mes)` — ordenação cronológica.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `IRS.usuario_aps_captado = TRUE` | CTE `base1` | **hardcoded** — define "captado APS" no resumo de saúde |
| `CAST(IRS.usuario_dt_captacao_aps AS date) < DATE '2024-09-01'` | CTE `base1` | **hardcoded** — corte da metodologia RS |
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `base2` | **hardcoded** — níveis de enquadramento válidos |
| `CAST(date_parse(IE.competencia, '%Y%m') AS date) >= DATE '2024-09-01'` | CTE `base2` | **hardcoded** — corte da metodologia IE |
| `IE.competencia IS NOT NULL` | CTE `base2` | **hardcoded** — competência obrigatória |

---

## 7. Regras de negócio

- **Dois regimes na série**:
  - até **2024-08**: total **acumulado** de usuários com `usuario_aps_captado`
    (flag do resumo de saúde), por mês de captação;
  - a partir de **2024-09**: contagem **mensal** de usuários distintos com
    enquadramento A–E, por competência.
- **`Total`** mistura as duas métricas: acumulado no período antigo, mensal no
  novo — a série **não é homogênea** na virada.
- Datas de corte iguais nos dois lados (`2024-09-01`) tornam as janelas
  disjuntas, evitando sobreposição no `FULL OUTER JOIN`.
- Contagem sempre por `usuario_cod` distinto, por mês.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `ano_mes` | Mês no formato `yyyy-MM` (coalesce entre as duas fontes) |
| `Total` | Acumulado de captações (até 2024-08) ou contagem mensal de enquadrados (de 2024-09 em diante) |

---

## 9. Cuidados e limitações

1. **Métricas não homogêneas**: o número é **acumulado** até ago/2024 e
   **mensal** a partir de set/2024 — não comparar o valor da virada
   diretamente; a "carteira total" em 2024-09 seria `b1.acumulado (ago/24) +
   b2.qtd_mes (set/24)`, mas a query entrega só `b2.qtd_mes`.
2. **`base2` não acumula**: usuários enquadrados em um mês não entram nos
   meses seguintes (a menos que apareçam de novo em outra competência) — a
   série nova é de fluxo, não de estoque.
3. **Recontagem entre competências**: `COUNT(DISTINCT usuario_cod)` por mês —
   um usuário presente em várias competências é contado em cada uma delas.
4. **`FULL OUTER JOIN`**: em caso de sobreposição no mesmo mês (janelas não
   disjuntas), `COALESCE` prefere `base2` e **descarta o acumulado** —
   comportamento não óbvio.
5. **Corte hardcoded** (`2024-09-01`) nos dois CTEs e lista de enquadramentos
   fixa (A–E) — revisar em novas demandas.
6. **Sem dimensões**: não há filtro por contratado/plano/UF — série global da
   plataforma Iron.

---

## 10. Como usar numa demanda

1. Execute como está para obter a série `ano_mes` × `Total` da carteira APS.
2. Para o período até ago/2024, interprete `Total` como **estoque acumulado**;
   a partir de set/2024, como **fluxo mensal** — se a demanda pedir estoque
   contínuo, ajuste `base2` para acumular (janela sobre `qtd_mes`).
3. Para recorte por plano/UF, adicione `JOIN` com a carteira
   (`prata\carteira_beneficiario*.md`) por `usuario_cod` ↔ `nroinscricao`
   (validar a chave antes).
4. Para auditoria da virada, compare `base1_acum` de ago/2024 com a contagem
   mensal de set/2024 e confira a definição de "captado" vs "enquadrado".

---

## 11. Referências relacionadas

- `relações\integracao_iron.md` — relações das tabelas Iron com o cadastro GEAP
- `prata\iron_pessoa.md` — dados de pessoas na Iron (chave `usuario_cod`)
- `prata\beneficiarios_iron.md` — cadastro de beneficiários enviados à Iron
