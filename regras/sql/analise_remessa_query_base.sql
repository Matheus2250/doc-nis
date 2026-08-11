-- =============================================================================
-- ANÁLISE DE REMESSA — Query base (Base Geral do prestador)
-- Reconciliação TMS × SISGEAP para um contratado, incluindo recurso consolidado
-- (SISGEAP + TMS) e devoluções — fonte da aba "BASE DADOS COMPLETA PRESTADOR"
-- da planilha modelo de Análise de Remessa.
-- Documentação: ..\analise_remessa.md
--
-- Enviada pelo solicitante em 2026-08-07 como a "query base" oficial da
-- demanda recorrente Análise de Remessa. Validada via EXPLAIN no Athena
-- (workgroup prd.predicta) e executada com sucesso para o contratado 4040775
-- (Santa Casa de Misericórdia da Bahia) no mesmo dia.
--
-- Evolução da query já documentada em queries\remessa_reconciliacao_tms_sisgeap.md:
-- adiciona Recurso_Consolidado (funde recurso visto pelo SISGEAP e pelo TMS
-- numa única chave), Validacao (heurística de glosa) e Qtd_Recursos.
--
-- PARÂMETRO (trocar a cada execução — 2 ocorrências):
--   * CTE TS:      c.cod_prestador IN ('4040775')   -- string, sem zeros à esquerda
--   * CTE SISGEAP: F.Nrocontratado IN (4040775)      -- inteiro
--
-- CUSTO: sem filtro de data, escaneia ~10-11 GB (faturamento_consolidado +
-- ts_ctm_nr_contas inteiros) mesmo filtrando por 1 contratado — os filtros de
-- Nrocontratado/cod_prestador só reduzem linhas após o scan das tabelas de
-- apoio (TI026/TI028/TI029, Devolvidas, Recurso_TMS não são filtradas por
-- contratado). Rodar fora de horário de pico se possível.
-- =============================================================================

WITH TS AS

