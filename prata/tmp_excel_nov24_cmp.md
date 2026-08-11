# tmp_excel_nov24_cmp

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela temporária de carga de planilha Excel (CMP — novembro/2024): dados
externos carregados para conferência/cruzamento pontual. **Tabela temporária —
não usar em produção.**

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---:|---|
| 1 | gsp | bigint | Número da GSP |
| 2 | senha | string | Senha/autorização |
| 3 | dta_solic | string | Data da solicitação |
| 4 | dta_autor | string | Data da autorização |
| 5 | situacao | string | Situação |
| 6 | autorizador | string | Autorizador |
| 7 | usr_autorizador | string | Usuário autorizador |
| 8 | conveniada | string | Conveniada |
| 9 | abr_ua | string | Sigla da UA |
| 10 | origem | string | Origem |
| 11 | contratado | string | Contratado |
| 12 | cliente | string | Cliente |

## Observações

- **ACESSO NEGADO**: `SELECT *` retorna `s3:ListBucket` denied no bucket
  `prd.predicta-datalake`; `DESCRIBE` retorna vazio. A estrutura acima foi obtida
  via `information_schema`.
- Nome sugere carga de planilha Excel (CMP) de novembro/2024.

## Consultas de referência

Não aplicável — acesso negado.
