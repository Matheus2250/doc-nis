# autorizacao

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Autorizações de procedimentos/serviços de saúde (guia): registra, por número de
autorização e item, o serviço autorizado, prestador, beneficiário, quantidades
(solicitada/liberada/utilizada/realizada), datas do fluxo (solicitação, autorização,
negativa, atendimento, internação, alta), CIDs, anexos (quimio/radio/OPME) e
profissionais solicitantes. Fonte: TopSaúde/TMS e SISGEAP.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | numero_autorizacao | decimal(11,0) | Número da autorização (identificador principal) |
| 2 | numero_item | double | Número sequencial do item na guia |
| 3 | identificacao_interna_item | string | Identificação interna ou número do pedido associado ao item |
| 4 | numero_da_sequencia | double | Número da sequência do pedido ou autorização |
| 5 | senha_sequencia | string | Senha ou número da sequência de autorização |
| 6 | numero_prestador | string | Código do prestador executante ou contratado |
| 7 | nome_prestador | string | Nome oficial do prestador |
| 8 | ua | string | Unidade de Atendimento ou segmentação do prestador |
| 9 | numero_servico | string | Código do serviço ou procedimento realizado |
| 10 | nome_servico | string | Nome descritivo do serviço |
| 11 | codigo_grupo_estatistico | string | Código do grupo estatístico do procedimento |
| 12 | nome_grupo_estatistico | string | Nome descritivo do grupo estatístico |
| 13 | numero_beneficiario | decimal(20,0) | Número da carteira ou identificador do beneficiário |
| 14 | nome_beneficiario | string | Nome completo do beneficiário |
| 15 | data_solicitacao_sequencia | timestamp | Data da solicitação da sequência ou pedido |
| 16 | data_solicitacao_item | timestamp | Data da solicitação do item específico |
| 17 | nome_situacao_pedido | string | Descrição amigável da situação geral do pedido |
| 18 | data_autorizacao | timestamp | Data efetiva da autorização |
| 19 | data_negativa | timestamp | Data em que o pedido/item foi negativado |
| 20 | data_inicio_validade_autorizacao | string | Data de início da validade da autorização |
| 21 | data_fim_validade_autorizacao | string | Data de término da validade da autorização |
| 22 | data_atendimento | timestamp | Data em que ocorreu o atendimento médico |
| 23 | data_internacao | timestamp | Data efetiva da internação |
| 24 | data_alta | timestamp | Data de alta hospitalar |
| 25 | data_provavel_internacao | timestamp | Data provável para a internação |
| 26 | ind_internado | string | Indicador se o paciente encontra-se internado ('Internado' ou 'Não internado') |
| 27 | data_entrada_tms | timestamp | Data de inclusão/entrada do registro no TopSaúde |
| 28 | data_importacao | timestamp | Data de importação do registro |
| 29 | data_atualizacao | date | Data da última atualização |
| 30 | situacao_sequencia | string | Descrição da situação do item/sequência |
| 31 | valor_informado_prestador | decimal(38,18) | Valor total informado pelo prestador |
| 32 | qtd_solicitada | decimal(10,4) | Quantidade solicitada do serviço ou item |
| 33 | qtd_liberada | decimal(12,2) | Quantidade liberada/aprovada |
| 34 | qtd_utilizada_pedido | double | Quantidade utilizada no escopo do pedido |
| 35 | qtd_realizada | double | Quantidade efetivamente realizada |
| 36 | qtd_doses | decimal(12,2) | Quantidade de doses aplicadas |
| 37 | cid_principal | string | Código da CID principal associada |
| 38 | cid_2 | string | Código da CID secundária |
| 39 | cid_3 | string | Código da CID terciária |
| 40 | cid_obito | string | Código da CID de óbito |
| 41 | numero_declaracao_obito | string | Número da declaração de óbito |
| 42 | anexo_quimio | string | Indicador de presença de anexo para quimioterapia ('S'/'N') |
| 43 | anexo_radio | string | Indicador de presença de anexo para radioterapia ('S'/'N') |
| 44 | anexo_opme | string | Indicador de presença de anexo para OPME ('S'/'N') |
| 45 | numero_profissional_solicitante | string | Número do registro do profissional solicitante |
| 46 | uf_profissional_solicitante | string | Sigla do estado (UF) do conselho do profissional solicitante |
| 47 | conselho_profissional_solicitante | string | Sigla do conselho profissional solicitante |
| 48 | nome_profissional_solicitante | string | Nome completo do profissional solicitante |
| 49 | cbo_solicitante | string | Código CBO do profissional solicitante |
| 50 | cbo_executante | string | Código CBO do profissional executante |
| 51 | carater_atendimento | string | Caráter do atendimento ('Urgência/Emergência' ou 'Eletivo') |
| 52 | tipo_atendimento | string | Tipo de tratamento ou atendimento médico |
| 53 | nome_grupo_atendimento | string | Nome do grupo de atendimento |
| 54 | usuario_situacao | string | Identificador do usuário responsável pela alteração de situação |
| 55 | origem | string | Sistema de origem do registro ('SISGEAP' ou 'TMS') |

## Amostra de dados (2 linhas)

| numero_autorizacao | numero_item | numero_prestador | numero_servico | numero_beneficiario | data_atendimento | valor_informado_prestador | qtd_solicitada | origem |
|---|---|---|---|---|---|---|---|---|
| 8870839 | 17.0 | 4019857 | 40301630 | 501013894830096 | 2026-04-28 | 2.800000000000000000 | 1.0000 | SISGEAP |
| 8870839 | 15.0 | 4019857 | 40302237 | 501013894830096 | 2026-04-28 | 3.200000000000000000 | 1.0000 | SISGEAP |

## Observações

- A coluna `numero_autorizacao` (primeira da tabela) não é retornada pelo `DESCRIBE`,
  mas está presente nos dados. Uma autorização pode ter vários itens (`numero_item`).
- Muitos campos são preenchidos apenas em fluxos específicos (internação, óbito,
  anexos); na amostra, a maioria estava nula.
- `origem` distingue registros do SISGEAP e do TopSaúde (TMS).
- `numero_beneficiario` é o número da carteira (16 dígitos, sem máscara).

## Consultas de referência

```sql
-- Autorizações de um beneficiário num período
SELECT numero_autorizacao, numero_item, numero_servico, nome_servico,
       data_autorizacao, nome_situacao_pedido, qtd_solicitada
FROM prata.autorizacao
WHERE numero_beneficiario = 501013894830096
  AND data_autorizacao BETWEEN TIMESTAMP '2026-01-01' AND TIMESTAMP '2026-12-31';

-- Negativas por prestador (volume)
SELECT numero_prestador, nome_prestador,
       COUNT(DISTINCT numero_autorizacao) AS autorizacoes_negadas
FROM prata.autorizacao
WHERE data_negativa IS NOT NULL
GROUP BY numero_prestador, nome_prestador
ORDER BY autorizacoes_negadas DESC;
```
