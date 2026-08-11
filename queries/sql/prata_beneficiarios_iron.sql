-- =============================================================================
-- BENEFICIÁRIOS IRON POR COMPETÊNCIA (ENQUADRAMENTO A–E)
-- Extrato mensal de beneficiários com enquadramento IRON (A–E), com matrícula
-- unificada, dados cadastrais, situação GEAP, enquadramento e status validado
-- (Ativo/Cancelado) — provável query-fonte de prata.beneficiarios_iron.
-- Arquivo original documentado: queries\Query's\Prata.Beneficiarios_Iron.txt
-- Documentação: ..\prata_beneficiarios_iron.md
--
-- PARÂMETROS:
--   * Enquadramento (hardcoded: IE.enquadramento IN ('A','B','C','D','E'))
--   * ordem = 1 resolve a linha correta por competência
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- CORREÇÕES APLICADAS (schema real):
--   * dtacancelamento/dtainscricao/cancelamento NÃO existem em bronze.iron_enquadramento
--     → passam a vir de prata.beneficiario (VW), fonte do join por CPF.
--   * VW.SitGEAP não existe em prata.beneficiario → coluna real: situacao.

WITH Captacao AS (
    SELECT
        IE.usuario_cpf,
        IE.competencia,
        CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)) AS Matricula,
        date_trunc('month', date_parse(IE.competencia, '%Y%m')) AS DtCompetencia,
        VW.NmeCliente,
        VW.sglsexo,
        VW.idadeatual,
        VW.situacao AS SitGEAP, -- SitGEAP não existe em prata.beneficiario; coluna real: situacao
        VW.dtacancelamento,
        VW.dtainscricao,
        CASE WHEN VW.dtacancelamento IS NULL THEN 1 ELSE 2 END AS cancelamento, -- flag derivada (iron_enquadramento não tem coluna de cancelamento)
        IE.enquadramento,
        CASE
            WHEN VW.dtacancelamento IS NOT NULL
             AND date_diff('month',
                           CAST(VW.dtacancelamento AS DATE),
                           date_parse(IE.competencia, '%Y%m')) >= 2 -- ? diferença em meses cancelamento × competência
            THEN 'Cancelado'
            ELSE 'Ativo'
        END AS StatusValidacao,
        ROW_NUMBER() OVER (
            PARTITION BY IE.usuario_cpf, IE.competencia
            ORDER BY
                CASE WHEN VW.dtacancelamento IS NULL THEN 1 ELSE 2 END, -- "sem cancelamento 1º" (CASE 1/2)
                VW.dtacancelamento DESC,
                VW.dtainscricao DESC
        ) AS ordem
    FROM "bronze"."iron_enquadramento" IE
    LEFT JOIN prata.beneficiario VW
        ON CAST(NULLIF(REGEXP_REPLACE(IE.usuario_cpf, '[^0-9]', ''), '') AS BIGINT) = VW.NroCpfCliente
    WHERE IE.enquadramento IN ('A', 'B', 'C', 'D', 'E')
)
SELECT
    competencia,
    Matricula,
    NmeCliente,
    sglsexo,
    idadeatual,
    SitGEAP,
    dtacancelamento,
    enquadramento,
    StatusValidacao,
    DtCompetencia
FROM Captacao
WHERE ordem = 1
