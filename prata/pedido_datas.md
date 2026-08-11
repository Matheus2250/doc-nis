# pedido_datas

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Datas e prazos de pedidos de autorização: solicitação, autorização, negativa,
cancelamento e exigências, com usuários responsáveis e tempos (TMA — tempo
médio de análise). Base para métricas de SLA de autorização.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | num_pedido | varchar | Número do pedido |
| 2 | num_seq_pedido | int | Sequencial do pedido |
| 3 | situacao | string | Situação (Autorizado...) |
| 4 | ind_anexo_quimioterapia | string | Flag: anexo de quimioterapia (S/N) |
| 5 | ind_anexo_radioterapia | string | Flag: anexo de radioterapia (S/N) |
| 6 | data_solicitacao | timestamp | Data da solicitação |
| 7 | dta_hr_solicitacao | timestamp | Data/hora da solicitação |
| 8 | data_autorizacao | timestamp | Data da autorização |
| 9 | dta_hr_autorizacao | timestamp | Data/hora da autorização |
| 10 | cod_usuario_autorizacao | string | Código do usuário que autorizou |
| 11 | dta_negativa | timestamp | Data da negativa |
| 12 | cod_usuario_negativa | string | Usuário da negativa |
| 13 | dta_cancelamento | timestamp | Data do cancelamento |
| 14 | cod_usuario_cancelamento | string | Usuário do cancelamento |
| 15 | tempo_ate_exigencia | bigint | Tempo até a exigência |
| 16 | dta_ini_exigencia | timestamp | Início da exigência |
| 17 | dt_fim_exigencia | timestamp | Fim da exigência |
| 18 | usuario_exigencia | string | Usuário da exigência |
| 19 | tma_exigenc | bigint | TMA da exigência |

## Amostra de dados (2 linhas)

| num_pedido | situacao | data_solicitacao | dta_hr_autorizacao | cod_usuario_autorizacao |
|---|---|---|---|---|
| 10002191 | Autorizado | 2026-04-23 | 2026-04-23 11:19:44 | 25000012 |
| 10003040 | Autorizado | 2026-04-23 | 2026-04-23 11:46:09 | 3030130 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Para SLA, usar `dta_hr_autorizacao - dta_hr_solicitacao`; `data_*` são a
  porção de data das mesmas ocorrências.
- Campos de exigência preenchidos apenas quando houve exigência documental.

## Consultas de referência

```sql
-- TMA de autorização (dias) por mês
SELECT date_format(data_solicitacao, '%Y-%m') AS mes,
       ROUND(AVG(date_diff('minute', dta_hr_solicitacao, dta_hr_autorizacao)) / 1440, 2) AS tma_dias
FROM prata.pedido_datas
WHERE situacao = 'Autorizado' AND data_solicitacao >= TIMESTAMP '2026-01-01'
GROUP BY 1
ORDER BY 1;
```
