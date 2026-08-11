# ts_ctm_nr_contas

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | TopSaúde (TMS) |

## Descrição

Contas médicas do sistema TopSaúde (TMS): cada linha é uma conta/guia enviada
em remessa (NR — Nota de Remessa). É a origem do lado "TS" da reconciliação
TMS × SISGEAP: a GSP do SISGEAP é derivada por `Nrogsp = cod_ts_conta + 6000000000`.
Contas de recurso (reversão/estorno) apontam a conta original via
`cod_ts_conta_srcrev` (NULL = conta original). Valores em três níveis:
informado × aprovado/calculado × glosa, além de dezenas de indicadores
(`ind_*`), códigos (`cod_*`) e campos de TISS/EFD-Reinf herdados do legado.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | mes_ano_ref | timestamp(3) | Mês/ano de referência (competência) da conta |
| 2 | cod_ts_nr | decimal(38,18) | NR (Nota de Remessa) TopSaúde |
| 3 | cod_ts_conta | decimal(38,18) | Conta TopSaúde; GSP = cod_ts_conta + 6000000000 |
| 4 | sbp_tposit_induso | varchar | Campo do TPoposit (TopSaúde) |
| 5 | cod_prestador_ts | double | Prestador no TopSaúde (→ ts_prestador_servico) |
| 6 | cod_local_exec_ts | double | Local de execução (TopSaúde) |
| 7 | cod_lotacao_ts | double | Lotação (TopSaúde) |
| 8 | cod_inspetoria_ts | double | Inspetoria (TopSaúde) |
| 9 | cod_inspetor_ts | double | Inspetor (TopSaúde) |
| 10 | cod_ts | double | Código (identificador) |
| 11 | cod_provedor_ts | double | Provedor (TopSaúde) |
| 12 | num_item_pagamento_ts | double | Item de pagamento (TopSaúde) |
| 13 | ind_faturamento | double | Indicador de faturamento |
| 14 | ind_tipo_alta | double | Tipo de alta |
| 15 | ind_situacao | double | Situação (→ ts_ctm_nr.ind_situacao → ts_situacao_remessa) |
| 16 | ind_reembolso_ptu | varchar | Reembolso (PTU) |
| 17 | ind_apos_dem | varchar | Indicador (flag) |
| 18 | ind_condicao_pgto | varchar | Condição de pagamento |
| 19 | ind_tipo_pessoa_contrato | varchar | Tipo de pessoa do contrato |
| 20 | ind_parto_normal | varchar | Parto normal |
| 21 | ind_isento | varchar | Isento |
| 22 | ind_parto_cesario | varchar | Parto cesáreo |
| 23 | ind_baixo_peso | varchar | Baixo peso |
| 24 | ind_obito_neonatal_2 | varchar | Indicador (flag) |
| 25 | ind_pre_natal | varchar | Pré-natal |
| 26 | ind_em_gestacao | varchar | Em gestação |
| 27 | ind_tipo_risco | varchar | Tipo de risco |
| 28 | ind_obito_neonatal_7 | varchar | Indicador (flag) |
| 29 | ind_sexo | varchar | Sexo |
| 30 | ind_transtorno_materno | varchar | Transtorno materno |
| 31 | ind_revisado_tiss | varchar | Revisado pelo TISS |
| 32 | ind_motivo_cesareana_rn368 | varchar | Motivo de cesariana (RN 368) |
| 33 | ind_obito_neonatal_1 | varchar | Indicador (flag) |
| 34 | ind_nota_obrigatoria | varchar | Nota obrigatória |
| 35 | ind_atualiza_matmed | varchar | Atualiza material médico |
| 36 | ind_fechado_rede | varchar | Fechado em rede |
| 37 | ind_custo_operacional | varchar | Custo operacional |
| 38 | ind_pgto_fixo | varchar | Pagamento fixo |
| 39 | ind_obito_neonatal_6 | varchar | Indicador (flag) |
| 40 | ind_obito_neonatal_4 | varchar | Indicador (flag) |
| 41 | ind_forma_cobranca_part | varchar | Forma de cobrança (participação) |
| 42 | ind_aborto | varchar | Aborto |
| 43 | ind_tipo_rateio | varchar | Tipo de rateio |
| 44 | ind_legado_copart | varchar | Coparticipação (legado) |
| 45 | ind_obito_neonatal_5 | varchar | Indicador (flag) |
| 46 | ind_acao_jud | varchar | Ação judicial |
| 47 | ind_copiar_int_cobrar | varchar | Copiar internação a cobrar |
| 48 | ind_obito_neonatal | varchar | Indicador (flag) |
| 49 | ind_acidente | varchar | Acidente |
| 50 | ind_obito_neonatal_3 | varchar | Indicador (flag) |
| 51 | ind_regulamentado | varchar | Regulamentado |
| 52 | ind_uso | varchar | Uso do registro (A ativo / R revisado) |
| 53 | ind_rn_sala_parto | varchar | RN em sala de parto |
| 54 | ind_liminar | varchar | Liminar |
| 55 | ind_complic_neonatal | varchar | Complicação neonatal |
| 56 | ind_puerperio | varchar | Puerpério |
| 57 | ind_carater | varchar | Caráter (eletivo/urgência) |
| 58 | ind_tipo_consulta | varchar | Tipo de consulta |
| 59 | ind_glosa_total | varchar | Glosa total |
| 60 | ind_situacao_ass | varchar | Situação do associado |
| 61 | ind_malha_itens | varchar | Malha de itens |
| 62 | ind_liberacao | varchar | Liberação |
| 63 | ind_tipo_contrato | varchar | Tipo de contrato |
| 64 | ind_legado_co | varchar | Conta odontológica (legado) |
| 65 | ind_obito_mulher | varchar | Óbito materno |
| 66 | ind_rn | varchar | Recém-nascido |
| 67 | ind_tipo_parto | varchar | Tipo de parto |
| 68 | ind_recem_nascido | varchar | Recém-nascido |
| 69 | ind_tipo_guia | varchar | Tipo de guia |
| 70 | ind_funcao_exec | varchar | Função do executante |
| 71 | ind_motivo_isento | varchar | Motivo de isenção |
| 72 | dt_prev_pgto | timestamp(3) | Data prevista de pagamento |
| 73 | dt_fp_rede | timestamp(3) | Data do FP em rede |
| 74 | dt_validade_carteira | timestamp(3) | Validade da carteira |
| 75 | dt_ini_cobranca | timestamp(3) | Início da cobrança |
| 76 | dt_entrega | timestamp(3) | Data de entrega |
| 77 | data_solicitacao | timestamp(3) | Data de solicitação |
| 78 | data_liberacao | timestamp(3) | Data de liberação |
| 79 | data_autorizacao | timestamp(3) | Data de autorização |
| 80 | data_ini_cobranca | timestamp(3) | Início da cobrança |
| 81 | data_autorizacao_limite | timestamp(3) | Limite da autorização |
| 82 | data_solicitacao_rev | timestamp(3) | Data de solicitação da revisão Data |
| 83 | data_nascimento | timestamp(3) | Data de nascimento |
| 84 | data_alteracao | timestamp(3) | Data de alteração |
| 85 | data_glosa_man | timestamp(3) | Data da glosa manual |
| 86 | dat_atendimento | timestamp(3) | Data do atendimento |
| 87 | data_inclusao | timestamp(3) | Data de inclusão |
| 88 | dat_alta_hospitalar | timestamp(3) | Data da alta hospitalar |
| 89 | dat_internacao | timestamp(3) | Data da internação |
| 90 | data_revisao | timestamp(3) | Data da revisão |
| 91 | data_fim_cobranca | timestamp(3) | Fim da cobrança |
| 92 | data_analise | timestamp(3) | Data da análise |
| 93 | cod_motivo_glosa | double | Motivo da glosa (código) |
| 94 | cod_ts_conta_srcrev | decimal(38,18) | Conta origem da reversão (NULL = conta original; recurso aponta para cá) |
| 95 | cod_empresa_so | double | Empresa (SO) |
| 96 | cod_rede | double | Rede |
| 97 | cod_ts_nr_srcrev | decimal(38,18) | NR origem da reversão |
| 98 | cod_tratamento | double | Tratamento |
| 99 | cod_sucursal | double | Sucursal |
| 100 | cod_entidade_ts_tit | double | Entidade do titular (TopSaúde) |
| 101 | cod_dependencia | double | Dependência |
| 102 | cod_prestador_ts_de | double | Prestador TS 'de' |
| 103 | cod_empresa_esp | double | Empresa (ESP) |
| 104 | cod_tipo_regime | double | Tipo de regime |
| 105 | cod_ts_tit | double | Titular (TopSaúde) |
| 106 | cod_empresa | double | Empresa |
| 107 | cod_tipo_contrato | double | Código (identificador) |
| 108 | cod_motivo_glosa_man | double | Motivo de glosa manual (código) |
| 109 | cod_acomodacao | double | Acomodação |
| 110 | cod_tipo_internacao | double | Tipo de internação |
| 111 | cod_empresa_mp | double | Empresa (MP) |
| 112 | cod_prestador_ts_para | double | Prestador TS 'para' |
| 113 | cod_empresa_pa | double | Empresa (PA) |
| 114 | cod_ts_conta_origem | decimal(38,18) | Conta TS de origem |
| 115 | cod_tipo_malha | double | Tipo de malha |
| 116 | cod_negociacao | double | Negociação |
| 117 | cod_empresa_outros | double | Empresa (outros) |
| 118 | cod_tipo_paciente | double | Tipo de paciente |
| 119 | cod_tipo_faturamento | varchar | Tipo de faturamento |
| 120 | cod_cid_4 | varchar | Código (identificador) |
| 121 | cod_cid_obito_2 | varchar | Código (identificador) |
| 122 | cod_cid_obito_6 | varchar | Código (identificador) |
| 123 | cod_cid_obito_7 | varchar | Código (identificador) |
| 124 | cod_cid_obito_5 | varchar | Código (identificador) |
| 125 | cod_cid_2 | varchar | Código (identificador) |
| 126 | cod_cid_obito_1 | varchar | Código (identificador) |
| 127 | cod_cid_obito | varchar | Código (identificador) |
| 128 | cod_cid_3 | varchar | Código (identificador) |
| 129 | cod_cbo_exec | varchar | Código (identificador) |
| 130 | cod_cid | varchar | Código (identificador) |
| 131 | cod_cid_obito_4 | varchar | Código (identificador) |
| 132 | cod_cbo_solic | varchar | Código (identificador) |
| 133 | cod_cbo | varchar | Código (identificador) |
| 134 | cod_cid_obito_3 | varchar | Código (identificador) |
| 135 | cod_versao_tiss | varchar | Versão do TISS |
| 136 | cod_operadora | varchar | Operadora |
| 137 | cod_operadora_contrato | varchar | Operadora do contrato |
| 138 | cod_plano | varchar | Plano |
| 139 | cod_procedimento_principal | varchar | Procedimento principal |
| 140 | cod_internacao | varchar | Código da internação |
| 141 | cod_prestador_exec | varchar | Prestador executante |
| 142 | cod_centro_custo | varchar | Centro de custo |
| 143 | cod_provedor | varchar | Provedor |
| 144 | cod_prestador_origem | varchar | Prestador de origem |
| 145 | cod_motivo_indefer | varchar | Motivo de indeferimento |
| 146 | cod_local_exec | varchar | Local de execução |
| 147 | cod_prestador_solic | varchar | Prestador solicitante |
| 148 | cod_prestador | varchar | Prestador/contratado GEAP (varchar) |
| 149 | cod_ts_contrato_outros | varchar | Código (identificador) |
| 150 | cod_ts_contrato_mp | varchar | Código (identificador) |
| 151 | cod_ts_contrato | varchar | Código (identificador) |
| 152 | cod_ts_contrato_so | varchar | Código (identificador) |
| 153 | cod_ts_contrato_pa | varchar | Código (identificador) |
| 154 | cod_ts_contrato_esp | varchar | Código (identificador) |
| 155 | cod_ts_contrato_pagar | varchar | Código (identificador) |
| 156 | cod_funcao_titular | varchar | Função do titular |
| 157 | cod_usuario_lock | varchar | Usuário que bloqueou |
| 158 | cod_usuario_glosa_man | varchar | Usuário da glosa manual |
| 159 | cod_usuario_fp_rede | varchar | Usuário do FP em rede |
| 160 | cod_barras_ged | varchar | Código de barras (GED) |
| 161 | num_controle_arq | double | Controle de arquivo |
| 162 | num_parcela | double | Parcela |
| 163 | num_item_pagamento_ts_df | double | Número (identificador) |
| 164 | num_insc_fiscal_origem_bkp | double | Inscrição fiscal de origem (backup) |
| 165 | num_carteira_cam | double | Número da carteira |
| 166 | num_item_pagamento_ts_ad | double | Número (identificador) |
| 167 | num_cpf | double | CPF |
| 168 | num_seq_cobranca_nd | double | Sequência de cobrança |
| 169 | num_cpf_solic | varchar | CPF do solicitante |
| 170 | num_pedido | varchar | Número do pedido |
| 171 | num_grd | varchar | Remessa (GRD); varchar → cast para INT em joins |
| 172 | num_declara_nasc_vivos_10 | varchar | Número (identificador) |
| 173 | num_declara_nasc_vivos_9 | varchar | Número (identificador) |
| 174 | num_declara_nasc_vivos_5 | varchar | Número (identificador) |
| 175 | num_declara_nasc_vivos_2 | varchar | Número (identificador) |
| 176 | num_declara_nasc_vivos_7 | varchar | Número (identificador) |
| 177 | num_declara_nasc_vivos | varchar | Número (identificador) |
| 178 | num_declara_nasc_vivos_8 | varchar | Número (identificador) |
| 179 | num_crm_exec | varchar | CRM do executante |
| 180 | num_declara_nasc_vivos_6 | varchar | Número (identificador) |
| 181 | num_declara_nasc_vivos_3 | varchar | Número (identificador) |
| 182 | num_declara_nasc_vivos_4 | varchar | Número (identificador) |
| 183 | num_cns | varchar | CNS |
| 184 | num_contrato | varchar | Número do contrato |
| 185 | num_internacao | varchar | Internação |
| 186 | num_autorizacao_bi | varchar | Autorização BI |
| 187 | num_integracao_contabil_r | varchar | Integração contábil (revisão) |
| 188 | num_integracao_contabil | varchar | Integração contábil |
| 189 | num_declara_obito_7 | varchar | Número (identificador) |
| 190 | num_declara_obito_5 | varchar | Número (identificador) |
| 191 | num_declara_obito_2 | varchar | Número (identificador) |
| 192 | num_declara_obito | varchar | Número (identificador) |
| 193 | num_associado_trocado | varchar | Associado trocado |
| 194 | num_declara_obito_3 | varchar | Número (identificador) |
| 195 | num_declara_obito_6 | varchar | Número (identificador) |
| 196 | num_declara_obito_4 | varchar | Número (identificador) |
| 197 | num_declara_obito_1 | varchar | Número (identificador) |
| 198 | num_associado | varchar | Matrícula do associado |
| 199 | num_guia_prestador | varchar | Guia do prestador |
| 200 | num_guia | varchar | Guia |
| 201 | num_guia_operadora | varchar | Guia da operadora |
| 202 | num_guia_principal | varchar | Guia principal |
| 203 | num_guia_solic_internacao | varchar | Guia de solicitação de internação |
| 204 | nom_plano | varchar | Nome do plano |
| 205 | nome_profissional_exec | varchar | Profissional executante |
| 206 | nome_prestador_para | varchar | Prestador 'para' |
| 207 | nome_prestador_de | varchar | Prestador 'de' |
| 208 | nome_prestador_origem | varchar | Prestador de origem |
| 209 | nom_solic_profissional | varchar | Profissional solicitante |
| 210 | nom_prestador_solic | varchar | Prestador solicitante |
| 211 | nom_contrato | varchar | Nome do contrato |
| 212 | nom_associado_info | varchar | Nome do associado |
| 213 | mes_ano_ref_utl | timestamp(3) | Mês/ano de referência (último) |
| 214 | mes_ano_ref_srcrev | timestamp(3) | Mês/ano de referência da reversão |
| 215 | qtd_nascido_morto | double | Nascidos mortos |
| 216 | qtd_obito_neonatal | double | Óbitos neonatais |
| 217 | qtd_itens_aprovados | double | Itens aprovados |
| 218 | qtd_confirmado | double | Confirmado |
| 219 | qtd_obito_precoce | double | Óbitos precoces |
| 220 | qtd_itens_glosados | double | Itens glosados |
| 221 | qtd_itens_info | double | Itens informados |
| 222 | qtd_itens_lidos | double | Itens lidos |
| 223 | qtd_obito_tardio | double | Óbitos tardios |
| 224 | qtd_nascido_vivo_a_termo | double | Nascidos vivos a termo |
| 225 | qtd_tempo_doenca | double | Tempo de doença |
| 226 | qtd_nascido_vivo_pre | double | Nascidos vivos pré-termo |
| 227 | qtd_idade | decimal(38,18) | Idade |
| 228 | qtd_obtito_neonatal | double | Óbitos neonatais (sic — legado) |
| 229 | val_total_recuperacao_sinistro | decimal(14,2) | Recuperação de sinistro |
| 230 | val_total_glosa | decimal(14,2) | Glosa total |
| 231 | val_glosa_man_contrato | decimal(14,2) | Glosa manual (contrato) |
| 232 | valor_taxa | decimal(13,2) | Taxa |
| 233 | val_total_informado | decimal(14,2) | Total informado |
| 234 | val_total_aprovado | decimal(14,2) | Total aprovado/calculado |
| 235 | val_total_opme | decimal(10,2) | Total OPME |
| 236 | val_total_medicamentos | decimal(14,2) | Total medicamentos |
| 237 | val_total_geral_guia | decimal(14,2) | Total geral da guia |
| 238 | val_total_glosa_man | decimal(14,2) | Glosa manual |
| 239 | val_total_diarias | decimal(14,2) | Total diárias |
| 240 | val_informado_revisao | decimal(14,2) | Informado na revisão (usado em recursos) |
| 241 | val_total_taxa_adm | decimal(14,2) | Taxa administrativa |
| 242 | val_total_calculado | decimal(14,2) | Total calculado |
| 243 | val_total_franquia | decimal(14,2) | Franquia |
| 244 | val_total_honorarios | decimal(14,2) | Total honorários |
| 245 | val_total_tx_alugueis | decimal(14,2) | Taxa de aluguéis |
| 246 | val_total_filme | decimal(14,2) | Filme |
| 247 | val_prev_cob | decimal(14,2) | Previsão de cobrança |
| 248 | val_lib_pgto_ant | decimal(14,2) | Liberado anteriormente |
| 249 | val_total_df_proc | decimal(14,2) | DF de procedimentos |
| 250 | val_total_aprovado_dif | decimal(14,2) | Diferença do aprovado (revisão) |
| 251 | val_glosa_extra | decimal(14,2) | Glosa extra |
| 252 | val_conta | decimal(14,2) | Valor da conta |
| 253 | val_lib_pgto | decimal(14,2) | Valor liberado para pagamento |
| 254 | val_carregado | decimal(14,2) | Valor carregado |
| 255 | val_total_procedimento | decimal(14,2) | Total procedimentos |
| 256 | val_total_aprovado_ant | decimal(14,2) | Aprovado anteriormente |
| 257 | val_total_materiais | decimal(14,2) | Total materiais |
| 258 | val_total_gases_medicinais | decimal(14,2) | Gases medicinais |
| 259 | val_total_df_proc_dif | decimal(14,2) | DF de procedimentos (diferença) |
| 260 | val_total_conta_excedente | decimal(14,2) | Conta excedente |
| 261 | val_tot_geral_glosa | decimal(14,2) | Total geral de glosa |
| 262 | hora_internacao | double | Hora da internação |
| 263 | cpf_solicitante | double | CPF do solicitante |
| 264 | seq_endereco | double | Sequência do endereço |
| 265 | tipo_preco | double | Tipo de preço |
| 266 | hora_atendimento | double | Hora do atendimento |
| 267 | cpf_executante | double | CPF do executante |
| 268 | cnpj_solicitante_bkp | double | CNPJ do solicitante (backup) |
| 269 | cd_uni_hosp | double | Unidade hospitalar |
| 270 | ft_mult_amb | double | Fator multiplicador ambulatorial |
| 271 | hora_alta | double | Hora da alta |
| 272 | cd_excecao | varchar | Código de exceção |
| 273 | tipo_inclusao | varchar | Tipo de inclusão |
| 274 | tipo_tempo_doenca | varchar | Tipo de tempo de doença |
| 275 | tipo_prestador_origem | varchar | Tipo de prestador de origem |
| 276 | tipo_associado | varchar | Tipo de associado |
| 277 | tipo_doenca | varchar | Tipo de doença |
| 278 | uf_responsavel | varchar | UF responsável |
| 279 | uf_solicitante | varchar | UF do solicitante |
| 280 | sgl_uf_exec | varchar | UF de execução |
| 281 | tipo_situacao | varchar | Tipo de situação |
| 282 | hora_fim | varchar | Hora de fim |
| 283 | hora_inicio | varchar | Hora de início |
| 284 | cnes | varchar | CNES |
| 285 | sgl_conselho_exec | varchar | Sigla do conselho (executante) |
| 286 | sgl_conselho_resp | varchar | Sigla do conselho (responsável) |
| 287 | sgl_conselho_solic | varchar | Sigla do conselho (solicitante) |
| 288 | declaracao_nascido6 | varchar | Declaração de nascido vivo (6) |
| 289 | crm_responsavel | varchar | CRM do responsável |
| 290 | crm_solicitante | varchar | CRM do solicitante |
| 291 | usuario_analise | varchar | Usuário da análise |
| 292 | usuario_revisao | varchar | Usuário da revisão |
| 293 | usuario_inclusao | varchar | Usuário da inclusão |
| 294 | usuario_alteracao | varchar | Usuário da alteração |
| 295 | usuario_digita | varchar | Usuário digitador |
| 296 | usuario_liberacao | varchar | Usuário da liberação |
| 297 | obs_revisao_tiss | varchar | Observação da revisão TISS |
| 298 | id_benef_tiss | varchar | Beneficiário no TISS |
| 299 | txt_inf_prestador | varchar | Informações do prestador |
| 300 | txt_recusa_recurso_glosa_cta | varchar | Recusa de recurso de glosa (conta) |
| 301 | txt_arquivo | varchar | Arquivo |
| 302 | txt_indicacao_clinica | varchar | Indicação clínica |
| 303 | txt_motivo_glosa | varchar | Motivo de glosa (texto) |
| 304 | txt_justificativa_operadora | varchar | Justificativa da operadora |
| 305 | txt_obs_extrato | varchar | Observação do extrato |
| 306 | txt_obs_geral | varchar | Observações gerais |
| 307 | txt_justificativa | varchar | Justificativa |
| 308 | txt_obs_faturamento | varchar | Observação de faturamento |
| 309 | dt_fechado_co | timestamp(3) | Data de fechamento (CO) |
| 310 | dt_fechado_in | timestamp(3) | Data de fechamento (IN) |
| 311 | ind_reversao_partic | varchar | Reversão de participação |
| 312 | ind_intercambio | varchar | Intercâmbio |
| 313 | cod_unimed_lcob_grupo | double | Grupo Unimed (lote de cobrança) |
| 314 | cod_unimed_lcob | double | Unimed (lote de cobrança) |
| 315 | num_cd_nota | varchar | Número da nota |
| 316 | ind_nota_principal | varchar | Nota principal |
| 317 | dt_confirm_envio_intercam | timestamp(3) | Confirmação de envio (intercâmbio) |
| 318 | sq_protoc | double | Sequência do protocolo |
| 319 | in_agrupa_contas | double | Agrupa contas |
| 320 | data_atu | timestamp(3) | Data de atualização |
| 321 | r507_cd_cnes | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 322 | r702_cd_munic_cont_exec | double | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 323 | r502_id_liminar | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 324 | r502_tp_pessoa | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 325 | r502_nr_cnpj_cpf_bkp | double | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 326 | r502_cd_cnes_cont_exec | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 327 | r502_cd_munic_cont_exec | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 328 | r702_tp_pessoa | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 329 | r702_nr_cnpj_cpf_bkp | double | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 330 | r702_cd_cnes_cont_exec | varchar | Campo eSocial/EFD-Reinf (R-5xx/R-7xx) |
| 331 | ind_capitation_prestador | varchar | Capitação (prestador) |
| 332 | ind_orcamento_global | varchar | Orçamento global |
| 333 | val_outras_modalidades | decimal(14,2) | Outras modalidades |
| 334 | num_item_pagamento_ts_cap | double | Item de pagamento (capitação) |
| 335 | cod_negociacao_cap | double | Negociação (capitação) |
| 336 | ind_cobertura_especial | varchar | Cobertura especial |
| 337 | ind_regime_atendimento | varchar | Regime de atendimento |
| 338 | ind_saude_ocupacional | varchar | Saúde ocupacional |
| 339 | val_rateio | decimal(14,2) | Valor de rateio |
| 340 | cod_regime_atd | varchar | Regime de atendimento |
| 341 | cod_saude_ocp | varchar | Saúde ocupacional |
| 342 | cod_cobertura_esp | varchar | Cobertura especial |
| 343 | cod_tipo_atd | double | Tipo de atendimento |
| 344 | num_internacao_inf | varchar | Internação infantil |
| 345 | r502_dt_ult_autoriz | timestamp(3) | Última autorização (R-502) |
| 346 | num_item_cobranca_co_ts | double | Item de cobrança (CO) |
| 347 | num_grd_origem | varchar | Remessa de origem |
| 348 | mes_ano_ref_origem | timestamp(3) | Mês/ano de referência de origem |
| 349 | cod_prestador_ts_origem | double | Prestador TS de origem |
| 350 | num_guia_principal_calc | varchar | Guia principal (cálculo) |
| 351 | num_guia_origem | varchar | Guia de origem |
| 352 | data_entrega | timestamp(3) | Data de entrega |
| 353 | ind_refaturar | varchar | Refaturar |
| 354 | ind_tipo_pessoa_origem | varchar | Tipo de pessoa de origem |
| 355 | cd_cnes_cont_origem | varchar | CNES de origem |
| 356 | num_cnpj_cpf_origem_bkp | double | CNPJ/CPF de origem (backup) |
| 357 | num_cnpj_solicitante | varchar | CNPJ do solicitante |
| 358 | cnpj_solicitante | varchar | CNPJ do solicitante |
| 359 | num_cnpj_cpf_origem | varchar | CNPJ/CPF de origem |
| 360 | num_insc_fiscal_origem | varchar | Inscrição fiscal de origem |
| 361 | r502_nr_cnpj_cpf | varchar | CNPJ/CPF (R-502) |
| 362 | r702_nr_cnpj_cpf | varchar | CNPJ/CPF (R-702) |
| 363 | database_pred | varchar | Origem no banco legado (database_pred) |

