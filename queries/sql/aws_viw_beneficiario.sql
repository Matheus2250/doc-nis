-- =============================================================================
-- VISUALIZAÇÃO DE BENEFICIÁRIOS (VIW BENEFICIÁRIO)
-- Amostra rápida (10 linhas) da view geap_vw_beneficiario para conferir dados
-- básicos do beneficiário (matrícula, nome, idade, sexo, convênio, cidade).
-- Documentação: ..\aws_viw_beneficiario.md
-- Arquivo original: queries\Query's\AWS - Viw Beneficiário.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * LIMIT 10 — hardcoded (amostra); sem filtro de situacao ou data
-- =============================================================================

SELECT
    nroinscricao,
    seqcliente,
    CONCAT(CAST(nroinscricao AS VARCHAR), '-', CAST(SeqCliente AS VARCHAR)) AS IDCliente,  -- convenção inscricao-seq
    nmecliente,
    idadeatual,
    faixaetaria,
    sglsexo,
    tipobeneficiario,
    nroconveniada,
    sglconveniada,
    nmeconveniada,
    nrocidade,
    situacao
FROM "bronze"."geap_vw_beneficiario"
LIMIT 10
