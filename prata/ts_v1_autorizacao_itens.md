# ts_v1_autorizacao_itens

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Itens de autorizações (pedidos): procedimentos solicitados por pedido com
código do item médico, grupo estatístico, tipo de item, situação e dados do
prestador/tratamento. Nível item dos pedidos de autorização (join com
`ts_v1_autorizacao` por num_pedido/num_seq_pedido).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | dt_extracao | timestamp | Data/hora da extração |
| 2 | num_seq_pedido | double | Sequencial do pedido |
| 3 | ua | string | UA (Demais, GrandesGrupos...) |
| 4 | cod_prestador | varchar | Código do prestador |
| 5 | nome_prestador | string | Nome do prestador |
| 6 | prestador | string | "código - nome" do prestador |
| 7 | num_pedido | varchar | Número do pedido |
| 8 | data_solicitacao_seq | timestamp | Data da solicitação |
| 9 | nom_situacao | string | Situação (Autorizado...) |
| 10 | item_medico | varchar | Código do item médico (procedimento) |
| 11 | cod_grupo_estatistico | string | Grupo estatístico (DIC...) |
| 12 | tipo_item | string | Tipo do item (I = Inclusão?) |
| 13 | nome_item | string | Nome do item/procedimento |
| 14 | nom_situacao_seq | string | Situação da sequência |
| 15 | anexo_quimio | string | Flag: quimio |
| 16 | anexo_radio | string | Flag: radio |
| 17 | anexo_opme | string | Flag: OPME |
| 18 | nome_tratamento | string | Tratamento (EXAMES...) |
| 19 | carater_atendimento | string | Caráter (Eletivo...) |
| 20 | nom_grupo_tratamento | string | Grupo de tratamento |
| 21 | cod_grupo_tratamento | double | Código do grupo |
| 22 | ind_internado | string | Indicador de internação |
| 23 | atuacao_pedido | string | Tipo de atuação (Ação Automática, Regulação...) |

## Amostra de dados (2 linhas)

| num_pedido | item_medico | cod_grupo_estatistico | nome_item | nome_tratamento | atuacao_pedido |
|---|---|---|---|---|---|
| 3318560 | 20102038 | DIC | Monitorização ambulatorial da pressão arterial - MAPA (24 horas) | EXAMES | Ação Automática |
| 4315157 | 40302504 | DIC | Transaminase oxalacética (amino transferase aspartato) - pesquisa e/ou dosagem | EXAMES | Regulação |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `item_medico` é o código do procedimento — join com `dim_servico`/`despesa_item`
  quando necessário.
- `tipo_item` = "I" na amostra — validar dicionário (Incluído?).

## Consultas de referência

```sql
-- Itens mais solicitados
SELECT nome_item, COUNT(*) AS qtd
FROM prata.ts_v1_autorizacao_itens
GROUP BY nome_item
ORDER BY qtd DESC
LIMIT 20;
```
