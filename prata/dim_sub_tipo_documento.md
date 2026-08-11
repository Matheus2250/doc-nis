# dim_sub_tipo_documento

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de sub-tipos de documentos (ex.: Regulamentos, Designação, CONAD,
Migração, Comunicados). Complementa `dim_tipo_documento` na classificação de
documentos normativos GEAP.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrosubtpodocumento | int | Código do sub-tipo de documento |
| 2 | nmesubtpodocumento | string | Nome do sub-tipo |
| 3 | abrsubtpodocumento | string | Abreviação do sub-tipo |
| 4 | sksubtipodocumento | int | Surrogate key da dimensão |
| 5 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (5 linhas)

| nrosubtpodocumento | nmesubtpodocumento | abrsubtpodocumento |
|---|---|---|
| 4 | Regulamentos | Regulamento |
| 8 | Designação | Designação |
| 26 | CONAD | CONAD |
| 18 | Migração | Migração |
| 23 | Comunicados | Comunicados |

## Observações

- Estrutura obtida via `SELECT * LIMIT 5` (DESCRIBE não executado).

## Consultas de referência

```sql
SELECT nrosubtpodocumento, nmesubtpodocumento, abrsubtpodocumento
FROM prata.dim_sub_tipo_documento
ORDER BY nmesubtpodocumento;
```
