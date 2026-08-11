# guia

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Guias de prestador (TISS) por etapa de processamento: dados do documento,
prestador, beneficiário, autorização, valores (informado/calculado/glosa) e
situação (processamento, quitação, devolução). Cada linha representa uma etapa
(ex.: "GUIA QUITADA" — `etapa` + `num_ord_etapa`). Base para análise de
pagamentos, glosas e fluxo de guias.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | etapa | string | Etapa do processamento (ex.: GUIA QUITADA) |
| 2 | num_ord_etapa | int | Ordem da etapa |
| 3 | nro_remessa_prestador | varchar | Número da remessa do prestador |
| 4 | cod_ts_conta | decimal(38,18) | Código interno da conta no TopSaúde |
| 5 | nrogsp | decimal(38,0) | Número da GSP |
| 6 | cod_prestador | varchar | Código do prestador |
| 7 | nome_prestador | string | Nome do prestador |
| 8 | ufprestador | string | UF do prestador |
| 9 | ua | string | Sigla da Unidade de Atendimento |
| 10 | nrocidadeprestador | int | Código da cidade do prestador |
| 11 | cidadeprestador | string | Cidade do prestador |
| 12 | idmf | string | CNPJ/CPF do prestador |
| 13 | nmefantasia | string | Nome fantasia do prestador |
| 14 | desclasse | string | Classe do prestador (HOSPITAL GERAL, MEDICO...) |
| 15 | mes_ano_referencia | timestamp | Mês/ano de referência |
| 16 | dt_importacao | timestamp | Data de importação |
| 17 | cod_cid | string | CID primário |
| 18 | cod_cid_2 | string | CID secundário |
| 19 | cod_cid_3 | string | CID terciário |
| 20 | cod_cid_4 | string | CID quaternário |
| 21 | cod_cid_obito | string | CID de óbito |
| 22 | cod_cid_obito_1 | string | CID de óbito 2 |
| 23 | cod_cid_obito_2 | string | CID de óbito 3 |
| 24 | cod_cid_obito_3 | string | CID de óbito 4 |
| 25 | cod_cid_obito_4 | string | CID de óbito 5 |
| 26 | ind_sexo | string | Sexo (M/F) |
| 27 | cod_acomodacao | double | Código da acomodação |
| 28 | nome_acomodacao | string | Acomodação |
| 29 | ind_tipo_alta | double | Tipo de alta |
| 30 | nome_alta | string | Nome do tipo de alta |
| 31 | ind_carater | varchar | Caráter do atendimento (código) |
| 32 | nome_carater | string | Caráter do atendimento |
| 33 | ind_tipo_consulta | varchar | Tipo de consulta (código) |
| 34 | desc_tipo_consulta | string | Tipo de consulta (Primeira Consulta...) |
| 35 | ind_glosa_total | string | Flag glosa total (S/N) |
| 36 | ind_recem_nascido | string | Flag recém-nascido |
| 37 | data_autorizacao | timestamp | Data da autorização |
| 38 | data_liberacao | timestamp | Data de liberação |
| 39 | data_solicitacao | timestamp | Data de solicitação |
| 40 | data_ini_cobranca | timestamp | Início da cobrança |
| 41 | data_alteracao | timestamp | Data de alteração |
| 42 | dat_internacao | timestamp | Data de internação |
| 43 | cod_cbo | string | CBO |
| 44 | cod_cbo_exec | varchar | CBO do executante |
| 45 | cod_cbo_solic | varchar | CBO do solicitante |
| 46 | cod_prestador_exec | varchar | Prestador executante |
| 47 | nome_profissional_exec | string | Nome do profissional executante |
| 48 | cod_prestador_solic | varchar | Prestador solicitante |
| 49 | nom_prestador_solic | string | Nome do prestador solicitante |
| 50 | num_guia_prestador | varchar | Número da guia do prestador |
| 51 | num_internacao | varchar | Número da internação |
| 52 | cod_internacao | varchar | Código da internação |
| 53 | cod_tipo_internacao | double | Tipo de internação (código) |
| 54 | nom_tipo_internacao | string | Tipo de internação |
| 55 | num_guia_principal | varchar | Guia principal |
| 56 | num_guia_solic_internacao | varchar | Guia de solicitação de internação |
| 57 | usuario_analise | string | Usuário da análise |
| 58 | usuario_revisao | string | Usuário da revisão |
| 59 | ind_regime_atendimento | string | Regime de atendimento (código) |
| 60 | desc_regime_atendimento | string | Regime de atendimento (Ambulatorial...) |
| 61 | dt_devolucao | timestamp | Data de devolução |
| 62 | dt_fechamento_tecnico | timestamp | Fechamento técnico |
| 63 | dt_quitada | timestamp | Data de quitação |
| 64 | tipoguia | int | Tipo de guia (código) |
| 65 | destipoguia | string | Tipo de guia (Consulta, Internação...) |
| 66 | ind_uso | string | Indicador de uso (A = Apresentação, R = Recurso) |
| 67 | ind_situacao | double | Situação (código) |
| 68 | nome_situacao | string | Situação |
| 69 | obs_devolucao | string | Observação de devolução |
| 70 | data_emissao | timestamp | Data de emissão |
| 71 | usuario_liberacao | string | Usuário da liberação |
| 72 | ind_tipo_pessoa_contrato | string | Tipo de pessoa do contrato (J/F) |
| 73 | desc_tipo_pessoa_contrato | string | Tipo de pessoa (Jurídica/Física) |
| 74 | cod_tipo_contrato | double | Tipo de contrato (código) |
| 75 | nome_tipo_contrato | string | Tipo de contrato |
| 76 | num_contrato | varchar | Número do contrato |
| 77 | sglconveniada | string | Sigla da conveniada |
| 78 | nom_contrato | string | Nome do contrato (ex.: MINISTÉRIO DA SAÚDE) |
| 79 | cod_operadora | varchar | Código da operadora |
| 80 | cod_plano | varchar | Código do plano |
| 81 | nom_plano | string | Nome do plano |
| 82 | num_guia | varchar | Número da guia |
| 83 | autorizacao | string | Número da autorização |
| 84 | nrosenhaautorizacaomae | string | Senha da autorização mãe |
| 85 | tpoaut | string | Tipo da autorização (Mãe, Filha...) |
| 86 | idcliente | string | "nroinscricao-seqcliente" do beneficiário |
| 87 | num_associado | string | Número da carteira do beneficiário |
| 88 | nome_cidadebeneficiario | string | Cidade do beneficiário |
| 89 | sgl_uf_beneficiario | string | UF do beneficiário |
| 90 | nrocidadebeneficiario | int | Código da cidade do beneficiário |
| 91 | data_nascimento | timestamp | Data de nascimento |
| 92 | data_atendimento | timestamp | Data do atendimento |
| 93 | idadenoatendimento | int | Idade no atendimento |
| 94 | faixaetariaans | string | Faixa etária ANS |
| 95 | faixaetariageap | string | Faixa etária GEAP |
| 96 | tipo_associado | string | Tipo de associado (T, D...) |
| 97 | desc_tipo_associado | string | Tipo de associado (TITULAR...) |
| 98 | cod_tratamento | double | Código do tratamento |
| 99 | nome_tratamento | string | Nome do tratamento |
| 100 | cod_motivo_devolucao | double | Motivo de devolução (código) |
| 101 | desc_motivo_devolucao | string | Motivo de devolução |
| 102 | cod_versao_tiss | varchar | Versão do TISS |
| 103 | vlrinformado | decimal(19,4) | Valor informado |
| 104 | vlrcalculado | decimal(19,4) | Valor calculado |
| 105 | vlrglosa | decimal(20,4) | Valor da glosa |
| 106 | cod_motivo_glosa | double | Motivo da glosa (código) |
| 107 | desc_motivo_glosa | string | Motivo da glosa |
| 108 | qtd_itens_aprovados | decimal | Quantidade de itens aprovados |
| 109 | qtd_itens_glosados | decimal | Quantidade de itens glosados |
| 110 | qtd_itens_lidos | decimal | Quantidade de itens lidos |
| 111 | qtd_confirmado | decimal | Quantidade confirmada |
| 112 | vlrtotal_glosa_man | decimal | Total de glosa manual |
| 113 | vlrtotal_mareiais | decimal | Total de materiais |
| 114 | vlrtotal_opme | decimal | Total de OPME |
| 115 | vlrtotal_honorarios | decimal | Total de honorários |
| 116 | sitprocessamento | int | Situação de processamento (código) |
| 117 | sitdescricao | string | Situação de processamento (Direx - QUITACAO...) |
| 118 | sitgsp | integer | Situação da GSP |

