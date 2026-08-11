-- =============================================================================
-- POPULAÇÃO ELEGÍVEL — RASTREIO ONCOLÓGICO (MAMA, COLO DO ÚTERO, COLORRETAL)
-- Denominadores para os indicadores de cobertura de rastreamento populacional:
--   (1) mulheres 50-69 anos            -> rastreio de mama (mamografia)
--   (2) mulheres 25-60 anos            -> rastreio de colo do útero (HPV/citologia)
--   (3) homens + mulheres, > 50 anos   -> rastreio colorretal
-- Documentação: ..\populacao_elegivel_rastreio_oncologico.md
-- Fonte: prata.beneficiario (cadastro mestre — situação cadastral atual, NÃO é
-- série temporal como a carteira_beneficiario_snapshot).
--
-- PARÂMETROS:
--   * stareciprocidade = 0 (hardcoded — exclui reciprocidade)
--   * situacao IN ('A', 'S') (hardcoded — Ativo e Suspenso; ver nota abaixo)
--
-- NOTA: situacao = 'S' (Suspenso) está incluído por padrão. Dependendo do
-- estudo/indicador, pode ser necessário restringir a situacao = 'A' apenas
-- (ajustar o WHERE conforme a demanda).
--
-- Validado via execução real no Athena (workgroup prd.predicta) em 2026-08-07.
-- =============================================================================

SELECT
    COUNT(DISTINCT CASE WHEN sglsexo = 'F' AND idadeatual BETWEEN 50 AND 69
          THEN CONCAT(CAST(nroinscricao AS VARCHAR), '-', CAST(seqcliente AS VARCHAR)) END) AS fem_50_a_69,
    COUNT(DISTINCT CASE WHEN sglsexo = 'F' AND idadeatual BETWEEN 25 AND 60
          THEN CONCAT(CAST(nroinscricao AS VARCHAR), '-', CAST(seqcliente AS VARCHAR)) END) AS fem_25_a_60,
    COUNT(DISTINCT CASE WHEN idadeatual > 50
          THEN CONCAT(CAST(nroinscricao AS VARCHAR), '-', CAST(seqcliente AS VARCHAR)) END) AS total_maior_50_anos,
    COUNT(DISTINCT CONCAT(CAST(nroinscricao AS VARCHAR), '-', CAST(seqcliente AS VARCHAR))) AS total_vigente
FROM prata.beneficiario
WHERE situacao IN ('A', 'S')
  AND stareciprocidade = 0