(SELECT  DISTINCT

         CAST((CTM.cod_ts_conta + 6000000000) AS BIGINT) AS Nrogsp,
         CAST(c.cod_prestador AS INT) AS Nrocontratado,
         NULL NroProtocolo,
         CAST(CTM.num_grd AS INT) AS NroRemessa,
         CAST(CTM.mes_ano_ref AS VARCHAR(255)) AS Dtaentrada,
         NULL DtaQuitada,
         b.nome_situacao Situacao,

        CAST(CTM.Val_total_informado AS DECIMAL(12,2)) AS VlrInformado,
        CAST(CTM.Val_total_aprovado AS DECIMAL(12,2)) AS VlrCalculado,
        CAST(CTM.Val_total_glosa AS DECIMAL(12,2)) AS VlrGlosa

    FROM bronze.ts_ctm_nr_contas CTM
        LEFT JOIN bronze.ts_ctm_nr NR ON CTM.Num_Grd = Nr.Num_grd
        LEFT JOIN bronze.ts_situacao_remessa b             ON NR.ind_situacao = b.ind_situacao
        LEFT JOIN bronze.ts_prestador_servico c            ON CTM.cod_prestador_ts = c.cod_prestador_ts
        LEFT JOIN ( SELECT DISTINCT
                CAST(cod_ts_conta_srcrev AS BIGINT) + 6000000000 AS cod_ts_vinculado,
                CAST(cod_ts_conta AS BIGINT) + 6000000000 AS cod_ts_conta_Rec
            FROM bronze.ts_ctm_nr_contas
            WHERE cod_ts_conta_srcrev IS NOT NULL
        ) src ON cod_ts_vinculado = CAST(CTM.cod_ts_conta AS BIGINT) + 6000000000

        WHERE cod_ts_conta_srcrev IS NULL AND c.cod_prestador IN ('4040775')
        ),
        SISGEAP AS (
SELECT
        F.Nrogsp,
        F.Nrocontratado AS Nrocontratado,
        F.NroProtocolo,
        F.nrolote AS NroRemessa,
        F.nrolotecontratado,
        F.nrogspcontratado,
        CAST(F.dtaentrada AS VARCHAR(255)) AS Dtaentrada,
        CAST(F.DtaQuitada AS VARCHAR(255)) DtaQuitada,
        CASE
            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL) OR F.Tabela = 'Controle de Guias' THEN 'Aguardando Liberação'
            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR (F.Tabela = 'FATURAMENTO' AND F.Dtaquitada IS NULL)
                 OR (F.Tabela = 'FATURAMENTO_OK' AND F.Dtaquitada IS NULL)
            THEN 'Processando Liberação'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                 AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                 OR F.Tabela = 'GUIA_QUITADA'
                 OR F.Dtaquitada IS NOT NULL
            THEN 'Remessa quitada (Pago)'
            WHEN TI026.NroGuiaFinalizada IS NULL THEN 'Sem Finalização'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                 AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL)
            THEN 'Remessa Automática'
            ELSE 'Situação não Prevista'
        END AS Situacao,
       CAST(F.vlrtotalinformadoprestador AS DECIMAL(12,2)) AS VlrInformado,
       CAST(F.vlrcalculado AS DECIMAL(12,2)) AS VlrCalculado,
       CAST(F.vlrglosa AS DECIMAL(12,2)) AS VlrGlosa

    FROM prata.faturamento_consolidado F
        LEFT JOIN bronze.geap_ti028_guia_finalizada_tercerizada TI028       ON TI028.NroGuiaFinalizada = F.NroGuiaFinalizada
         LEFT JOIN bronze.geap_ti029_batimento_remessa_tms TI029             ON TI029.num_grd = TI028.NroProtocoloExterno AND TI029.nrogsp = F.NroGsp
         LEFT JOIN bronze.geap_ti026_recepcao_tercerizada TI026              ON TI026.NroGuiaFinalizada = F.NroGuiaFinalizada

        WHERE  F.nrotpogsp <> 18 AND F.Nrocontratado IN (4040775)
        ), SOMA_S AS (

        SELECT
       coalesce(S.Nrogsp) Nrogsp,
       NroRemessa NroLote_S,
       Situacao,
             nrolotecontratado,
        nrogspcontratado,
        SUM((S.VlrInformado)) VlrInformado,
       SUM((S.VlrCalculado)) VlrCalculado,
       SUM((S.VlrGlosa))  Glosa

    FROM  SISGEAP S

    GROUP BY coalesce(S.Nrogsp),NroRemessa,Situacao, nrolotecontratado,
        nrogspcontratado),
    SOMA_TS AS (

    SELECT
       coalesce(S.Nrogsp) Nrogsp,NroRemessa NroLote_TS, Situacao Situacao_ts,
        SUM((S.VlrInformado)) VlrInformado,
       SUM((S.VlrCalculado)) VlrCalculado,
       SUM((S.VlrGlosa))  Glosa

    FROM  TS S

    GROUP BY coalesce(S.Nrogsp),NroRemessa,Situacao),
    FINAL AS (

    SELECT

    T.Nrogsp Nrogsp_Ts,
    NroLote_TS,
    T.VlrInformado VlrInformado_Ts,
    T.VlrCalculado VlrCalculado_Ts,
    T.Glosa Glosa_TS,
    S.Nrogsp NroGsp_S,
    NroLote_S,
    S.nrolotecontratado,
    S.nrogspcontratado,
    S.VlrInformado VlrInformado_S,
    S.VlrCalculado VlrCalculado_S,
    S.Glosa Glosa_S,
    S.Situacao,
    Situacao_ts

    FROM SOMA_TS T
    FULL JOIN SOMA_S S ON s.Nrogsp = t.Nrogsp),

    Recurso_Geap_1 AS (
    SELECT
        F.NroGspVinculada                                         AS chave_join,
        F.nrogsp NroGspRecSIGEAP,
        F.NroLote  RemessaRecSIGEAP,
        F.Dtaquitada  Dtaquitada,
        F.NroProtocolo,

                                        CASE
                                            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL)
                                                 OR F.Tabela = 'Controle de Guias'
                                                THEN 'Aguardando Liberacao'
                                            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                                                 OR (F.Tabela IN ('FATURAMENTO', 'FATURAMENTO_OK') AND F.Dtaquitada IS NULL)
                                                THEN 'Processando Liberacao'
                                            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                                                 AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                                                 OR F.Tabela = 'GUIA_QUITADA' OR F.Dtaquitada IS NOT NULL
                                                THEN 'Remessa quitada (Pago)'
                                            WHEN TI026.NroGuiaFinalizada IS NULL
                                                THEN 'Sem Finalizacao'
                                            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                                                 AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL)
                                                THEN 'Remessa Automatica'
                                            ELSE 'Situacao nao Prevista'
                                        END Situacao_Rec,
        CAST(F.Dtaentrada AS VARCHAR(255))  Dtaentrada,
        SUM(CAST(F.vlrtotalinformadoprestador AS DECIMAL(18,2))) AS VlrInformado,
        SUM(CAST(F.VlrCalculado               AS DECIMAL(18,2))) AS VlrCalculado,
        SUM(CAST(F.VlrGlosa                   AS DECIMAL(18,2))) AS VlrGlosa


    FROM prata.faturamento_consolidado F

    LEFT JOIN bronze.geap_ti026_recepcao_tercerizada TI026        ON TI026.NroGuiaFinalizada = F.NroGuiaFinalizada

    WHERE F.nrotpogsp = 18
    GROUP BY F.NroGspVinculada,        F.nrogsp ,        F.NroLote  ,        F.Dtaquitada  ,        F.Dtaentrada  ,
                                        CASE
                                            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL)
                                                 OR F.Tabela = 'Controle de Guias'
                                                THEN 'Aguardando Liberacao'
                                            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                                                 OR (F.Tabela IN ('FATURAMENTO', 'FATURAMENTO_OK') AND F.Dtaquitada IS NULL)
                                                THEN 'Processando Liberacao'
                                            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                                                 AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                                                 OR F.Tabela = 'GUIA_QUITADA' OR F.Dtaquitada IS NOT NULL
                                                THEN 'Remessa quitada (Pago)'
                                            WHEN TI026.NroGuiaFinalizada IS NULL
                                                THEN 'Sem Finalizacao'
                                            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                                                 AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL)
                                                THEN 'Remessa Automatica'
                                            ELSE 'Situacao nao Prevista'
                                        END,F.NroProtocolo,
        CAST(F.Dtaentrada AS VARCHAR(255))

    ),

     Recurso_Geap AS (


    SELECT
        F.chave_join,

        concat_ws(' | ', array_agg(DISTINCT CAST(F.NroGspRecSIGEAP AS VARCHAR(255)))) AS NroGspRecSIGEAP,
        concat_ws(' | ', array_agg(DISTINCT CAST(F.RemessaRecSIGEAP AS VARCHAR(255)))) AS RemessaRecSIGEAP,
        concat_ws(' | ', array_agg(DISTINCT CAST(F.Dtaquitada AS VARCHAR(255)))) AS Dtaquitada,
        concat_ws(' | ', array_agg(DISTINCT CAST(F.Dtaentrada AS VARCHAR(255)))) AS Dtaentrada,
        concat_ws(' | ', array_agg(DISTINCT F.Situacao_Rec)) AS Situacao_Rec,
        concat_ws(' | ', array_agg(DISTINCT CAST(F.NroProtocolo as varchar))) AS NroProtocolo_Rec,
        COUNT(NroGspRecSIGEAP) Recursos,
        SUM(F.VlrInformado)  AS VlrInformado,
        SUM(F.VlrCalculado)  AS VlrCalculado,
        SUM(F.VlrGlosa)      AS VlrGlosa

    FROM Recurso_Geap_1 F
    GROUP BY F.chave_join


    ),


    Recurso_TMS AS (

    SELECT
        CAST(CTM.cod_ts_conta_srcrev AS BIGINT) + 6000000000 AS cod_ts_vinculado,
        concat_ws(' | ', array_sort(array_agg(DISTINCT CAST(CAST(CTM.cod_ts_conta AS BIGINT) + 6000000000 AS VARCHAR(255))))) AS NroGspRecTMS,
        concat_ws(' | ', array_sort(array_agg(DISTINCT CAST(CTM.num_grd AS VARCHAR(255))))) AS RemessaRecTMS,
        concat_ws(' | ', array_agg(DISTINCT TRANSLATE(b.nome_situacao,            'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',            'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC'))) AS Situacao_Rec_TMS,
        concat_ws(' | ', array_sort(array_agg(DISTINCT CAST(CTM.mes_ano_ref AS VARCHAR(255))))) AS Dtaentrada,
        SUM(CAST(CTM.val_informado_revisao AS DECIMAL(18,2))) AS VlrInformado,
        SUM(CAST(CTM.val_total_aprovado_dif AS DECIMAL(18,2))) AS VlrCalculado,
        SUM(CAST(CTM.val_informado_revisao AS DECIMAL(18,2))) - SUM(CAST(CTM.val_total_aprovado_dif AS DECIMAL(18,2))) AS VlrGlosa,
        COUNT(CAST(CTM.cod_ts_conta_srcrev AS BIGINT) + 6000000000) Recursos

    FROM bronze.ts_ctm_nr_contas CTM

        LEFT JOIN bronze.ts_ctm_nr A             ON CTM.num_grd = A.num_grd
        LEFT JOIN bronze.ts_situacao_remessa b             ON A.ind_situacao = b.ind_situacao

    WHERE CTM.cod_ts_conta_srcrev IS NOT NULL

    GROUP BY
        CAST(CTM.cod_ts_conta_srcrev AS BIGINT) + 6000000000


),

