# ts_v1_autorizacao

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Autorizações (pedidos) no nível de pedido: dados da solicitação e autorização,
associado, prestador, tratamento, grupo, situação do pedido/sequência e
analista. Base para análise do fluxo de autorização (volume, prazos, grupos).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | dt_extracao | timestamp | Data/hora da extração |
| 2 | hoje | timestamp | Data/hora da extração (duplicada) |
| 3 | num_pedido | varchar | Número do pedido |
| 4 | data_soliticao_seq | timestamp | Data da solicitação |
| 5 | num_associado | string | Número da carteira do associado |
| 6 | nome_associado | string | Nome do associado |
| 7 | nom_situacao_pedido | string | Situação do pedido (Autorizado...) |
| 8 | data_autorizacao_seq | timestamp | Data da autorização |
| 9 | cod_prestador | varchar | Código do prestador |
| 10 | nome_prestador | string | Nome do prestador |
| 11 | nome_tratamento | string | Nome do tratamento (CONSULTA ELETIVA, EXAMES...) |
| 12 | num_seq_pedido | double | Sequencial do pedido |
| 13 | carater_atendimento | string | Caráter (Eletivo...) |
| 14 | anexo_quimio | string | Flag: anexo quimioterapia (S/N) |
| 15 | anexo_radio | string | Flag: anexo radioterapia (S/N) |
| 16 | anexo_opme | string | Flag: anexo OPME (S/N) |
| 17 | ind_internado | string | Indicador de internação |
| 18 | nom_grupo_tratamento | string | Grupo de tratamento (CLI...) |
| 19 | cod_grupo_tratamento | double | Código do grupo |
| 20 | ind_pendente_ped | string | Flag: pedido pendente (S/N) |
| 21 | nom_situacao_seq | string | Situação da sequência |
| 22 | cod_situacao_ped | double | Código da situação do pedido |
| 23 | cod_situacao_seq | string | Código da situação da sequência (A = Autorizado) |
| 24 | atuacao_pedido | string | Tipo de atuação (Ação Automática, Regulação...) |
| 25 | uf | string | UF do prestador |
| 26 | nom_grupo_analise | string | Grupo de análise |
| 27 | situacao_analise_grupo | string | Situação da análise do grupo (Pendente...) |
| 28 | data_internacao | timestamp | Data da internação |
| 29 | data_alta | timestamp | Data da alta |
| 30 | data_provavel_internacao | timestamp | Data provável da internação |
| 31 | sigla_conselho | string | Conselho profissional (CRM...) |
| 32 | crm_solicitante | string | CRM do solicitante |
| 33 | uf_crm_solicitante | string | UF do CRM do solicitante |
| 34 | cod_cbo_solicitante | varchar | CBO do solicitante |
| 35 | cod_usuario_situacao | string | Usuário da situação |
| 36 | nome_profissional_solicitante | string | Nome do profissional solicitante |

## Amostra de dados (2 linhas)

| num_pedido | nome_associado | nome_tratamento | nom_situacao_seq | atuacao_pedido | uf | situacao_analise_grupo |
|---|---|---|---|---|---|---|
| 9675262 | MARCIO CLAYTON DA SILVA COSTA | CONSULTA ELETIVA | Autorizado | Ação Automática | MA | Pendente |
| 9114503 | SOLANGE MARIA HOFMAN GATTI | EXAMES | Autorizado | Ação Automática | DF | Pendente |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Tabela grande (~124 MB scan) — filtrar por data.
- `num_pedido` + `num_seq_pedido` identificam a sequência (um pedido pode ter
  várias sequências/itens).

## Consultas de referência

```sql
-- Pedidos por tratamento e mês
SELECT date_format(data_soliticao_seq, '%Y-%m') AS mes, nome_tratamento, COUNT(*) AS qtd
FROM prata.ts_v1_autorizacao
WHERE data_soliticao_seq >= TIMESTAMP '2026-01-01'
GROUP BY 1, 2
ORDER BY 1, qtd DESC;
```
