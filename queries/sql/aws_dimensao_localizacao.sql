-- =============================================================================
-- DIMENSÃO LOCALIZAÇÃO (PROVA DE CONCEITO)
-- Consulta trivial de reconhecimento do dicionário de cidades: amostra de 10
-- registros para validar a estrutura antes de montar a dimensão de localização.
-- Documentação: ..\aws_dimensao_localizacao.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- =============================================================================

SELECT DISTINCT
    nrocidade,
    nmecidade,
    sglestado,
    cep,
    nrocidadeibge
FROM "bronze"."geap_d044_cidade"
LIMIT 10
