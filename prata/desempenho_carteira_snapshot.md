# desempenho_carteira_snapshot

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Snapshot da tabela `desempenho_carteira` (mesmas colunas + partição
`data_snapshot`): desempenho financeiro da carteira por beneficiário × competência
em fotos mensais. Usada para análises históricas com visão do mês da fotografia.

## Estrutura (colunas)

Mesmas 30 colunas de `desempenho_carteira` (ver `desempenho_carteira.md` para
descrições), acrescidas de:

| Coluna | Tipo | Descrição |
|---|---|---|
| data_snapshot | varchar | Partição: data do snapshot (ex.: 2026-06-01) — última coluna, presente nos dados |

Observações:

- `competencia` (mês dos dados) ≠ `data_snapshot` (mês da fotografia) — ambos
  devem ser considerados nas consultas.
- A estrutura foi validada via `information_schema` (mesmas colunas da base +
  `data_snapshot`).

## Amostra de dados (1 linha)

| data_snapshot | nroinscricao | situacao | nmeplano | competencia | total_contrib_geradas | total_contrib_paga | total_despesas_avisada |
|---|---|---|---|---|---|---|---|
| 2026-06-01 | 528754 | ATIVO | GEAPFAMILIA | 2026-03-01 | 698.79 | 698.79 | 249.69 |

## Consultas de referência

```sql
-- Desempenho por plano no snapshot mais recente
SELECT nmeplano, COUNT(*) AS vidas,
       SUM(total_contrib_paga) AS receita,
       SUM(total_despesas_avisada) AS despesa
FROM prata.desempenho_carteira_snapshot
WHERE data_snapshot = DATE '2026-06-01'
GROUP BY nmeplano
ORDER BY receita DESC;
```