Recurso_Consolidado AS (

    SELECT
        COALESCE(R.chave_join, T.cod_ts_vinculado) AS Chave_Recurso,
        -- Lógica de prioridade: Se Sisgeap existir, usa ele. Se não, usa TMS.
        -- Para garantir que não haja duplicatas, aplicamos array_distinct após o trim.
        CASE
            WHEN R.NroGspRecSIGEAP IS NOT NULL AND R.NroGspRecSIGEAP <> '' THEN
                concat_ws(' | ', array_sort(array_distinct(transform(split(R.NroGspRecSIGEAP, ' | '), x -> trim(x)))))
            ELSE
                concat_ws(' | ', array_sort(array_distinct(transform(split(coalesce(T.NroGspRecTMS, ''), ' | '), x -> trim(x)))))
        END AS NroGspRecurso,

        CASE
            WHEN R.RemessaRecSIGEAP IS NOT NULL AND R.RemessaRecSIGEAP <> '' THEN
                concat_ws(' | ', array_sort(array_distinct(transform(split(R.RemessaRecSIGEAP, ' | '), x -> trim(x)))))
            ELSE
                concat_ws(' | ', array_sort(array_distinct(transform(split(coalesce(T.RemessaRecTMS, ''), ' | '), x -> trim(x)))))
        END AS RemessaRecurso,
        NroProtocolo_Rec,

        R.Situacao_Rec, T.Situacao_Rec_TMS,

        CASE
            WHEN R.DtaEntrada IS NOT NULL AND R.DtaEntrada <> '' THEN
                concat_ws(' | ', array_sort(array_distinct(transform(split(R.DtaEntrada, ' | '), x -> trim(x)))))
            ELSE
                concat_ws(' | ', array_sort(array_distinct(transform(split(coalesce(T.DtaEntrada, ''), ' | '), x -> trim(x)))))
        END AS DtaEntradaRecurso,

        R.DtaQuitada,
        COALESCE(R.Recursos, T.Recursos, 0) AS QtdRecursos,
        CASE WHEN R.chave_join IS NOT NULL THEN 'SISGEAP' ELSE 'TOPSAUDE' END AS Fonte_Principal,
        COALESCE(R.VlrInformado, T.VlrInformado) AS VlrInformado,
        COALESCE(R.VlrCalculado, T.VlrCalculado) AS VlrCalculado,
        COALESCE(R.VlrGlosa, T.VlrGlosa) AS VlrGlosa

    FROM Recurso_Geap R
    FULL JOIN Recurso_TMS T ON R.chave_join = T.cod_ts_vinculado

    WHERE COALESCE(R.VlrCalculado, T.VlrCalculado) >= 0 OR COALESCE(R.VlrCalculado, T.VlrCalculado) IS NULL

),

