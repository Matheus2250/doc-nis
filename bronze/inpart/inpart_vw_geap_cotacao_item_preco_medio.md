# inpart_vw_geap_cotacao_item_preco_medio

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Igual a `inpart_vw_geap_cotacao_item`, acrescida de preços de referência de
mercado: preço médio (`vlprecomedio`), preço da distribuidora
(`vlprecodistribuidora`), menor preço (`vlmenorpreco`), menor preço de tabela
(`vlmenortabela`) e preço médio de catálogo (`vlprecomediocatalogo`). Útil
para avaliar a negociação (valor negociado vs. mercado).

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | chavecotacao | string | Chave da cotação |
| 2 | iddistribuidor | int | Id do distribuidor |
| 3 | idfabricante | int | Id do fabricante |
| 4 | cdprodutoinpart | string | Código do produto no Inpart |
| 5 | cdprodutofabricante | string | Código do produto no fabricante |
| 6 | valorinteiro | decimal | Valor inteiro (unitário) |
| 7 | valornegociado | decimal | Valor negociado (unitário) |
| 8 | valornegociadoinicial | decimal | Valor negociado inicial |
| 9 | valorprestador | decimal | Valor prestador |
| 10 | qtdautorizada | int | Quantidade autorizada |
| 11 | qtdsolicitada | int | Quantidade solicitada |
| 12 | referenciado | boolean | Flag: item referenciado |
| 13 | dtcotacao | timestamp(3) | Data da cotação |
| 14 | dataultimaalteracao | timestamp(3) | Última alteração |
| 15 | vlprecomedio | decimal | Preço médio de mercado |
| 16 | vlprecodistribuidora | decimal | Preço da distribuidora |
| 17 | vlmenorpreco | decimal | Menor preço de mercado |
| 18 | vlmenortabela | decimal | Menor preço de tabela |
| 19 | vlprecomediocatalogo | decimal | Preço médio de catálogo |
| 20 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| chavecotacao | valornegociado | vlprecomedio | vlprecodistribuidora | vlmenorpreco | vlmenortabela |
|---|---|---|---|---|---|
| 24482-49980-2262 | 183.0000 | (nulo) | 183.0000 | 600.0000 | 183.0000 |
| 50-50324-2262 | 3119.9800 | 2400.0000 | 3119.9800 | 2200.0000 | 4950.0000 |

## Observações

- `vlprecomedio`, `vlprecomediocatalogo` podem ficar nulos quando não há
  histórico de preços para o item.
- Ideal para medir economia: `vlmenortabela - valornegociado`.

## Consultas de referência

```sql
-- Economia vs. menor preço de tabela
SELECT chavecotacao, cdprodutofabricante, valornegociado, vlmenortabela,
       vlmenortabela - valornegociado AS economia
FROM bronze.inpart_vw_geap_cotacao_item_preco_medio
WHERE valornegociado > 0 AND vlmenortabela IS NOT NULL;
```
