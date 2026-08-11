-- =============================================================================
-- IDOSOS COM CIDs DE DEMÊNCIA — UTILIZAÇÃO E SERVIÇOS ESPECÍFICOS
-- Acompanha beneficiários idosos (60+) com CID de demência (F00-F09) com
-- atendimento desde 2024, com flags de TC de crânio e do medicamento KISUNLA,
-- agregado por beneficiário x ano.
-- Arquivo original documentado: queries\Query's\Idosos - cids demencia.txt
-- Documentação: ..\idosos_cids_demencia.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Janela fixa: DtaAtendimento entre 2024-01-01 e current_date (hardcoded)
--   * Idade mínima: 60 (IdadeAtual — idade HOJE, não a do atendimento)
-- =============================================================================

WITH BASE AS (
    SELECT
        F.NroInscricao,
        F.SeqCliente,
        CONCAT(CAST(F.NroInscricao AS VARCHAR), '-',
               CAST(F.SeqCliente AS VARCHAR)) AS Idcliente,
        F.Autorizacao,
        CAST(substr(CAST(F.DtaAtendimento AS VARCHAR), 1, 7) AS VARCHAR) AS AnoMes,  -- ? yyyy-MM
        F.tpointernacao_fat AS TpoInt,
        CASE WHEN F.NroServico IN (41001010) THEN 1 ELSE 0 END AS fl_TC_CRANIO,
        CASE WHEN F.NroServico IN (90611543) THEN 1 ELSE 0 END AS fl_KISUNLA,
        CASE WHEN regexp_like(F.CodCid1, '^F00') THEN 1 ELSE 0 END AS fl_cid_Alzheimer,
        CASE WHEN regexp_like(F.CodCid1, '^F0[1-9]') THEN 1 ELSE 0 END AS fl_cid_Demencias,
        CASE
            WHEN F.NroServico IN (41001010) THEN 'TC - CRANIO'
            WHEN F.NroServico IN (90611543) THEN 'KISUNLA'
            ELSE 'Outros'
        END AS TpoEvento_Base,
        CAST(F.Qtdpaga AS INTEGER) AS Qtdpaga,          -- ? cast para INTEGER (trunca)
        CAST(F.VlrCalculado AS INTEGER) AS VlrCalculado, -- ? cast para INTEGER (trunca)
        vw.IdadeAtual,
        vw.SglSexo,
        vw.UFResidencia,
        vw.FaixaEtaria,
        F.CodCid1
    FROM prata.faturamento_consolidado F
    INNER JOIN "bronze"."geap_vw_beneficiario" vw
        ON vw.NroInscricao = F.NroInscricao
       AND vw.SeqCliente = F.SeqCliente
    WHERE F.DtaAtendimento >= DATE '2024-01-01'
      AND F.DtaAtendimento <= current_date
      AND vw.IdadeAtual >= 60
),

AGG AS (
    SELECT
        Idcliente,
        Autorizacao,
        AnoMes,
        SUM(fl_TC_CRANIO) AS fl_TC_CRANIO,
        SUM(fl_KISUNLA) AS fl_KISUNLA,
        SUM(fl_cid_Alzheimer) AS fl_cid_Alzheimer,
        SUM(fl_cid_Demencias) AS fl_cid_Demencias,
        SUM(Qtdpaga) AS Qtdpaga,
        SUM(VlrCalculado) AS VlrCalculado,
        MAX(IdadeAtual) AS IdadeAtual,
        MAX(SglSexo) AS SglSexo,
        MAX(UFResidencia) AS UFResidencia,
        MAX(FaixaEtaria) AS FaixaEtaria,
        MAX(CodCid1) AS CodCid1
    FROM BASE
    GROUP BY Idcliente, Autorizacao, AnoMes
)

SELECT
    Idcliente,
    CAST(substr(AnoMes, 1, 4) AS INTEGER) AS Ano,
    MAX(IdadeAtual) AS IdadeAtual,
    MAX(SglSexo) AS SglSexo,
    MAX(UFResidencia) AS UFResidencia,
    MAX(FaixaEtaria) AS FaixaEtaria,
    SUM(Qtdpaga) AS QtdTotal,
    SUM(VlrCalculado) AS ValorTotal,
    SUM(fl_TC_CRANIO) AS fl_TC_CRANIO,
    SUM(fl_KISUNLA) AS fl_KISUNLA,
    SUM(fl_cid_Alzheimer) AS fl_cid_Alzheimer,
    SUM(fl_cid_Demencias) AS fl_cid_Demencias
FROM AGG
GROUP BY Idcliente, CAST(substr(AnoMes, 1, 4) AS INTEGER)