Devolvidas AS (

    SELECT
        A.dt_devolucao,
        A.obs_devolucao,
        CAST(A.num_grd AS INT) AS num_grd,
        row_number() OVER (PARTITION BY A.Num_grd ORDER BY a.data_solicitacao_rev DESC) Ordem
    FROM bronze.ts_ctm_nr A
    LEFT JOIN bronze.ts_situacao_remessa  b  ON a.ind_situacao     = b.ind_situacao
    LEFT JOIN bronze.ts_prestador_servico c  ON a.cod_prestador_ts = c.cod_prestador_ts
    LEFT JOIN (        SELECT * FROM bronze.ts_ctm_nr WHERE ind_uso = 'R' ) R ON CAST(A.num_grd AS INT) = CAST(R.num_grd_srcrev AS INT) AND a.cod_prestador = R.cod_prestador
    LEFT JOIN bronze.ts_situacao_remessa b1 ON R.ind_situacao = b1.ind_situacao

    WHERE A.ind_uso = 'A'AND A.dt_devolucao IS NOT NULL)

    SELECT
    coalesce(F1.Nrocontratado,C.Nrocontratado) Nrocontratado,
    D024.nmecontratado,
    CAST(F1.nroprotocolo AS VARCHAR(255)) nroprotocolo,
    CAST(coalesce(NroLote_S,C.Nrolote) AS VARCHAR(255)) Nrolote,
      nrolotecontratado,
    nrogspcontratado,
    CAST(coalesce(F.NroGsp_S, F.NroGsp_TS) AS VARCHAR(255)) NroGsp,
    SUBSTR(coalesce(F1.dtaentrada,C.Dtaentrada), 1, 10) Dtaentrada,
    SUBSTR(CAST(F1.DtaQuitada AS VARCHAR), 1, 10) DtaQuitada,
    coalesce(VlrInformado_S,VlrInformado_TS) VlrInformado,
    coalesce(VlrCalculado_S,VlrCalculado_TS)VlrCalculado,
    coalesce(Glosa_S,glosa_TS) Glosa,
    Situacao Situacao_Sisgeap,
    CASE WHEN D.dt_devolucao IS NOT NULL THEN 'Devolvida' ELSE TRANSLATE(F.Situacao_ts,'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ','aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC')    END                     AS SituacaoTMS,
     CASE
    WHEN RC.QtdRecursos > 0 THEN 'S'
    ELSE 'N'
