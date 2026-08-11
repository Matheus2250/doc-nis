# inpart_vw_geap_cotacao_item

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Itens (produtos OPME) de cada cotação por distribuidor: valores
inteiro/negociado/inicial/prestador, quantidades solicitada e autorizada e
flag de referência (`referenciado`). Chave natural: `chavecotacao` +
`iddistribuidor` + `idfabricante` + `cdprodutofabricante`.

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
| 15 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| chavecotacao | iddistribuidor | idfabricante | cdprodutofabricante | valornegociado | qtdsolicitada | qtdautorizada |
|---|---|---|---|---|---|---|
| 156-49333-2262 | 3244 | 2762 | CA2BLK1002010GS | 25500.0000 | 2 | (nulo) |
| 3-49363-2262 | 3441 | 2320 | KGB021100 | 7800.0000 | 2 | (nulo) |

## Observações

- `valorinteiro` = 0.01 sugere valor simbólico quando item ainda não cotado.
- Completude de valores: preferir a versão `_preco_medio` quando precisar de
  referências de mercado (`vlprecomedio`, `vlmenorpreco`).

## Consultas de referência

```sql
-- Itens de uma cotação com valores
SELECT chavecotacao, iddistribuidor, idfabricante, cdprodutofabricante,
       valornegociado, qtdsolicitada
FROM bronze.inpart_vw_geap_cotacao_item
WHERE chavecotacao = '156-49333-2262';
```
