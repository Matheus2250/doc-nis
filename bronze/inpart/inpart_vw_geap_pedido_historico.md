# inpart_vw_geap_pedido_historico

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Auditoria de ações do pedido: cada evento (`acao`) registrado por usuário com
data/hora (`datahistorico`). Acompanha o ciclo do pedido (Confirmar Pedido,
Emitir Nota Fiscal, etc.).

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idhistpedidodistr | bigint | Id do evento |
| 2 | chavepedido | string | Chave do pedido |
| 3 | acao | string | Ação (Confirmar Pedido, Emitir Nota Fiscal...) |
| 4 | status | string | Status resultante |
| 5 | nomeusuario | string | Nome do usuário |
| 6 | login | string | Login (hash alfanumérico) |
| 7 | datahistorico | string | Data/hora do evento (ISO com T) |
| 8 | dtpedido | timestamp(3) | Data do pedido |
| 9 | dataultimaalteracao | timestamp(3) | Última alteração |
| 10 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idhistpedidodistr | chavepedido | acao | nomeusuario | datahistorico |
|---|---|---|---|---|
| 59528999 | 12-49600-2262 | Confirmar Pedido | Dira Rocha | 2026-01-29T09:35:09 |
| 61073163 | 2-49782-2262 | Emitir Nota Fiscal | Faturamento Bright | 2026-04-20T17:17:03 |

## Observações

- `login` é um hash (não é e-mail) — sem PII direta.
- Sequência de eventos por `chavepedido` + `datahistorico` reconstitui o
  ciclo de vida completo do pedido.

## Consultas de referência

```sql
-- Linha do tempo de um pedido
SELECT datahistorico, acao, status, nomeusuario
FROM bronze.inpart_vw_geap_pedido_historico
WHERE chavepedido = '12-49600-2262'
ORDER BY datahistorico;
```
