# inpart_vw_geap_distribuidor

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Catálogo de distribuidores (fornecedores) do Inpart: razão social, CNPJ, UF,
código interno do distribuidor (`codigodistribuidor`), flags de bloqueio,
faturamento direto e acordo com fornecedor.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | iddistribuidor | int | Id do distribuidor |
| 2 | fornecedor | string | Nome resumido do fornecedor |
| 3 | razaosocial | string | Razão social |
| 4 | cnpj | string | CNPJ |
| 5 | uf | string | UF |
| 6 | codigodistribuidor | string | Código interno do distribuidor |
| 7 | bloqueado | boolean | Flag: bloqueado |
| 8 | faturadireto | boolean | Flag: fatura direto |
| 9 | acordofornecedor | int | Id do acordo de fornecedor |
| 10 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| iddistribuidor | fornecedor | razaosocial | cnpj | uf | codigodistribuidor | bloqueado |
|---|---|---|---|---|---|---|
| 0 | Distribuidor Inpart | 0 Distribuidor Inpart | 09721040000105 | SP | 0753380600 | false |
| 2 | Suprimed - SP | NAR SUPRIMENTOS MEDICOS LTDA | 05994954000180 | SP | 14226 | false |

## Observações

- `iddistribuidor = 0` é o "Distribuidor Inpart" genérico (padrão).
- Junção com pedidos/itens/cotações por `iddistribuidor`.
- Para o código GEAP do distribuidor, usar `inpart_vw_geap_distribuidor_geap`.

## Consultas de referência

```sql
-- Distribuidores não bloqueados
SELECT iddistribuidor, fornecedor, razaosocial, cnpj, uf
FROM bronze.inpart_vw_geap_distribuidor
WHERE NOT bloqueado
ORDER BY fornecedor;
```