END Tem_Recurso,

CAST(RC.QtdRecursos AS VARCHAR) AS Qtd_Recursos,

CASE
    WHEN RC.VlrInformado > COALESCE(Glosa_S,Glosa_TS)
    THEN 'S'
    ELSE 'N'
END AS Validacao,

RC.NroGspRecurso,
RC.RemessaRecurso,
RC.NroProtocolo_Rec,
RC.Situacao_Rec Situacao_Rec_SISGEAP,
RC.Situacao_Rec_TMS,
SUBSTR(RC.DtaEntradaRecurso, 1, 10) AS dtaentrada_ReC,
SUBSTR(RC.DtaQuitada, 1, 10) AS DtaQuitada_Rec,
RC.VlrInformado AS VlrInformado_Rec,
RC.VlrCalculado AS VlrCalculado_Rec,
RC.VlrGlosa AS VlrGlosa_Rec,
RC.Fonte_Principal,
SUBSTR(CAST(dt_devolucao AS VARCHAR), 1, 10) AS dt_devolucao,
obs_devolucao

    FROM FINAL F
    LEFT JOIN Recurso_Consolidado RC       ON RC.Chave_Recurso = COALESCE(F.NroGsp_S,F.NroGsp_TS)
    LEFT JOIN Devolvidas D      ON NroLote_TS        = D.num_grd
    LEFT JOIN (SELECT DISTINCT NroGsp, Nrocontratado, nroprotocolo, CAST(dtaentrada AS VARCHAR(255)) dtaentrada, Dtaquitada FROM prata.faturamento_consolidado) F1 ON F1.nrogsp = F.nrogsp_S
    LEFT JOIN (SELECT  DISTINCT CAST((CTM.cod_ts_conta + 6000000000) AS BIGINT) AS Nrogsp, CAST(c.cod_prestador AS INT) AS Nrocontratado, CAST(CTM.num_grd AS INT) AS Nrolote,CAST(CTM.mes_ano_ref AS VARCHAR(255)) AS Dtaentrada
    FROM bronze.ts_ctm_nr_contas CTM LEFT JOIN bronze.ts_prestador_servico c            ON CTM.cod_prestador_ts = c.cod_prestador_ts) C ON C.nrogsp = F.nrogsp_TS
    LEFT JOIN bronze.geap_d024_contratado D024 ON coalesce(F1.Nrocontratado,C.Nrocontratado) = D024.nrocontratado
