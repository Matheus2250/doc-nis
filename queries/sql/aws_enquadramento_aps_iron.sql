-- =============================================================================
-- ENQUADRAMENTO APS IRON POR BENEFICIÁRIO (COMPETÊNCIA)
-- Lista 1 linha por beneficiário com o enquadramento IRON (A–E) numa
-- competência, validando se o beneficiário estava ativo/cancelado no GEAP.
-- Documentação: ..\aws_enquadramento_aps_iron.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Competência hardcoded '202603' (trocar por demanda)
--   * Filtro de conferência por CPF comentado
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
WITH Albertinho AS (
    SELECT
        IE.usuario_cpf,
        IE.competencia,
        IE.enquadramento,
        vw.NroInscricao,
        vw.SeqCliente,
        vw.dtainscricao,
        vw.nmecliente,
        vw.NroCpfCliente,
        vw.situacao AS situacaogeap,
        vw.dtacancelamento,
        ROW_NUMBER() OVER (
            PARTITION BY vw.NroCpfCliente
            ORDER BY
                CASE WHEN vw.dtacancelamento IS NULL THEN 0 ELSE 1 END,
                COALESCE(vw.dtacancelamento, CAST('9999-12-31' AS TIMESTAMP)) DESC,
                vw.dtainscricao DESC
        ) AS ordem,
        CASE
            WHEN vw.dtacancelamento IS NOT NULL
                 AND date_diff('month', CAST(vw.dtacancelamento AS DATE), date_parse('202603', '%Y%m')) >= 2 THEN 'Cancelado' -- ? direção da diferença de datas presumida
            ELSE 'Ativo'
        END AS status_validacao
    FROM "bronze"."iron_enquadramento" IE
    INNER JOIN "bronze"."geap_vw_beneficiario" vw
        ON CAST(IE.usuario_cpf AS VARCHAR) = LPAD(CAST(vw.NroCpfCliente AS VARCHAR), 11, '0')
    WHERE IE.competencia = '202603'
      AND IE.enquadramento IN ('A','B','C','D','E')
)

SELECT
    CONCAT(CAST(NroInscricao AS VARCHAR), '-', CAST(SeqCliente AS VARCHAR)) AS Matricula,
    ordem,
    dtainscricao,
    nmecliente,
    NroCpfCliente,
    competencia,
    enquadramento,
    status_validacao,
    situacaogeap,
    dtacancelamento
FROM Albertinho
WHERE ordem = 1
-- AND LPAD(CAST(NroCpfCliente AS VARCHAR), 11, '0') = '41755855168'
