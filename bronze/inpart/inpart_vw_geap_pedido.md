# inpart_vw_geap_pedido

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Pedidos de OPME gerados a partir das cotações vencedoras: status e datas,
ordem de compra (SAP), nota fiscal (número/série/valor/vencimento), condição
de pagamento, motivo da escolha (ex.: Menor Preço), classificação
(Urgência/Eletiva), internação/pós-cirúrgico e fornecedor escolhido. Chave:
`chavepedido`.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | chavecotacao | string | Chave da cotação de origem |
| 2 | chavepedido | string | Chave do pedido = `nro`-`idcliente`-`idconvenio` |
| 3 | status | string | Status (Em Auditoria Pós, Cancelado, Confirmado...) |
| 4 | datastatus | string | Data do status (ISO com T) |
| 5 | ordemcomprasap | string | Ordem de compra SAP |
| 6 | ordemcompra | string | Ordem de compra |
| 7 | datapedidogerado | string | Data de geração do pedido |
| 8 | idconvenio | int | Id do convênio (2262 = GEAP) |
| 9 | codreserva | string | Código de reserva |
| 10 | equipe | string | Equipe cirúrgica |
| 11 | especialidade | string | Especialidade |
| 12 | qtditens | int | Quantidade de itens |
| 13 | nf | integer | Número da nota fiscal |
| 14 | serienf | integer | Série da NF |
| 15 | valornf | decimal | Valor da NF |
| 16 | condicaopagto | string | Condição de pagamento (ex.: 30 DDL) |
| 17 | dtnf | string | Data da NF |
| 18 | dtvencimento | string | Vencimento |
| 19 | motivoescolha | string | Motivo da escolha do fornecedor (Menor Preço...) |
| 20 | dtconfirmacao | string | Data de confirmação |
| 21 | internacao | string | Flag internação |
| 22 | poscirurgico | string | Flag pós-cirúrgico (Não/Sim) |
| 23 | classificacaopedido | string | Urgência/Eletiva |
| 24 | observacao | string | Observação |
| 25 | numeroguia | string | Número da guia |
| 26 | dtpedido | timestamp(3) | Data do pedido |
| 27 | dataultimaalteracao | timestamp(3) | Última alteração |
| 28 | idcliente | int | Id do hospital |
| 29 | idseguradora | int | Id da seguradora (2262) |
| 30 | cdexternofornecedor | string | Código externo do fornecedor escolhido |
| 31 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| chavecotacao | chavepedido | status | idcliente | qtditens | condicaopagto | motivoescolha | classificacaopedido | cdexternofornecedor |
|---|---|---|---|---|---|---|---|---|
| 10001-50732-2262 | 19-50732-2262 | Em Auditoria Pós | 50732 | 5 | 30 DDL | Menor Preço | Urgência | 23017333 |
| 10003-49619-2262 | 258-49619-2262 | Cancelado | 49619 | 0 | 30 DDL | (nulo) | Eletiva | 15048136 |

## Observações

- `chavepedido` é o elo com `inpart_vw_geap_pedido_item` e
  `inpart_vw_geap_pedido_historico`.
- `cdexternofornecedor` liga a `inpart_vw_geap_codigo_fornecedor_uf`.
- Itens com `qtditens = 0` indicam pedido sem itens (ex.: cancelado).

## Consultas de referência

```sql
-- Pedidos em auditoria pós-cirúrgica
SELECT chavepedido, status, idcliente, qtditens, valornf, classificacaopedido
FROM bronze.inpart_vw_geap_pedido
WHERE status = 'Em Auditoria Pós'
ORDER BY dtpedido DESC;
```
