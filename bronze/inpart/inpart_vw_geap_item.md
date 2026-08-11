# inpart_vw_geap_item

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Catálogo de itens OPME: produto Inpart (`cdprodutoinpart`), distribuidor e
fabricante, código/descrição do produto no fabricante, registro ANVISA com
validade, códigos externos e preço de tabela. **Não possui coluna
`database_pred`**.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | cdprodutoinpart | string | Código do produto no Inpart (12 dígitos) |
| 2 | iddistribuidor | int | Id do distribuidor |
| 3 | idfabricante | int | Id do fabricante |
| 4 | cdprodutofabricante | string | Código do produto no fabricante |
| 5 | dsprodutofabricante | string | Descrição do produto (ex.: "Micro Placa L Direita Ponte 6 mm") |
| 6 | cdanvisa | string | Registro ANVISA |
| 7 | dtvalidadeanvisa | timestamp(3) | Validade do registro ANVISA |
| 8 | cdexterno2 | string | Código externo 2 |
| 9 | vlprecotabela | decimal | Preço de tabela |
| 10 | cdexterno3 | string | Código externo 3 |
| 11 | maxconsignadopermanente | int | Máximo consignado permanente |

## Amostra de dados (2 linhas)

| cdprodutoinpart | iddistribuidor | idfabricante | cdprodutofabricante | dsprodutofabricante | cdanvisa | vlprecotabela |
|---|---|---|---|---|---|---|
| 700091962519 | 291 | 40 | 10213500 | Micro Placa L Direita Ponte 6 mm | 10208610007 | 0.0100 |
| 700091958324 | 655 | 2176 | 402002 | Kit Cânula de Discectomia Percutânea Trocater 165 mm | 81288540013 | 0.0100 |

## Observações

- `vlprecotabela = 0.01` sugere preço simbólico/não tabelado — usar
  `inpart_vw_geap_cotacao_item_preco_medio` para preços reais de mercado.
- Sem `database_pred` (única view do domínio nesse caso).
- Junção com pedido: `cdprodutoinpart` (+ `iddistribuidor`).

## Consultas de referência

```sql
-- Item por código Inpart
SELECT cdprodutoinpart, iddistribuidor, dsprodutofabricante, cdanvisa, dtvalidadeanvisa
FROM bronze.inpart_vw_geap_item
WHERE cdprodutoinpart = '700091962519';
```
