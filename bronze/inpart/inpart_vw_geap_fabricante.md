# inpart_vw_geap_fabricante

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Catálogo de fabricantes de OPME cadastrados no Inpart.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idfabricante | int | Id do fabricante |
| 2 | nome | string | Nome do fabricante |
| 3 | dtcotacao | timestamp(3) | Data de inclusão/cotação |
| 4 | dataultimaalteracao | timestamp(3) | Última alteração |
| 5 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idfabricante | nome | dtcotacao | dataultimaalteracao |
|---|---|---|---|
| 130 | St. Jude Medical | 2026-04-09 10:44:30.613 | 2026-07-10 11:06:05.416 |
| 1133 | Jiangsu | 2026-04-10 19:18:38.593 | 2026-05-26 13:12:21.843 |

## Observações

- Pode ter fabricantes com nomes genéricos (ex.: "Jiangsu").
- Junção com itens/cotações por `idfabricante`.

## Consultas de referência

```sql
SELECT idfabricante, nome
FROM bronze.inpart_vw_geap_fabricante
ORDER BY nome;
```
