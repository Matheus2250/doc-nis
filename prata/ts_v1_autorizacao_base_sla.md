# ts_v1_autorizacao_base_sla

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Base de autorizações para cálculo de SLA: pedidos com datas/horas de
solicitação, autorização, cancelamento, negativa e envio/retorno de OPME, e
durações de análise (autorização, negativa, cancelamento, OPME, desfecho,
processo). Usada para métricas de tempo de análise (TMA/TMP).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | num_pedido | varchar | Número do pedido |
| 2 | data_soliticao_seq | timestamp | Data da solicitação |
| 3 | num_associado | string | Número da carteira |
| 4 | nome_associado | string | Nome do associado |
| 5 | nom_situacao_pedido | string | Situação do pedido |
| 6 | data_autorizacao_seq | timestamp | Data da autorização |
| 7 | cod_prestador | varchar | Código do prestador |
| 8 | nome_prestador | string | Nome do prestador |
| 9 | nome_tratamento | string | Tratamento |
| 10 | num_seq_pedido | double | Sequencial do pedido |
| 11 | ind_carater | string | Caráter (E = Eletivo) |
| 12 | anexo_quimio | string | Flag: quimio |
| 13 | anexo_radio | string | Flag: radio |
| 14 | anexo_opme | string | Flag: OPME |
| 15 | ind_internado | string | Flag: internado |
| 16 | nom_grupo_tratamento | string | Grupo de tratamento |
| 17 | cod_grupo_tratamento | double | Código do grupo |
| 18 | ind_pendente_ped | string | Flag: pendente |
| 19 | nom_situacao_seq | string | Situação da sequência |
| 20 | cod_situacao_ped | double | Código da situação do pedido |
| 21 | cod_situacao_seq | string | Código da situação da sequência |
| 22 | atuacao_pedido | string | Tipo de atuação |
| 23 | ua | string | UA (Demais...) |
| 24 | dt_hora_solicitacao | timestamp | Data/hora da solicitação |
| 25 | dt_hora_cancelamento | timestamp | Data/hora do cancelamento |
| 26 | dt_hora_negativa | timestamp | Data/hora da negativa |
| 27 | dt_hora_autorizacao | timestamp | Data/hora da autorização |
| 28 | dt_hora_envio_opme | timestamp | Data/hora de envio de OPME |
| 29 | dt_hora_retorno_opme | timestamp | Data/hora de retorno de OPME |
| 30 | duracao_analise_cancelamento | bigint | Duração da análise até cancelamento (s) |
| 31 | duracao_analise_negativa | bigint | Duração da análise até negativa (s) |
| 32 | duracao_analise_autorizacao | bigint | Duração da análise até autorização (s) |
| 33 | duracao_analise_opme | bigint | Duração da análise com OPME (s) |
| 34 | duracao_analise_nao_finalizada | bigint | Duração da análise não finalizada (s) |
| 35 | hoje | timestamp | Data/hora da extração |
| 36 | tem_exigencia | string | Flag: tem exigência (S/N) |
| 37 | analise_true | string | Flag: análise True |
| 38 | analise_geap | string | Flag: análise GEAP |
| 39 | analise_cotacao | string | Flag: análise de cotação |
| 40 | duracao_desfecho | bigint | Duração até o desfecho (s) |
| 41 | duracao_processo_analise | bigint | Duração total do processo de análise (s) |

## Amostra de dados (2 linhas)

| num_pedido | dt_hora_solicitacao | dt_hora_autorizacao | duracao_analise_autorizacao | tem_exigencia | duracao_desfecho |
|---|---|---|---|---|---|
| 10009868 | 2026-04-23 15:37:44 | 2026-04-23 15:37:47 | 3 | N | 3 |
| 10009868 | 2026-04-23 15:37:44 | 2026-04-23 15:37:47 | 3 | N | 3 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Durações em segundos (solicitação → evento).
- Pode ter linhas duplicadas por pedido/sequência — deduplicar quando necessário.
- `duracao_analise_nao_finalizada` cobre pedidos ainda em análise (até `hoje`).

## Consultas de referência

```sql
-- TMA de autorização em horas por mês
SELECT date_format(dt_hora_solicitacao, '%Y-%m') AS mes,
       ROUND(AVG(duracao_analise_autorizacao) / 3600.0, 2) AS tma_horas
FROM prata.ts_v1_autorizacao_base_sla
WHERE dt_hora_solicitacao >= TIMESTAMP '2026-01-01'
  AND cod_situacao_seq = 'A'
GROUP BY 1
ORDER BY 1;
```
