-- =============================================================================
-- REMESSAS GERAIS (FATURAMENTO SISGEAP + BATIMENTO TMS, AGREGADO POR GSP)
-- Visão geral de remessas de um contratado: itens de GSP do
-- faturamento_consolidado enriquecidos com batimento TMS (TI029), guia
-- finalizada (TI028), recepção terceirizada (TI026), situação calculada,
-- recursos vinculados e totais agregados por GSP.
-- Arquivo original documentado: queries\Query's\Remessas Gerais.txt
-- Documentação: ..\remessas_gerais.md
--
-- PARÂMETROS:
--   * Contratado (hardcoded: F.NroContratado IN (21081158))
--   * Filtros opcionais comentados: ano, Tabela = 'GUIA_QUITADA', lotes/GSPs/serviços
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- CORREÇÕES APLICADAS (schema real de prata.faturamento_consolidado):
--   * UF não existe → ufprestador; Cidade → cidadeprestador; DesClasse → desclasse
--     (todos no faturamento_consolidado — D045/PR165/PR166 tornam-se joins mortos, comentados).
--   * NroGspGEAP → nrogsp; NroGspContratado → nrogspcontratado; NroTipoGuia → nrotpogsp;
--     NroGrpServico → nrogrpsip; VlrInformado → vlrtotalinformadoprestador;
--     NroGuiaFinalizada → nroguiafinalizada; NroLoteContratado → nrolotecontratado.
--   * TI026.DtaImportacao → dtaimportacao; PS01.NmeServico → nmeservico;
--     PS47.NmeGrpServico → nmegrpservico (não projetado no final → join removido).

