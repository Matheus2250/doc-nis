# inpart_vw_geap_pedido_item

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Itens de cada pedido de OPME: produto (`cdprodutoinpart`), distribuidor,
valores negociados, e as quantidades ao longo do ciclo — solicitada,
autorizada, enviada, recebida, utilizada e faturada — com status do item
(Cancelado, Em Análise Técnica Pós OPME, Entregue...). Chave: `idpedidoitem`
+ `chavepedido`.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idpedidoitem | bigint | Id do item do pedido |
| 2 | chavepedido | string | Chave do pedido |
| 3 | cdprodutoinpart | string | Código do produto no Inpart |
| 4 | iddistribuidor | int | Id do distribuidor |
| 5 | cdprodutofabricante | string | Código do produto no fabricante |
| 6 | valorinteiro | decimal | Valor inteiro (unitário) |
| 7 | valornegociado | decimal | Valor negociado (unitário) |
| 8 | qtdsolicitada | int | Quantidade solicitada |
| 9 | qtdautorizada | int | Quantidade autorizada |
| 10 | qtdenviada | int | Quantidade enviada |
| 11 | qtdrecebida | int | Quantidade recebida |
| 12 | qtdutilizada | int | Quantidade utilizada |
| 13 | qtdfaturada | int | Quantidade faturada |
| 14 | statusitem | string | Status do item |
| 15 | datahistorico | string | Data do histórico (ISO com T) |
| 16 | acordomaterial | boolean | Acordo do material |
| 17 | referenciado | boolean | Flag: item referenciado |
| 18 | dtpedido | timestamp(3) | Data do pedido |
| 19 | dataultimaalteracao | timestamp(3) | Última alteração |
| 20 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idpedidoitem | chavepedido | cdprodutoinpart | valornegociado | qtdsolicitada | qtdutilizada | statusitem |
|---|---|---|---|---|---|---|
| 20108008 | 2-69819-2262 | 700091958085 | 878.9700 | 1 | 0 | Cancelado |
| 19636458 | 11-49853-2262 | 700092001912 | 105.0000 | 1 | 1 | Em Análise Técnica Pós OPME |

## Observações

- `qtdutilizada` vs `qtdfaturada` permite medir consumo real vs. faturado.
- Junção com catálogo: `cdprodutoinpart` + `iddistribuidor` →
  `inpart_vw_geap_item`.

## Consultas de referência

```sql
-- Itens utilizados vs faturados
SELECT chavepedido, cdprodutoinpart, qtdautorizada, qtdutilizada, qtdfaturada,
       valornegociado
FROM bronze.inpart_vw_geap_pedido_item
WHERE qtdutilizada > 0
ORDER BY dtpedido DESC;
```
