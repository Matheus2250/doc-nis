-- =============================================================================
-- RECONCILIAÇÃO DE REMESSAS COM RECURSO CONSOLIDADO ("CALABRESO")
-- Espelho TMS × SISGEAP por GSP/remessa, com recurso consolidado (SISGEAP com
-- prioridade sobre TMS), quantidade e validação de recursos — rastreia contas
-- com recurso a partir da remessa do recurso (RemessaRecurso).
-- Documentação: ..\calabreso.md
-- Arquivo original documentado: queries\Query's\Calabreso.txt
-- Uso: verificar se a conta tem recurso, se cobre a glosa e de onde veio.
--
-- PARÂMETROS:
--   * RC.RemessaRecurso = '58472322' (hardcoded — remessa do recurso da demanda)
--   * Filtros opcionais comentados: prestador/nrolote nos CTEs TS e SISGEAP
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
-- =============================================================================

WITH TS AS (
    SELECT DISTINCT
        CAST((CTM.cod_ts_conta + 6000000000) AS BIGINT) AS Nrogsp,
        CAST(c.cod_prestador AS INT) AS Nrocontratado,
        NULL AS NroProtocolo,
        CAST(CTM.num_grd AS INT) AS NroRemessa,
        CAST(CTM.mes_ano_ref AS VARCHAR) AS Dtaentrada,
        NULL AS DtaQuitada,
        b.nome_situacao AS Situacao,
        CAST(CTM.Val_total_informado AS decimal(12,2)) AS VlrInformado,
        CAST(CTM.Val_total_aprovado AS decimal(12,2)) AS VlrCalculado,
        CAST(CTM.Val_total_glosa AS decimal(12,2)) AS VlrGlosa,
        CTM.ind_situacao
    FROM "bronze"."ts_ctm_nr_contas" CTM
    LEFT JOIN "bronze"."ts_ctm_nr" NR ON CTM.Num_Grd = Nr.Num_grd
    LEFT JOIN "bronze"."ts_situacao_remessa" b ON NR.ind_situacao = b.ind_situacao
    LEFT JOIN "bronze"."ts_prestador_servico" c ON CTM.cod_prestador_ts = c.cod_prestador_ts
    LEFT JOIN (
        SELECT DISTINCT
            CAST(cod_ts_conta_srcrev AS BIGINT) + 6000000000 AS cod_ts_vinculado,
            CAST(cod_ts_conta AS BIGINT) + 6000000000 AS cod_ts_conta_Rec
        FROM bronze.ts_ctm_nr_contas
        WHERE cod_ts_conta_srcrev IS NOT NULL
    ) src ON cod_ts_vinculado = CAST(CTM.cod_ts_conta AS BIGINT) + 6000000000
    WHERE cod_ts_conta_srcrev IS NULL
    -- AND c.cod_prestador IN ('19075634')
    -- AND CAST(CTM.num_grd AS INT) IN (36008535)
),

