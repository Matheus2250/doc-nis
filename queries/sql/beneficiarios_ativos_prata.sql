-- =============================================================================
-- BENEFICIÁRIOS ATIVOS (CRIANÇAS E ADOLESCENTES ≤ 14 ANOS)
-- Extrai a carteira de beneficiários ativos/suspensos com até 14 anos e sem
-- reciprocidade (stareciprocidade = 0) da prata.beneficiario, com dados
-- cadastrais normalizados (sem acentos).
-- Documentação: ..\beneficiarios_ativos_prata.md
-- Arquivo original documentado: queries\Query's\Beneficiários ativos (prata).txt
-- Uso: carteira de crianças/adolescentes para programas assistenciais/malings.
--
-- PARÂMETROS:
--   * idadeatual <= 14 (hardcoded)
--   * stareciprocidade = 0 (hardcoded)
--   * situacao IN ('A', 'S') (hardcoded — Ativo e Suspenso)
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- =============================================================================

SELECT
    ua_proprietaria AS UA,
    num_associado AS CIB,
    TRANSLATE(nmecliente,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS Nome,
    idadeatual AS Idade,
    TRANSLATE(nmeplano,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS Plano,
    TRANSLATE(logradourotitular,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS Endereco,
    numerotitular AS Numero,
    bairro,
    TRANSLATE(nmecidadetitular,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS Cidade,
    ufresidenciatitular AS UF
FROM prata.beneficiario
WHERE idadeatual <= 14
  AND stareciprocidade = 0
  AND situacao IN ('A', 'S')