## Observações

- Chave: `cod_ts_conta` (conta); `num_grd` = número da remessa (GRD).
- Ponte com o SISGEAP: `CAST((cod_ts_conta + 6000000000) AS BIGINT)` = `faturamento_consolidado.Nrogsp` (confirmado pelo batimento `geap_ti029_batimento_remessa_tms`).
- `cod_ts_conta_srcrev` preenchido ⇒ conta de recurso/reversão (aponta a conta original); sem esse preenchimento ⇒ conta original.
- Situação: `ind_situacao` → `ts_ctm_nr.ind_situacao` → `ts_situacao_remessa.nome_situacao`.
- Prestador: `cod_prestador_ts` → `ts_prestador_servico.cod_prestador_ts` → `cod_prestador` (nrocontratado GEAP).
- `num_grd` é `varchar` aqui (e inteiro na TI029) — cast explícito em joins.
- `cod_ts_conta` é `decimal(38,18)` com conteúdo inteiro — cast para BIGINT antes da soma do offset.
- Datas em `timestamp(3)`; valores monetários em `decimal(14,2)` (ou `decimal(10,2)`/`(13,2)`).
- Volume: 21.167.447 linhas (ago/2026).

## Consultas de referência

```sql
SELECT CAST((cod_ts_conta + 6000000000) AS BIGINT) AS Nrogsp,
       CAST(num_grd AS INT) AS Remessa,
       cod_prestador_ts, mes_ano_ref,
       val_total_informado, val_total_aprovado, val_total_glosa
FROM bronze.ts_ctm_nr_contas
WHERE cod_prestador_ts = 20034750
  AND cod_ts_conta_srcrev IS NULL
  AND mes_ano_ref >= TIMESTAMP '2026-01-01'
LIMIT 10;```