SISGEAP AS (
    SELECT
        F.NroGsp,
        F.Nrocontratado,
        F.NroProtocolo,
        F.nrolote AS NroRemessa,
        F.nrolotecontratado AS NroloteContratado,
        F.nrogspcontratado AS NroGspContratado,
        CAST(F.dtaentrada AS VARCHAR) AS Dtaentrada,
        CAST(F.DtaQuitada AS VARCHAR) AS DtaQuitada,
        CASE
            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR F.Tabela = 'Controle de Guias' THEN 'Aguardando Liberação'
            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR (F.Tabela = 'FATURAMENTO' AND F.Dtaquitada IS NULL)
                 OR (F.Tabela = 'FATURAMENTO_OK' AND F.Dtaquitada IS NULL) THEN 'Processando Liberação'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                 OR F.Tabela = 'GUIA_QUITADA'
                 OR F.Dtaquitada IS NOT NULL THEN 'Remessa quitada (Pago)'
            WHEN TI026.NroGuiaFinalizada IS NULL THEN 'Sem Finalização'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL) THEN 'Remessa Automática'
            ELSE 'Situação não Prevista'
        END AS "Situacao",
        CAST(F.vlrtotalinformadoprestador AS decimal(12,2)) AS VlrInformado,
        CAST(F.vlrcalculado AS decimal(12,2)) AS VlrCalculado,
        CAST(F.vlrglosa AS decimal(12,2)) AS VlrGlosa
    FROM prata.faturamento_consolidado F
    LEFT JOIN "Bronze"."geap_ti028_guia_finalizada_tercerizada" TI028
        ON TI028.NroGuiaFinalizada = F.NroGuiaFinalizada
    LEFT JOIN "Bronze"."geap_ti029_batimento_remessa_tms" TI029
        ON TI029.num_grd = TI028.NroProtocoloExterno
       AND TI029.nrogsp = F.NroGsp
    LEFT JOIN "Bronze"."geap_ti026_recepcao_tercerizada" TI026
        ON TI026.NroGuiaFinalizada = F.NroGuiaFinalizada
    WHERE F.nrotpogsp <> 18
    -- AND F.Nrocontratado IN (19075634)
    -- AND nrolote IN (36008535)
),

SOMA_S AS (
    SELECT
        coalesce(S.Nrogsp) AS Nrogsp,
        NroRemessa AS NroLote_S,
        Situacao,
        SUM(S.VlrInformado) AS VlrInformado,
        SUM(S.VlrCalculado) AS VlrCalculado,
        SUM(S.VlrGlosa) AS Glosa,
        -- lote/GSP do contratado no SISGEAP, carregados do faturamento_consolidado
        MAX(CAST(S.NroloteContratado AS VARCHAR)) AS nrolotecontratado,
        MAX(CAST(S.NroGspContratado AS VARCHAR)) AS nrogspcontratado
    FROM SISGEAP S
    GROUP BY coalesce(S.Nrogsp), NroRemessa, Situacao
),

SOMA_TS AS (
    SELECT
        coalesce(S.Nrogsp) AS Nrogsp,
        NroRemessa AS NroLote_TS,
        Situacao AS Situacao_ts,
        SUM(S.VlrInformado) AS VlrInformado,
        SUM(S.VlrCalculado) AS VlrCalculado,
        SUM(S.VlrGlosa) AS Glosa
    FROM TS S
    GROUP BY coalesce(S.Nrogsp), NroRemessa, Situacao
),

FINAL AS (
    SELECT
        T.Nrogsp AS Nrogsp_Ts,
        NroLote_TS,
        T.VlrInformado AS VlrInformado_Ts,
        T.VlrCalculado AS VlrCalculado_Ts,
        T.Glosa AS Glosa_TS,
        S.Nrogsp AS NroGsp_S,
        NroLote_S,
        S.VlrInformado AS VlrInformado_S,
        S.VlrCalculado AS VlrCalculado_S,
        S.Glosa AS Glosa_S,
        S.Situacao,
        Situacao_ts,
        S.nrolotecontratado,
        S.nrogspcontratado
    FROM SOMA_TS T
    FULL JOIN SOMA_S S ON s.Nrogsp = t.Nrogsp
),

