# inpart_vw_geap_convenio

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Convênios cadastrados no Inpart. O convênio GEAP é o `idconvenio = 2262`
(GEAP AUTOGESTAO EM SAUDE, CNPJ 03658432000182) — chave usada em
`chavecotacao`/`chavepedido` e em `idseguradora`.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idconvenio | int | Id do convênio (2262 = GEAP) |
| 2 | razaosocial | string | Razão social |
| 3 | cnpj | string | CNPJ |
| 4 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (1 linha)

| idconvenio | razaosocial | cnpj |
|---|---|---|
| 2262 | GEAP AUTOGESTAO EM SAUDE | 03658432000182 |

## Observações

- Tabela mínima (4 colunas) — catálogo de convênios.
- `idconvenio` também aparece como `idseguradora` em
  `inpart_vw_geap_cotacao_historico` e `inpart_vw_geap_pedido`.

## Consultas de referência

```sql
SELECT idconvenio, razaosocial, cnpj
FROM bronze.inpart_vw_geap_convenio
WHERE idconvenio = 2262;
```
