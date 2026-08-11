# dim_custeio

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de tipo de custeio (como o plano é custeado): CO-PATROCINADO, AGREGADO,
ISENTO, etc. Dimensão pequena, usada para descrever o modelo de custeio do
beneficiário/plano.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | skcusteio | int | Surrogate key da dimensão |
| 2 | nrocusteio | int | Código do custeio |
| 3 | nmecusteio | string | Nome do tipo de custeio |
| 4 | dtainibicao | date | Data de início de vigência |
| 5 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (3 linhas)

| nrocusteio | nmecusteio | dtacargasilver |
|---|---|---|
| 0 | CO-PATROCINADO | 2026-08-05 11:56:19 |
| 4 | AGREGADO | 2026-08-05 11:56:19 |
| 9 | ISENTO | 2026-08-05 11:56:19 |

## Observações

- `DESCRIBE` retornou erro de acesso ao S3; estrutura obtida via `SELECT * LIMIT 3`.
- `dtainibicao` nula na amostra; demais campos preenchidos.
- Tabela muito pequena (poucas linhas) — usar como dimensão de referência.

## Consultas de referência

```sql
SELECT * FROM prata.dim_custeio ORDER BY nrocusteio;
```
