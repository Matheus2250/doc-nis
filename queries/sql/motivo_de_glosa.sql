-- =============================================================================
-- MOTIVOS DE GLOSA — CONTAS E ITENS (TMS TopSaúde)
-- Lista os motivos de glosa (com descrição) de contas e itens de remessas
-- específicas do TMS, para um prestador — respostas de demandas de glosa.
-- Arquivo original documentado: queries\Query's\Motivo de Glosa.txt
-- Documentação: ..\motivo_de_glosa.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS (hardcoded — substituir por demanda nos DOIS blocos):
--   * TSNR.num_grd IN (...) — lista das remessas da demanda (~215 valores)
--   * TSNR.cod_prestador = '13012185'
-- =============================================================================

-- BLOCO 'Conta' — glosa registrada na conta (ts_ctm_nr_contas / _glib)
SELECT
    TSNR.cod_prestador,
    TSNR.num_grd,
    CAST(TSNR.cod_ts_conta AS INT) AS cod_ts_conta,
    TI027.numeroguiaoperadora,
    COALESCE(CAST(CGLIB.cod_motivo_glosa AS INT),
             CAST(TSNR.cod_motivo_glosa AS INT)) AS cod_motivo_glosa,
    TRANSLATE(MG.desc_motivo_glosa,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS desc_motivo_glosa,
    'Conta' AS origem
FROM "bronze"."ts_ctm_nr_contas" TSNR
LEFT JOIN "bronze"."ts_ctm_nr_contas_glib" CGLIB
    ON CGLIB.cod_ts_nr = TSNR.cod_ts_nr
LEFT JOIN "bronze"."ts_motivo_glosa" MG
    ON MG.cod_motivo_glosa = CGLIB.cod_motivo_glosa   -- ? descrição só vem do glib
LEFT JOIN "bronze"."geap_ti027_recepcao_guia_tercerizada" TI027
    ON TI027.nrogspexterno = TSNR.cod_ts_conta
WHERE TSNR.num_grd IN (123456789, 123456790)  -- ? substituir pela lista da demanda
  AND TSNR.cod_prestador = '13012185'
  AND COALESCE(CAST(CGLIB.cod_motivo_glosa AS INT),
               CAST(TSNR.cod_motivo_glosa AS INT)) IS NOT NULL

UNION ALL

-- BLOCO 'Item' — glosa registrada nos itens da conta (ts_ctm_nr_itens / _glib)
SELECT
    TSNR.cod_prestador,
    TSNR.num_grd,
    CAST(TSNR.cod_ts_conta AS INT) AS cod_ts_conta,
    TI027.numeroguiaoperadora,
    COALESCE(CAST(IGLIB.cod_motivo_glosa AS INT),
             CAST(TSNI.cod_motivo_glosa AS INT)) AS cod_motivo_glosa,
    TRANSLATE(MG.desc_motivo_glosa,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS desc_motivo_glosa,
    'Item' AS origem
FROM "bronze"."ts_ctm_nr_contas" TSNR
INNER JOIN "bronze"."ts_ctm_nr_itens" TSNI
    ON TSNI.num_grd = TSNR.num_grd   -- ? sem cast explícito (varchar x numérico)
LEFT JOIN "bronze"."ts_ctm_nr_itens_glib" IGLIB
    ON IGLIB.cod_ts_item = TSNI.cod_ts_item
LEFT JOIN "bronze"."ts_motivo_glosa" MG
    ON MG.cod_motivo_glosa = IGLIB.cod_motivo_glosa   -- ? descrição só vem do glib
LEFT JOIN "bronze"."geap_ti027_recepcao_guia_tercerizada" TI027
    ON TI027.nrogspexterno = TSNR.cod_ts_conta
WHERE TSNR.num_grd IN (123456789, 123456790)  -- ? substituir pela lista da demanda
  AND TSNR.cod_prestador = '13012185'
  AND COALESCE(CAST(IGLIB.cod_motivo_glosa AS INT),
               CAST(TSNI.cod_motivo_glosa AS INT)) IS NOT NULL