Recurso_Geap_1 AS (
    SELECT
        F.NroGspVinculada AS chave_join,
        F.nrogsp AS NroGspRecSIGEAP,
        F.NroLote AS RemessaRecSIGEAP,
        F.Dtaquitada,
        F.NroProtocolo,
        CASE
            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR F.Tabela = 'Controle de Guias' THEN 'Aguardando Liberacao'
            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR (F.Tabela IN ('FATURAMENTO', 'FATURAMENTO_OK') AND F.Dtaquitada IS NULL) THEN 'Processando Liberacao'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                 OR F.Tabela = 'GUIA_QUITADA'
                 OR F.Dtaquitada IS NOT NULL THEN 'Remessa quitada (Pago)'
            WHEN TI026.NroGuiaFinalizada IS NULL THEN 'Sem Finalizacao'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL) THEN 'Remessa Automatica'
            ELSE 'Situacao nao Prevista'
        END AS Situacao_Rec,
        CAST(F.Dtaentrada AS VARCHAR) AS Dtaentrada,
        SUM(CAST(F.vlrtotalinformadoprestador AS DECIMAL(18,2))) AS VlrInformado,
        SUM(CAST(F.VlrCalculado AS DECIMAL(18,2))) AS VlrCalculado,
        SUM(CAST(F.VlrGlosa AS DECIMAL(18,2))) AS VlrGlosa
    FROM prata.faturamento_consolidado F
    LEFT JOIN "Bronze"."geap_ti026_recepcao_tercerizada" TI026
        ON TI026.NroGuiaFinalizada = F.NroGuiaFinalizada
    WHERE F.nrotpogsp = 18
    GROUP BY
        F.NroGspVinculada, F.nrogsp, F.NroLote, F.NroProtocolo, F.Dtaquitada, F.Dtaentrada,
        CASE
            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR F.Tabela = 'Controle de Guias' THEN 'Aguardando Liberacao'
            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR (F.Tabela IN ('FATURAMENTO', 'FATURAMENTO_OK') AND F.Dtaquitada IS NULL) THEN 'Processando Liberacao'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                 OR F.Tabela = 'GUIA_QUITADA'
                 OR F.Dtaquitada IS NOT NULL THEN 'Remessa quitada (Pago)'
            WHEN TI026.NroGuiaFinalizada IS NULL THEN 'Sem Finalizacao'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL) THEN 'Remessa Automatica'
            ELSE 'Situacao nao Prevista'
        END,
        CAST(F.Dtaentrada AS VARCHAR)
),

Recurso_Geap AS (
    SELECT
        F.chave_join,
        array_join(array_agg(DISTINCT CAST(F.NroGspRecSIGEAP AS VARCHAR)), ' | ') AS NroGspRecSIGEAP,
        array_join(array_agg(DISTINCT CAST(F.RemessaRecSIGEAP AS VARCHAR)), ' | ') AS RemessaRecSIGEAP,
        array_join(array_agg(DISTINCT CAST(F.NroProtocolo AS VARCHAR)), ' | ') AS NroProtocoloRec,
        array_join(array_agg(DISTINCT CAST(F.Dtaquitada AS VARCHAR)), ' | ') AS Dtaquitada,
        array_join(array_agg(DISTINCT CAST(F.Dtaentrada AS VARCHAR)), ' | ') AS Dtaentrada,
        array_join(array_agg(DISTINCT F.Situacao_Rec), ' | ') AS Situacao_Rec,
        SUM(F.VlrInformado) AS VlrInformado,
        SUM(F.VlrCalculado) AS VlrCalculado,
        SUM(F.VlrGlosa) AS VlrGlosa,
        COUNT(F.NroGspRecSIGEAP) AS Recursos
    FROM Recurso_Geap_1 F
    GROUP BY F.chave_join
),

Recurso_TMS AS (
    SELECT
        CAST(CTM.cod_ts_conta_srcrev AS BIGINT) + 6000000000 AS cod_ts_vinculado,
        array_join(array_agg(DISTINCT CAST(CAST(CTM.cod_ts_conta AS BIGINT) + 6000000000 AS VARCHAR)
            ORDER BY CAST(CAST(CTM.cod_ts_conta AS BIGINT) + 6000000000 AS VARCHAR)), ' | ') AS NroGspRecTMS,
        array_join(array_agg(DISTINCT CAST(CTM.num_grd AS VARCHAR)
            ORDER BY CAST(CTM.num_grd AS VARCHAR)), ' | ') AS RemessaRecTMS,
        array_join(array_agg(DISTINCT TRANSLATE(b.nome_situacao,
            'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
            'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC')), ' | ') AS Situacao_Rec_TMS,
        array_join(array_agg(DISTINCT CAST(CTM.mes_ano_ref AS VARCHAR)
            ORDER BY CAST(CTM.mes_ano_ref AS VARCHAR)), ' | ') AS Dtaentrada,
        SUM(CAST(CTM.val_informado_revisao AS DECIMAL(18,2))) AS VlrInformado,
        SUM(CAST(CTM.val_total_aprovado_dif AS DECIMAL(18,2))) AS VlrCalculado,
        SUM(CAST(CTM.val_informado_revisao AS DECIMAL(18,2)))
            - SUM(CAST(CTM.val_total_aprovado_dif AS DECIMAL(18,2))) AS VlrGlosa,
        COUNT(*) AS Recursos
    FROM "bronze"."ts_ctm_nr_contas" CTM
    LEFT JOIN "bronze"."ts_ctm_nr" A ON CTM.num_grd = A.num_grd
    LEFT JOIN "bronze"."ts_situacao_remessa" b ON A.ind_situacao = b.ind_situacao
    WHERE CTM.cod_ts_conta_srcrev IS NOT NULL
    GROUP BY CAST(CTM.cod_ts_conta_srcrev AS BIGINT) + 6000000000
),

