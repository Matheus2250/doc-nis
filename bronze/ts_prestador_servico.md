# ts_prestador_servico

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | TopSaúde (TMS) |

## Descrição

Cadastro de prestadores de serviço no TopSaúde: a ponte entre os dois mundos —
`cod_prestador_ts` (código interno TMS, double) ↔ `cod_prestador` (nrocontratado
GEAP, varchar). Contém dados cadastrais (nome, razão social, CRM, CNES,
endereço), tributos (IR/ISS/PIS/COFINS/CSLL/INSS), conselhos, porte,
classificação, bloqueios de pagamento e flags de relacionamento/rede.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_prestador | varchar | Prestador/contratado GEAP (varchar) — ponte com faturamento |
| 2 | cod_prestador_ts | double | Código do prestador no TopSaúde (double) |
| 3 | num_crm | varchar | CRM |
| 4 | cod_regional | double | Regional |
| 5 | ind_situacao | varchar | Situação cadastral |
| 6 | cod_prestador_editado | varchar | Código editado (correção) |
| 7 | ind_vinculacao | varchar | Vinculação |
| 8 | ind_tipo_pessoa | varchar | Tipo de pessoa (F/J) |
| 9 | nome_prestador | varchar | Nome do prestador |
| 10 | nome_contato | varchar | Nome do contato |
| 11 | nome_resp_tecnico | varchar | Responsável técnico |
| 12 | sgl_uf_conselho | varchar | UF do conselho |
| 13 | ind_preferencial | varchar | Prestador preferencial |
| 14 | ind_tipo_ir | double | Tipo de IR |
| 15 | perc_fixo_ir | decimal(4,2) | Percentual fixo de IR |
| 16 | sigla_conselho | varchar | Sigla do conselho |
| 17 | ind_tipo_iss | double | Tipo de ISS |
| 18 | perc_aliquota_iss | decimal(4,2) | Alíquota de ISS |
| 19 | txt_indicado_por | varchar | Indicado por |
| 20 | dt_atu | timestamp(3) | Data de atualização |
| 21 | dt_inclusao | timestamp(3) | Data de inclusão |
| 22 | usuario_inclusao | varchar | Usuário da inclusão |
| 23 | cod_porte | double | Porte |
| 24 | dt_ini_porte | timestamp(3) | Início do porte |
| 25 | ind_desconto_inss | varchar | Desconto de INSS |
| 26 | cod_entidade_ts | double | Entidade (TopSaúde) |
| 27 | ind_val_base_pgto | varchar | Valor base de pagamento |
| 28 | ind_tipo_pis | double | Tipo de PIS |
| 29 | ind_tipo_cofins | double | Tipo de COFINS |
| 30 | ind_tipo_csll | double | Tipo de CSLL |
| 31 | ind_critica_corpo_clinico | varchar | Crítica de corpo clínico |
| 32 | ind_pgto_corpo_clinico | varchar | Pagamento a corpo clínico |
| 33 | dt_ini_pgto_em | timestamp(3) | Início de pagamento (EM) |
| 34 | cod_situacao_esp | varchar | Situação especial |
| 35 | txt_obs_esp | varchar | Observação especial |
| 36 | dt_ini_fav_pgto | timestamp(3) | Início de favorecimento de pagamento |
| 37 | dt_fim_fav_pgto | timestamp(3) | Fim de favorecimento de pagamento |
| 38 | cod_tipo_prest_int | double | Tipo de prestador de intercâmbio |
| 39 | ind_encontro_contas | varchar | Encontro de contas |
| 40 | dia_encontro_contas | double | Dia do encontro de contas |
| 41 | cod_usuario_atu | varchar | Usuário da atualização |
| 42 | qtd_dep_desc_ir | double | Dependentes p/ desconto de IR |
| 43 | cod_prestador_ts_indica | double | Prestador TS que indica |
| 44 | cod_segmentacao | double | Segmentação |
| 45 | cod_prestador_ts_indica_ant | double | Prestador TS que indica (anterior) |
| 46 | cod_unidade_negocio | double | Unidade de negócio |
| 47 | cod_grupo_negocio | double | Grupo de negócio |
| 48 | ind_pendencia | varchar | Pendência |
| 49 | cod_conselho | double | Conselho |
| 50 | ind_imp_stand_by | varchar | Stand-by (impressão) |
| 51 | ind_imp_perfusionista | varchar | Perfusionista |
| 52 | dt_registro_pgto_rb | timestamp(3) | Registro de pagamento RB |
| 53 | ind_tipo_ato | double | Tipo de ato |
| 54 | cod_operadora_origem | double | Operadora de origem |
| 55 | cod_prestador_ts_vinculo | double | Prestador TS de vínculo |
| 56 | cod_porte_pgto_instrumentador | double | Porte de pagamento (instrumentador) |
| 57 | ind_tipo_analise_medica | varchar | Tipo de análise médica |
| 58 | txt_mensagem_autorizacao | varchar | Mensagem de autorização |
| 59 | num_inscricao_inss | varchar | Inscrição no INSS |
| 60 | ind_vinculacao_1 | varchar | Vinculação (2) |
| 61 | cod_natureza_organizacao | varchar | Natureza da organização |
| 62 | cod_retencao_tributos | varchar | Retenção de tributos |
| 63 | cod_inspetoria_ts | double | Inspetoria (TopSaúde) |
| 64 | ind_cad_liminar | varchar | Cadastro por liminar |
| 65 | cod_prestador_ts_ant | double | Código TS anterior |
| 66 | ind_rede_propria | varchar | Rede própria |
| 67 | ind_demonstra_iss | varchar | Demonstra ISS |
| 68 | ind_recolhimento_iss | varchar | Recolhe ISS |
| 69 | num_controle_conta_mxm | double | Controle de conta (mxm) |
| 70 | cod_prestador_inpart | varchar | Prestador Inpart (OPME) |
| 71 | ind_one_health | varchar | One Health |
| 72 | ind_site_sisamil | varchar | Site SISAMIL |
| 73 | ind_jobs_proprios | varchar | Jobs próprios |
| 74 | ind_mensagem_parcela | varchar | Mensagem de parcela |
| 75 | ultima_conta_mxm_atu | varchar | Última conta mxm atualizada |
| 76 | min_seq_endereco | decimal(38,18) | Sequência mínima de endereço |
| 77 | ind_consulta_previa_critica | varchar | Consulta prévia de crítica |
| 78 | ind_bloqueio_pgto | varchar | Bloqueio de pagamento |
| 79 | ind_autorizacao_online | varchar | Autorização online |
| 80 | txt_website_prestador | varchar | Website |
| 81 | site_prestador | varchar | Site do prestador |
| 82 | cod_unimed | double | Unimed |
| 83 | cod_motivo_exclusao | varchar | Motivo de exclusão |
| 84 | permite_bloqueio_pagamento | varchar | Permite bloqueio de pagamento |
| 85 | ind_pride_diamond | varchar | Pride Diamond |
| 86 | dt_ini_simples | timestamp(3) | Início (Simples) |
| 87 | ind_simples | varchar | Simples Nacional |
| 88 | dt_ult_atu_cadastral | timestamp(3) | Última atualização cadastral |
| 89 | dt_ult_apresentacao_contas | timestamp(3) | Última apresentação de contas |
| 90 | ind_memoria_calc | varchar | Memória de cálculo |
| 91 | num_operadora_ans | double | Operadora ANS |
| 92 | ind_tipo_calendario | varchar | Tipo de calendário |
| 93 | dt_incapacidade_fisica | timestamp(3) | Incapacidade física |
| 94 | dt_terceira_idade | timestamp(3) | Terceira idade |
| 95 | dt_inativo_coop | timestamp(3) | Inativo (cooperativa) |
| 96 | ind_nota_debito_credito | varchar | Nota de débito/crédito |
| 97 | ind_pgto_rb | varchar | Pagamento RB |
| 98 | ind_envio_aso | varchar | Envio de ASO |
| 99 | ind_tb_propria_sem_ac | varchar | Tabela própria sem AC |
| 100 | ind_auto_gerado | varchar | Auto gerado |
| 101 | ind_tabela_propria | varchar | Tabela própria |
| 102 | ind_prest_acred | varchar | Prestador acreditado |
| 103 | ind_ptu_400 | varchar | PTU-400 |
| 104 | ind_alto_custo | varchar | Alto custo |
| 105 | ind_autonomia_autorizacao | varchar | Autonomia de autorização |
| 106 | ind_tipo_intercambio | varchar | Tipo de intercâmbio |
| 107 | ind_integra_ged | varchar | Integra GED |
| 108 | ind_divulgacao | varchar | Divulgação |
| 109 | ind_ptu_a550 | varchar | PTU-A550 |
| 110 | ind_divulgacao_ptu_400 | varchar | Divulgação PTU-400 |
| 111 | ind_disponibilidade_es | varchar | Disponibilidade (ES) |
| 112 | ind_contratualizacao_es | varchar | Contratualização (ES) |
| 113 | dt_fim_entidade_filantropica | timestamp(3) | Fim (entidade filantrópica) |
| 114 | dt_ini_entidade_filantropica | timestamp(3) | Início (entidade filantrópica) |
| 115 | dt_contratualizacao | timestamp(3) | Data de contratualização |
| 116 | dt_ini_critica_em | timestamp(3) | Início da crítica (EM) |
| 117 | dat_credenciamento | timestamp(3) | Data de credenciamento |
| 118 | cod_camara | double | Câmara |
| 119 | cod_tipo_class_es | double | Tipo de classificação (ES) |
| 120 | cod_unimed_camara | double | Unimed câmara |
| 121 | cod_desconto | double | Desconto |
| 122 | num_folha_coop | varchar | Folha (cooperativa) |
| 123 | num_matricula_coop | varchar | Matrícula (cooperativa) |
| 124 | num_livro_coop | varchar | Livro (cooperativa) |
| 125 | nom_guia_medico | varchar | Guia médica (nome) |
| 126 | nome_razao_social | varchar | Razão social |
| 127 | val_limite_autonomia | decimal(12,2) | Limite de autonomia |
| 128 | pct_desconto | decimal(4,2) | Percentual de desconto |
| 129 | sigla_moeda_autonomia | varchar | Moeda da autonomia |
| 130 | ind_nivel_acred | varchar | Nível de acreditação |
| 131 | cod_inst_acred | varchar | Instituição acreditadora |
| 132 | qtd_prazo_entrega | double | Prazo de entrega |
| 133 | ind_separa_cob_seg_pai | varchar | Separa cobrança do segurado (pai) |
| 134 | ind_tipo_inss | double | Tipo de INSS |
| 135 | perc_aliquota_inss | decimal(4,2) | Alíquota de INSS |
| 136 | ind_optante | varchar | Optante |
| 137 | cod_segmentacao_rev | double | Segmentação (revisão) |
| 138 | ind_permite_compra_mat | varchar | Permite compra de material |
| 139 | ind_tit_espec | varchar | Título especial |
| 140 | indic_resid | varchar | Residência |
| 141 | ind_biometria_facial | varchar | Biometria facial |
| 142 | prse_nm_arquivo_foto | varchar | Arquivo de foto |
| 143 | ind_recolhimento_cofins | varchar | Recolhe COFINS |
| 144 | ind_recolhimento_csll | varchar | Recolhe CSLL |
| 145 | ind_recolhimento_ir | varchar | Recolhe IR |
| 146 | ind_recolhimento_pis | varchar | Recolhe PIS |
| 147 | ind_demonstra_cofins | varchar | Demonstra COFINS |
| 148 | ind_demonstra_csll | varchar | Demonstra CSLL |
| 149 | ind_demonstra_ir | varchar | Demonstra IR |
| 150 | ind_demonstra_pis | varchar | Demonstra PIS |
| 151 | txt_observacao_autorizacao | varchar | Observação de autorização |
| 152 | ind_txt_observacao_autorizacao | varchar | Flag observação de autorização |
| 153 | ind_visualiza_msg_pf | varchar | Visualiza mensagem PF |
| 154 | data_limite_acesso_portal | timestamp(3) | Limite de acesso ao portal |
| 155 | num_crm_bkp | varchar | CRM (backup) |
| 156 | database_pred | varchar | Origem no banco legado (database_pred) |

## Observações

- Ponte TMS → SISGEAP: `ts_ctm_nr_contas.cod_prestador_ts` → `ts_prestador_servico.cod_prestador_ts` → `cod_prestador` = `faturamento_consolidado.Nrocontratado` (integer — cast).
- `cod_prestador_ts` é `double`; `cod_prestador` é `varchar` (ex.: '20034750').
- Volume: 95.608 linhas (ago/2026).

## Consultas de referência

```sql
SELECT cod_prestador, cod_prestador_ts, nome_prestador, ind_situacao
FROM bronze.ts_prestador_servico
WHERE cod_prestador = '20034750';```
