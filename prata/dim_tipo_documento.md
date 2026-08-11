# dim_tipo_documento

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de tipos de documentos (ex.: Atos de Serviços, Normativos, Documentos
Estratégicos, Outros, Ato de Serviço - Interventor). Classificação principal
dos documentos normativos GEAP.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrotpodocumento | int | Código do tipo de documento |
| 2 | sktipodocumento | int | Surrogate key da dimensão |
| 3 | nmetpodocumento | string | Nome do tipo de documento |
| 4 | abrtpodocumento | string | Abreviação do tipo |
| 5 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (5 linhas)

| nrotpodocumento | nmetpodocumento | abrtpodocumento |
|---|---|---|
| 1 | Normativos | Normativo |
| 2 | Documentos Estratégicos | Documento Estratégico |
| 3 | Atos de Serviços | Ato de Serviço |
| 5 | Outros | Outros |
| 10 | Ato de Serviço - Interventor | Ato de Serviço - Interventor |

## Observações

- Estrutura obtida via `SELECT * LIMIT 5` (DESCRIBE não executado).
- `sktipodocumento` não segue ordem numérica do `nrotpodocumento`.

## Consultas de referência

```sql
SELECT nrotpodocumento, nmetpodocumento, abrtpodocumento
FROM prata.dim_tipo_documento
ORDER BY nrotpodocumento;
```