-- Recurso consolidado: SISGEAP tem prioridade sobre TMS; valores coalescem.
-- NroGspRecurso/RemessaRecurso/etc. são deduplicados (split → trim → distinct → sort → concat).
Recurso_Consolidado AS (
    SELECT
        coalesce(R.chave_join, T.cod_ts_vinculado) AS chave_join,
        CASE
            WHEN R.chave_join IS NOT NULL THEN R.NroGspRecSIGEAP
            ELSE T.NroGspRecTMS
        END AS NroGspRecurso,
        CASE
            WHEN R.chave_join IS NOT NULL THEN R.RemessaRecSIGEAP
            ELSE T.RemessaRecTMS
        END AS RemessaRecurso,
        CASE
            WHEN R.chave_join IS NOT NULL THEN R.Dtaentrada
            ELSE T.Dtaentrada
        END AS DtaEntradaRecurso,
        R.Situacao_Rec AS Situacao_Rec_SISGEAP,
        T.Situacao_Rec_TMS,
        R.Dtaquitada AS DtaQuitada_Rec,
        R.NroProtocoloRec,
        COALESCE(R.VlrInformado, T.VlrInformado) AS VlrInformado,
        COALESCE(R.VlrCalculado, T.VlrCalculado) AS VlrCalculado,
        COALESCE(R.VlrGlosa, T.VlrGlosa) AS VlrGlosa,
        CASE WHEN R.chave_join IS NOT NULL THEN 'SISGEAP' ELSE 'TOPSAUDE' END AS Fonte_Principal,
        COALESCE(R.Recursos, T.Recursos, 0) AS QtdRecursos
    FROM Recurso_Geap R
    FULL JOIN Recurso_TMS T ON R.chave_join = T.cod_ts_vinculado
    WHERE COALESCE(R.VlrCalculado, T.VlrCalculado) >= 0
),

Devolvidas AS (
    SELECT
        A.dt_devolucao,
        A.obs_devolucao,
        CAST(A.num_grd AS INT) AS num_grd,
        row_number() OVER (PARTITION BY A.Num_grd ORDER BY a.data_solicitacao_rev DESC) AS Ordem
    FROM bronze.ts_ctm_nr A
    LEFT JOIN bronze.ts_situacao_remessa b ON a.ind_situacao = b.ind_situacao
    LEFT JOIN bronze.ts_prestador_servico c ON a.cod_prestador_ts = c.cod_prestador_ts
    LEFT JOIN (
        SELECT * FROM bronze.ts_ctm_nr WHERE ind_uso = 'R'
    ) R ON CAST(A.num_grd AS INT) = CAST(R.num_grd_srcrev AS INT)
       AND a.cod_prestador = R.cod_prestador
    LEFT JOIN bronze.ts_situacao_remessa b1 ON R.ind_situacao = b1.ind_situacao
    WHERE A.ind_uso = 'A'
      AND A.dt_devolucao IS NOT NULL
)

