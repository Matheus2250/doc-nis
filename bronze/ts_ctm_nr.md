# ts_ctm_nr

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | TopSaúde (TMS) |

## Descrição

Remessas (NR — Nota de Remessa) do sistema TopSaúde: cabeçalho do lote de
contas enviado, com situações (protocolada, processada, devolvida...), valores
agregados do lote (bruto, aprovado, glosa, IR, taxas), datas do fluxo
(postagem, devolução, pagamento, FA/CFA/CFT/CFP) e usuários responsáveis.
`num_grd` é o número da remessa; `ind_uso` distingue registro ativo ('A') de
revisão ('R'); `dt_devolucao`/`obs_devolucao` marcam devoluções.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | mes_ano_ref | timestamp(3) | Mês/ano de referência (competência) da remessa |
| 2 | cod_ts_nr | decimal(38,18) | NR (Nota de Remessa) TopSaúde |
| 3 | sbp_tposit_induso | varchar | Campo do TPoposit (TopSaúde) |
| 4 | num_item_pagamento_ts | double | Item de pagamento (TopSaúde) |
| 5 | cod_prestador_ts | double | Prestador no TopSaúde (→ ts_prestador_servico) |
| 6 | cod_inspetoria_ts | double | Inspetoria (TopSaúde) |
| 7 | cod_usuario_atu | varchar | Usuário da atualização |
| 8 | ind_situacao_rede | double | Situação na rede |
| 9 | ind_situacao | double | Situação (→ ts_situacao_remessa) |
| 10 | ind_situacao_co | double | Situação no CO |
| 11 | ind_condicao_pgto | varchar | Condição de pagamento |
| 12 | ind_forma_parcelamento | varchar | Forma de parcelamento |
| 13 | ind_revisado_tiss | varchar | Revisado pelo TISS |
| 14 | ind_desconto_glosas | varchar | Desconto de glosas |
| 15 | ind_fecha_dig_com_div | varchar | Fechamento de digitação com divergência |
| 16 | ind_job_execute | varchar | Job executado |
| 17 | ind_pgto_fixo | varchar | Pagamento fixo |
| 18 | ind_liberacao | varchar | Liberação |
| 19 | ind_processado | varchar | Processado |
| 20 | ind_pgto_fixo_manual | varchar | Pagamento fixo manual |
| 21 | ind_uso | varchar | Uso (A ativo / R revisado) |
| 22 | ind_forma_valor | varchar | Forma do valor |
| 23 | ind_sem_analise | varchar | Sem análise |
| 24 | ind_impostos | varchar | Impostos |
| 25 | ind_reanalise | varchar | Reanálise |
| 26 | ind_devolucao_fatura | varchar | Devolução de fatura |
| 27 | ind_vinculacao | varchar | Vinculação |
| 28 | dt_prev_pgto | timestamp(3) | Data prevista de pagamento |
| 29 | dt_provisao_pgto | timestamp(3) | Data de provisão de pagamento |
| 30 | dt_interface_matmed | timestamp(3) | Interface mat-med |
| 31 | dt_cancelamento_fp | timestamp(3) | Cancelamento do FP |
| 32 | dt_fechado_digitacao | timestamp(3) | Fechamento da digitação |
| 33 | dt_fa | timestamp(3) | Data do FA (faturamento/aprovação) |
| 34 | dt_ini_atendimento | timestamp(3) | Início do atendimento |
| 35 | dt_postagem | timestamp(3) | Data de postagem |
| 36 | dt_limite_fechamento | timestamp(3) | Limite de fechamento |
| 37 | dt_devolucao | timestamp(3) | Data de devolução |
| 38 | dt_atualiza_caixa | timestamp(3) | Atualização de caixa |
| 39 | dt_cfa | timestamp(3) | Data do CFA (contas a faturar) |
| 40 | dt_cancelamento_ft | timestamp(3) | Cancelamento do FT |
| 41 | dt_pagamento | timestamp(3) | Data de pagamento |
| 42 | dt_importacao_arquivo | timestamp(3) | Importação do arquivo |
| 43 | dt_registro_devolucao | timestamp(3) | Registro da devolução |
| 44 | dt_fim_atendimento | timestamp(3) | Fim do atendimento |
| 45 | dt_entrega_original | timestamp(3) | Entrega original |
| 46 | dt_agregacao | timestamp(3) | Data de agregação |
| 47 | dt_recepcao_fisico | timestamp(3) | Recepção física |
| 48 | dt_limite_auditoria | timestamp(3) | Limite de auditoria |
| 49 | dt_fechamento_tecnico | timestamp(3) | Fechamento técnico |
| 50 | data_emissao_fatura | timestamp(3) | Emissão da fatura |
| 51 | data_processamento | timestamp(3) | Data de processamento |
| 52 | data_emissao | timestamp(3) | Data de emissão |
| 53 | data_digitacao | timestamp(3) | Data de digitação |
| 54 | data_atualizacao | timestamp(3) | Data de atualização |
| 55 | data_solicitacao_rev | timestamp(3) | Data de solicitação da revisão Data |
| 56 | data_entrega | timestamp(3) | Data de entrega |
| 57 | cod_ts_nr_srcrev | decimal(38,18) | NR origem da reversão |
| 58 | cod_ts_cm_nf | decimal(38,18) | NF da conta médica |
| 59 | cod_motivo_glosa | double | Motivo de glosa (código) |
| 60 | cod_motivo_devolucao | double | Motivo da devolução (código) |
| 61 | cod_versao_tiss | varchar | Versão do TISS |
| 62 | cod_operadora | varchar | Operadora |
| 63 | cod_prestador | varchar | Prestador/contratado GEAP (varchar) |
| 64 | cod_usuario_cfa | varchar | Usuário do CFA |
| 65 | cod_usuario_fa | varchar | Usuário do FA |
| 66 | cod_usuario_dev | varchar | Usuário da devolução |
| 67 | cod_usuario_cft | varchar | Usuário do CFT |
| 68 | cod_usuario_protocolo | varchar | Usuário do protocolo |
| 69 | cod_usuario_fecha_digitacao | varchar | Usuário do fechamento de digitação |
| 70 | cod_usuario_fp | varchar | Usuário do FP |
| 71 | cod_usuario_ft | varchar | Usuário do FT |
| 72 | cod_usuario_cfp | varchar | Usuário do CFP |
| 73 | cod_lote_devolucao | varchar | Lote de devolução |
| 74 | cod_lote | varchar | Lote |
| 75 | num_grd_srcrev | double | Remessa origem da reversão (double) |
| 76 | num_item_pagamento_ts_df | double | Número (identificador) |
| 77 | num_item_pagamento_ts_ad | double | Número (identificador) |
| 78 | num_grd | varchar | Remessa (GRD); varchar → cast para INT em joins |
| 79 | num_arquivamento_fim | varchar | Arquivamento fim |
| 80 | num_arquivamento | varchar | Arquivamento |
| 81 | num_integracao_contabil | varchar | Integração contábil |
| 82 | num_guia_recurso | varchar | Guia de recurso |
| 83 | mes_ano_ref_srcrev | timestamp(3) | Mês/ano de referência da reversão |
| 84 | qtd_contas_aprovadas | double | Contas aprovadas |
| 85 | qtd_custo_operacional | double | Custo operacional |
| 86 | qtd_contas_protocolo | double | Contas no protocolo |
| 87 | qtd_itens_lidos | double | Itens lidos |
| 88 | qtd_itens_aprovados | double | Itens aprovados |
| 89 | qtd_contas_lidas | double | Contas lidas |
| 90 | qtd_itens_glosados | double | Itens glosados |
| 91 | qtd_contas | double | Contas |
| 92 | qtd_contas_glosadas | double | Contas glosadas |
| 93 | val_co_taxa | decimal(14,2) | Taxa CO |
| 94 | val_co | decimal(14,2) | Valor CO |
| 95 | val_co_taxa_ant | decimal(14,2) | Taxa CO anterior |
| 96 | valor_ir | decimal(14,2) | Valor de IR |
| 97 | val_co_taxa_dif | decimal(14,2) | Taxa CO (diferença) |
| 98 | val_aprovado_dif | decimal(10,2) | Diferença do aprovado |
| 99 | val_informado_revisao | decimal(13,2) | Informado na revisão |
| 100 | valor_contas_protocolo | decimal(14,2) | Contas do protocolo |
| 101 | val_calculado | decimal(14,2) | Calculado |
| 102 | val_participacao | decimal(14,2) | Participação |
| 103 | valor_contas_lidas | decimal(14,2) | Contas lidas |
| 104 | val_participacao_ant | decimal(14,2) | Participação anterior |
| 105 | val_co_ant | decimal(14,2) | CO anterior |
| 106 | val_lib_pgto | decimal(10,2) | Liberado para pagamento |
| 107 | valor_bruto_fatura | decimal(14,2) | Bruto da fatura |
| 108 | val_total_glosa_linear | decimal(14,2) | Glosa linear |
| 109 | val_franquia | decimal(10,2) | Franquia |
| 110 | val_filme | decimal(10,2) | Filme |
| 111 | valor_contas | decimal(14,2) | Valor das contas |
| 112 | val_participacao_dif | decimal(14,2) | Participação (diferença) |
| 113 | valor_glosado_man | decimal(14,2) | Glosado manual |
| 114 | valor_glosado | decimal(14,2) | Glosado |
| 115 | valor_taxa | decimal(14,2) | Taxa |
| 116 | val_aprovado | decimal(14,2) | Aprovado |
| 117 | val_aprovado_ant | decimal(10,2) | Aprovado anterior |
| 118 | tipo_inclusao | varchar | Tipo de inclusão |
| 119 | tipo_situacao | varchar | Tipo de situação |
| 120 | usuario_liberacao | varchar | Usuário da liberação |
| 121 | obs_devolucao | varchar | Observação da devolução |
| 122 | txt_recusa_recurso_glosa_nr | varchar | Recusa de recurso de glosa (NR) |
| 123 | txt_obs_extrato | varchar | Observação do extrato |
| 124 | ind_intercambio | varchar | Intercâmbio |
| 125 | ind_nr_desmembrada | varchar | NR desmembrada |
| 126 | dt_geracao_ptu550 | timestamp(3) | Geração do PTU-550 |
| 127 | cd_protocolo | varchar | Protocolo |
| 128 | cod_ts_nr_origem | decimal(38,18) | NR de origem |
| 129 | mes_ano_ref_origem | timestamp(3) | Mês/ano de referência de origem |
| 130 | num_grd_origem | double | Remessa de origem (double) |
| 131 | cod_prestador_ts_origem | double | Prestador TS de origem |
| 132 | data_atu | timestamp(3) | Data de atualização |
| 133 | ind_custo_operacional | varchar | Custo operacional |
| 134 | ind_pag_antecipa | varchar | Pagamento antecipado |
| 135 | cod_autorizacao | double | Autorização (código) |
| 136 | ind_origem_txt | varchar | Origem por texto |
| 137 | ind_capitation_prestador | varchar | Capitação (prestador) |
| 138 | ind_orcamento_global | varchar | Orçamento global |
| 139 | val_outras_modalidades | decimal(14,2) | Outras modalidades |
| 140 | num_item_pagamento_ts_cap | double | Item de pagamento (capitação) |
| 141 | database_pred | varchar | Origem no banco legado (database_pred) |

## Observações

- Situação: `ind_situacao` → `ts_situacao_remessa` (dicionário com 52 situações).
- Devolução: `ind_uso = 'A'` e `dt_devolucao IS NOT NULL` ⇒ remessa devolvida; observação em `obs_devolucao`; motivo em `cod_motivo_devolucao`.
- Revisão: `ind_uso = 'R'` registra a revisão; `num_grd_srcrev`/`cod_ts_nr_srcrev` apontam a remessa original.
- `num_grd` é `varchar` (cast para INT ao juntar com `ts_ctm_nr_contas`); `num_grd_srcrev` é `double`.
- Liga à conta: `ts_ctm_nr_contas.Num_Grd = ts_ctm_nr.Num_grd`.
- Volume: 2.042.831 linhas (ago/2026).

## Consultas de referência

```sql
SELECT CAST(num_grd AS INT) AS Remessa, ind_situacao, ind_uso,
       dt_devolucao, obs_devolucao, val_aprovado, valor_glosado
FROM bronze.ts_ctm_nr
WHERE ind_uso = 'A'
LIMIT 10;```