## Amostra de dados (2 linhas)

| etapa | nrogsp | nome_prestador | tipoguia | destipoguia | num_associado | vlrinformado | vlrcalculado | vlrglosa | sglconveniada |
|---|---|---|---|---|---|---|---|---|---|
| GUIA QUITADA | 2214340826 | HOSPITAL AEROPORTO LTDA | 16 | Consulta | 905001048290040 | 78.5000 | 78.5000 | 0.0000 | MS |
| GUIA QUITADA | 6095362910 | IRACEMA CUNHA RIBEIRO GONCALVES | 16 | Consulta | 302001015540081 | 100.0000 | 0.0000 | 100.0000 | MS |

## Observações

- A mesma guia pode ter várias linhas (uma por `etapa`). Filtrar por
  `etapa = 'GUIA QUITADA'` (ou `num_ord_etapa` máximo) para visão de
  pagamento/quitação.
- `ind_uso = 'A'` = apresentação; `'R'` = recurso.
- Glosa total indicada por `ind_glosa_total = 'S'` e `vlrglosa = vlrinformado`.
- `nrogsp` é decimal(38,0) — tratar como bigint/string em joins.
- CIDs podem vir vazios.

## Consultas de referência

```sql
-- Valor pago por mês de quitação e classe de prestador
SELECT date_format(dt_quitada, '%Y-%m') AS mes, desclasse,
       SUM(vlrcalculado) AS total
FROM prata.guia
WHERE etapa = 'GUIA QUITADA' AND dt_quitada >= TIMESTAMP '2026-01-01'
GROUP BY 1, 2
ORDER BY 1, total DESC;

-- Guias com glosa total
SELECT num_guia, nome_prestador, vlrinformado, vlrglosa, desc_motivo_glosa
FROM prata.guia
WHERE ind_glosa_total = 'S'
  AND dt_quitada >= TIMESTAMP '2026-01-01'
LIMIT 20;
```
