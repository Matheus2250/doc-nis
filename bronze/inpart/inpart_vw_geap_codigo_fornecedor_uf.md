# inpart_vw_geap_codigo_fornecedor_uf

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Código externo do fornecedor (distribuidor) por unidade federativa. Vincula o
distribuidor do Inpart (`iddistribuidor`) ao código de fornecedor usado nos
pedidos/exportações GEAP (`cdexternofornecedor`), com CNPJ e UF. Pode haver
mais de uma linha por distribuidor (uma por UF).

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idcodigofornecedoruf | int | Id do registro |
| 2 | iddistribuidor | int | Id do distribuidor no Inpart (FK `inpart_vw_geap_distribuidor`) |
| 3 | nmcgc | string | CNPJ do distribuidor |
| 4 | nmuf | string | UF do código de fornecedor |
| 5 | cdexternofornecedor | string | Código externo do fornecedor (usado na GEAP) |
| 6 | nmrazaosocial | string | Razão social |
| 7 | nmnomefantasia | string | Nome fantasia |
| 8 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idcodigofornecedoruf | iddistribuidor | nmcgc | nmuf | cdexternofornecedor | nmrazaosocial |
|---|---|---|---|---|---|
| 1 | 783 | 50595271000105 | MT | 10011161 | (nulo) |
| 2 | 840 | 50595271000105 | MT | 10011161 | (nulo) |

## Observações

- `nmrazaosocial`/`nmnomefantasia` nulos na amostra — preencher via
  `inpart_vw_geap_distribuidor` quando necessário.
- Relacionada a `inpart_vw_geap_pedido.cdexternofornecedor` e
  `inpart_vw_geap_distribuidor`.

## Consultas de referência

```sql
-- Código externo de fornecedor por UF
SELECT iddistribuidor, nmuf, cdexternofornecedor, nmcgc
FROM bronze.inpart_vw_geap_codigo_fornecedor_uf
WHERE iddistribuidor = 783;
```
