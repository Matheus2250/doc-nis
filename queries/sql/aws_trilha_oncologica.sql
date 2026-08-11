-- =============================================================================
-- TRILHA ONCOLÓGICA
-- Classifica solicitações de autorização de itens médicos em trilhas
-- diagnósticas oncológicas (Colorretal, Mama, Próstata, Pulmão, Colo do Útero)
-- a partir da lista de procedimentos solicitados.
-- Documentação: ..\aws_trilha_oncologica.md
-- Arquivo original: queries\Query's\AWS - Trilha oncologica.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * DATE(Item.dt_solicitacao) >= DATE '2024-01-01' — hardcoded
--   * item_medico IN (...) — hardcoded (~155 códigos = união das listas do CASE)
--   * D030.sglsexo = 'M' — restrição de sexo na trilha Próstata
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

SELECT DISTINCT
    Item.num_pedido,
    CAST(Item.num_seq_pedido AS INTEGER) AS num_seq_pedido,  -- ? cast não documentado nesta versão
    Item.data_inclusao,
    Item.dt_solicitacao,
    Item.dt_autorizacao,
    Aut.num_associado,
    CONCAT(CAST(D021.nroinscricao AS VARCHAR), '-', CAST(D021.SeqCliente AS VARCHAR)) AS IDCliente,
    V1.cod_prestador,                -- ? origem do cod_prestador — aproximado
    Aut.ind_carater,
    V1.nom_grupo_tratamento,
    V1.nom_situacao_pedido,
    V1.nom_situacao_seq,
    Item.item_medico,
    Item.nome_item,
    CASE
        WHEN Item.item_medico IN ('31003010', '31003346', '98430475') THEN 'Colorretal'  -- ? lista de 55 códigos incompleta
        WHEN Item.item_medico IN ('30602017', '40808190') THEN 'Mama'                    -- ? lista de 26 códigos incompleta
        WHEN Item.item_medico IN ('30914078', '30914140', '31201016', '31201032',
                                  '31201040', '31201113', '31201148')
             AND D030.sglsexo = 'M' THEN 'Próstata'
        WHEN Item.item_medico IN ('30601134', '30801044', '98300059') THEN 'Pulmão'      -- ? lista de 43 códigos incompleta
        WHEN Item.item_medico IN ('31303021', '31303102', '31303110', '31303129',
                                  '31303218', '31303226', '31303234', '31303153',
                                  '31303161') THEN 'Colo do Útero'
        ELSE ''
    END AS Trilha_Diagnostica,
    V1.nome_tratamento,
    V1.carater_atendimento
FROM "bronze"."ts_autorizacao_item" Item
LEFT JOIN "bronze"."ts_autorizacao" Aut
    ON Item.Num_pedido = Aut.Num_pedido
LEFT JOIN "bronze"."geap_d021_carteira_cliente" D021
    ON CAST(Aut.Num_associado AS VARCHAR) = CAST(D021.NroCarteira AS VARCHAR)
LEFT JOIN "bronze"."geap_d030_cliente" D030
    ON D021.nroinscricao = D030.nroinscricao
   AND D021.SeqCliente = D030.SeqCliente
LEFT JOIN prata.ts_v1_autorizacao V1
    ON V1.num_pedido = Aut.num_pedido
-- LEFT JOIN "bronze"."geap_ps01_servico" PS01 ...  -- join comentado (desativado) no original
WHERE DATE(Item.dt_solicitacao) >= DATE '2024-01-01'  -- hardcoded — janela de solicitação
  AND Item.item_medico in ('31003010', '31003346', '98430475',
                           '30602017', '40808190',
                           '30914078', '30914140', '31201016', '31201032',
                           '31201040', '31201113', '31201148',
                           '30601134', '30801044', '98300059',
                           '31303021', '31303102', '31303110', '31303129',
                           '31303218', '31303226', '31303234', '31303153',
                           '31303161')
-- ? WHERE acima incompleto: o original tem ~155 códigos (união das listas das
--   5 trilhas). Manter CASE e WHERE sincronizados ao completar.
-- Código morto/comentado no original (evolução futura):
--   tm.dt_hora_cancelamento, tm.dt_hora_negativa, s.data_autorizacao_seq,
--   s.ind_quimio, s.ind_radio, s.ind_opme, i.cod_grupo_estatistico,
--   i.tipo_item, TRANSLATE(i.nome_item, ...)
