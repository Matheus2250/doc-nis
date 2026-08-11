# tmp_excel_gsp_nov24

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela temporária de carga de planilha Excel (GSP — novembro/2024): dados
externos carregados para conferência/cruzamento pontual. **Tabela temporária —
não usar em produção.**

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---:|---|
| 1 | gsp | bigint | Número da GSP (conta) |

## Observações

- **ACESSO NEGADO**: `SELECT *` retorna `s3:ListBucket` denied no bucket
  `prd.predicta-datalake`; `DESCRIBE` retorna vazio. A estrutura acima foi obtida
  via `information_schema` (coluna `gsp`, tipo `bigint`).
- Nome sugere carga de planilha Excel com GSPs (contas) de novembro/2024.
- Preferir `faturamento_consolidado`/`guia`/`item` para análises de despesas.

## Consultas de referência

Não aplicável — acesso negado; usar tabelas de faturamento/guia.