WITH FINAL AS (
    SELECT
        FT001.ufprestador AS UF, -- UF não existe em faturamento_consolidado; coluna real: ufprestador
        FT001.NroContratado,
        D024.NmeFantasia,
        FT001.cidadeprestador AS Cidade, -- coluna real: cidadeprestador
        FT001.desclasse AS DesClasse, -- coluna real: desclasse
        FT001.NroProtocolo,
        FT001.NroLote,
        FT001.nrolotecontratado AS NroLoteContratado,
        FT001.nrogspcontratado AS NroGspContratado,
        FT001.nrotpogsp AS NroTipoGuia,
        FT001.nrogsp AS NroGspGEAP,
        FT001.nrogspvinculada AS NroGspVinculada,
        FT001.Dtaentrada,
        FT001.Dtaquitada,
        FT001.nroguiafinalizada AS NroGuiaFinalizada,
        FT001.Tabela,
        FT001.vlrtotalinformadoprestador AS VlrInformado, -- VlrInformado não existe; coluna real: vlrtotalinformadoprestador
        FT001.VlrCalculado,
        FT001.VlrGlosa,
        FT001.nroservico AS NroServico,
        FT001.nrogrpsip AS NroGrpServico
    FROM prata.faturamento_consolidado FT001
    LEFT JOIN "bronze"."geap_d024_contratado" D024
        ON FT001.NroContratado = D024.nrocontratado -- ? chave de junção presumida (não detalhada no .md)
    -- Joins mortos (dims não consumidas no resultado; chaves não documentadas) — comentados
    -- LEFT JOIN "bronze"."geap_d045_classe_contratado" D045 ON /* ?: chave não documentada */
    -- LEFT JOIN "bronze"."geap_pr166_grupo_economico_raiz_cnpj" PR166 ON /* ?: chave não documentada */
    -- LEFT JOIN "bronze"."geap_pr165_grupo_economico" PR165 ON /* ?: chave não documentada */
),
CABECUDO AS (
    SELECT DISTINCT
        F.UF,
        F.NroContratado,
        F.NmeFantasia,
        F.NroProtocolo,
        F.NroLote,
        F.NroLoteContratado,
        F.NroGspContratado,
        F.NroTipoGuia,
        F.NroGspGEAP,
        F.NroGspVinculada,
        COALESCE(F.Dtaentrada, TI026.DtaIntegracao, TI026.dtaimportacao) AS DtaEntrada,
        F.Dtaquitada AS DtaQuitada,
        CASE
            WHEN (TI026.StaTransferido IS NULL AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR F.Tabela = 'Controle de Guias' THEN 'Aguardando Liberação'
            WHEN (CAST(TI026.StaTransferido AS INT) = 0 AND TI026.NroGuiaFinalizada IS NOT NULL)
                 OR (F.Tabela IN ('FATURAMENTO', 'FATURAMENTO_OK') AND F.Dtaquitada IS NULL) THEN 'Processando Liberação'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NOT NULL AND TI026.DtaIntegracao IS NOT NULL)
                 OR F.Tabela = 'GUIA_QUITADA'
                 OR F.Dtaquitada IS NOT NULL THEN 'Remessa quitada (Pago)'
            WHEN TI026.NroGuiaFinalizada IS NULL THEN 'Sem Finalização'
            WHEN (CAST(TI026.StaTransferido AS INT) = 1 AND TI026.NroGuiaFinalizada IS NOT NULL
                  AND TI026.UserId IS NULL AND TI026.DtaIntegracao IS NOT NULL) THEN 'Remessa Automática'
            ELSE 'Situação não Prevista'
        END AS Situacao,
        TI028.NroProtocoloExterno,
        TI029.cod_ts_conta, -- ? colunas do batimento TMS não detalhadas no .md
        TI029.num_grd, -- ?
        TI029.mes_ano_ref, -- ?
        PS01.nmeservico AS NmeServico, -- coluna real: nmeservico
        CASE WHEN F.VlrGlosa > 0 THEN 'SIM' ELSE 'NÃO' END AS Existe_Glosa,
        COALESCE(r.TemRecurso, 'Não') AS TemRecurso,
        r.Rec_Lote,
        r.Rec_NroGsp,
        r.REC_Situacao, -- ? nome/valor da situação do recurso não detalhado no .md
        r.Rec_Tabela,
        F.Tabela,
        F.VlrInformado,
        F.VlrCalculado,
        F.VlrGlosa
    FROM FINAL F
    LEFT JOIN "bronze"."geap_ti028_guia_finalizada_tercerizada" TI028
        ON TI028.NroGuiaFinalizada = F.NroGuiaFinalizada
    LEFT JOIN "bronze"."geap_ti029_batimento_remessa_tms" TI029
        ON TI029.num_grd = TI028.NroProtocoloExterno
       AND TI029.nrogsp = F.NroGspGEAP
    LEFT JOIN "bronze"."geap_ti026_recepcao_tercerizada" TI026
        ON TI026.NroGuiaFinalizada = F.NroGuiaFinalizada
    LEFT JOIN "bronze"."geap_ps01_servico" PS01
        ON PS01.NroServico = F.NroServico
    LEFT JOIN (
        -- 1º recurso por GSP vinculada (GSP do tipo 18)
        SELECT
            NroGspVinculada,
            NroContratado,
            NroLote AS Rec_Lote,
            NroGspGEAP AS Rec_NroGsp,
            Tabela AS Rec_Tabela,
            'Sim' AS TemRecurso,
            CASE WHEN VlrGlosa > 0 THEN 'SIM' ELSE 'NÃO' END AS REC_Situacao, -- ? valor da situação do recurso não detalhado no .md
            ROW_NUMBER() OVER (PARTITION BY NroGspVinculada, NroContratado
                               ORDER BY Dtaentrada DESC) AS Rec_SequenciaRecurso -- ? ordem de prioridade presumida
        FROM FINAL
        WHERE NroTipoGuia = 18
    ) r
        ON r.NroGspVinculada = F.NroGspGEAP
       AND r.NroContratado = F.NroContratado
       -- ? cuidado: o join original NÃO filtra Rec_SequenciaRecurso = 1 (pode duplicar linhas)
    WHERE F.NroContratado IN (21081158)
    -- AND YEAR(COALESCE(F.Dtaentrada, TI026.DtaIntegracao, TI026.DtaImportacao)) >= 2023
    -- AND F.Tabela = 'GUIA_QUITADA'
    -- AND F.NroLote / NroLoteContratado / NroGspGEAP / NroGspContratado / NroProtocolo / NroServico IN (...)
)
SELECT
    C.UF,
    C.NroContratado,
    C.NmeFantasia,
    C.DtaEntrada,
    C.DtaQuitada,
    C.NroProtocolo,
    C.NroLote,
    C.NroLoteContratado,
    C.NroGspContratado,
    C.NroTipoGuia,
    C.NroGspGEAP,
    C.NroGspVinculada,
    C.Situacao,
    CAST(SUM(C.VlrInformado) AS DECIMAL(12,2)) AS VlrInformado,
    CAST(SUM(C.VlrCalculado) AS DECIMAL(12,2)) AS VlrCalculado,
    CAST(SUM(C.VlrGlosa) AS DECIMAL(12,2)) AS VlrGlosa,
    C.TemRecurso,
    C.Rec_Lote,
    C.Rec_NroGsp,
    C.Tabela
FROM CABECUDO C
-- LEFT JOIN "bronze"."geap_d030_cliente" D030
--     ON CONCAT(D030.nroinscricao,'-',D030.seqcliente) = C.Beneficiario -- join morto (não usado)
GROUP BY
    C.UF, C.NroContratado, C.NmeFantasia, C.DtaEntrada, C.DtaQuitada,
    C.NroProtocolo, C.NroLote, C.NroLoteContratado, C.NroGspContratado,
    C.NroTipoGuia, C.NroGspGEAP, C.NroGspVinculada, C.Situacao,
    C.TemRecurso, C.Rec_Lote, C.Rec_NroGsp, C.Tabela