SELECT
    coalesce(F1.Nrocontratado, C.Nrocontratado) AS Nrocontratado,
    D024.nmecontratado,
    F1.nroprotocolo,
    coalesce(NroLote_S, C.Nrolote) AS Nrolote,
    F.nrolotecontratado,
    F.nrogspcontratado,
    coalesce(F.NroGsp_S, F.NroGsp_TS) AS NroGsp,
    substr(coalesce(F1.dtaentrada, C.Dtaentrada), 1, 10) AS Dtaentrada,
    substr(CAST(F1.DtaQuitada AS VARCHAR), 1, 10) AS DtaQuitada,
    coalesce(VlrInformado_S, VlrInformado_TS) AS VlrInformado,
    coalesce(VlrCalculado_S, VlrCalculado_TS) AS VlrCalculado,
    coalesce(Glosa_S, Glosa_TS) AS Glosa,
    Situacao AS Situacao_Sisgeap,
    CASE
        WHEN D.dt_devolucao IS NOT NULL THEN 'Devolvida'
        ELSE TRANSLATE(F.Situacao_ts,
            'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
            'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC')
    END AS SituacaoTMS,
    CASE WHEN RC.QtdRecursos > 0 THEN 'S' ELSE 'N' END AS Tem_Recurso,
    RC.QtdRecursos AS Qtd_Recursos,
    CASE
        WHEN RC.VlrInformado > COALESCE(Glosa_S, Glosa_TS) THEN 'S'
        ELSE 'N'
    END AS Validacao,
    RC.NroGspRecurso,
    RC.RemessaRecurso,
    RC.NroProtocoloRec,
    RC.Situacao_Rec_SISGEAP,
    RC.Situacao_Rec_TMS,
    substr(COALESCE(RC.DtaEntradaRecurso), 1, 10) AS dtaentrada_ReC,
    substr(RC.DtaQuitada_Rec, 1, 10) AS DtaQuitada_Rec,
    RC.VlrInformado AS VlrInformado_Rec,
    RC.VlrCalculado AS VlrCalculado_Rec,
    RC.VlrGlosa AS VlrGlosa_Rec,
    RC.Fonte_Principal,
    substr(CAST(dt_devolucao AS VARCHAR), 1, 10) AS dt_devolucao,
    obs_devolucao
FROM FINAL F
LEFT JOIN Recurso_Consolidado RC ON RC.chave_join = coalesce(F.NroGsp_S, F.NroGsp_TS)
LEFT JOIN Devolvidas D ON NroLote_TS = D.num_grd
LEFT JOIN (
    SELECT DISTINCT NroGsp, Nrocontratado, nroprotocolo, CAST(dtaentrada AS VARCHAR) AS dtaentrada, Dtaquitada
    FROM PRATA.faturamento_consolidado
) F1 ON F1.nrogsp = F.nrogsp_S
LEFT JOIN (
    SELECT DISTINCT
        CAST((CTM.cod_ts_conta + 6000000000) AS BIGINT) AS Nrogsp,
        CAST(c.cod_prestador AS INT) AS Nrocontratado,
        CAST(CTM.num_grd AS INT) AS Nrolote,
        CAST(CTM.mes_ano_ref AS VARCHAR) AS Dtaentrada
    FROM "bronze"."ts_ctm_nr_contas" CTM
    LEFT JOIN "bronze"."ts_prestador_servico" c ON CTM.cod_prestador_ts = c.cod_prestador_ts
) C ON C.nrogsp = F.nrogsp_TS
LEFT JOIN bronze.geap_d024_contratado D024
    ON coalesce(F1.Nrocontratado, C.Nrocontratado) = D024.nrocontratado
WHERE RC.RemessaRecurso = '58472322'
-- AND CAST(coalesce(NroLote_S, C.Nrolote) AS VARCHAR) = '44565956'
-- UNION ALL -- bloco "Erro de Log" comentado no original (código morto)
-- SELECT ... FROM geap_ti003_erro_recepcao ... geap_ti001_recepcao ...
