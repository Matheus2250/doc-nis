# dim_status_documento

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de status de documentos (ex.: Resoluções/Atos GEAP): Aprovado,
Cancelado, Revogado, Retificado, Em atualização. Referência para o status de
documentos normativos.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrostadocumento | int | Código do status do documento |
| 2 | nmestadocumento | string | Nome do status (ex.: Retificado, Cancelado) |
| 3 | skstatusdocumento | int | Surrogate key da dimensão |
| 4 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (5 linhas)

| nrostadocumento | nmestadocumento |
|---|---|
| 1 | Aprovado |
| 2 | Cancelado |
| 3 | Retificado |
| 4 | Revogado |
| 5 | Em atualização |

## Observações

- Estrutura obtida via `SELECT * LIMIT 5` (DESCRIBE não executado).
- Tabela pequena — usar como referência de status.

## Consultas de referência

```sql
SELECT nrostadocumento, nmestadocumento
FROM prata.dim_status_documento
ORDER BY nrostadocumento;
```
