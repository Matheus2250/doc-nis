-- =============================================================================
-- VINCULAÇÃO DE REGISTROS NIP (ANS)
-- Lista vínculos entre NIP (Número de Identificação do Profissional, ANS) e
-- registros vinculados, a partir de DtaAtualizacao >= 2023-01-01.
-- Documentação: ..\aws_vinculacao_nip.md
-- Arquivo original: queries\Query's\AWS - Vinculação NIP.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * DtaAtualizacao >= date '2023-01-01' — hardcoded (janela fixa)
-- =============================================================================

SELECT
    NroVinculacaoRegistro,
    NroGeapNip,
    NroTpoVinculacao,
    NroRegistroVinculado,
    DesRegistroVinculado,
    UserId,
    DtaAtualizacao,
    StaFlexibilizacao
FROM "bronze"."geap_nip013_ans_vinculacao_registros_nip"
WHERE DtaAtualizacao >= date '2023-01-01'  -- hardcoded — janela fixa de atualização
-- Sem DISTINCT, sem GROUP BY, sem ORDER BY e sem LIMIT (conforme documentado)
-- Para um NIP/registro específico: AND NroGeapNip IN (...) / AND NroRegistroVinculado = ...
