-- =============================================================================
-- REGULAÇÃO SIGEAP (SOLICITAÇÕES DE AUTORIZAÇÃO POR SERVIÇO)
-- Solicitações de autorização da regulação TISS (RT001/RT003) para 19 serviços,
-- com status traduzido, quantidades (solicitada × autorizada) e prestador.
-- Arquivo original documentado: queries\Query's\Regulação SIGEAP.txt
-- Documentação: ..\regulacao_sigeap.md
--
-- PARÂMETROS:
--   * Janela temporal (hardcoded: dtaautorizacao entre 2023-01-01 e current_date)
--   * 19 serviços-alvo (hardcoded: RT03.nroservico IN (...))
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.

SELECT
    RT01.nrogspsolicitacao,
    RT01.nrosenhaautorizacao,
    RT01.stasolicitacao,
    CASE RT01.stasolicitacao
        WHEN 1 THEN 'Autorizado'
        WHEN 2 THEN 'Em análise'
        WHEN 3 THEN 'Negado'
        WHEN 4 THEN 'Aguardando justificativa técnica do solicitante'
        WHEN 5 THEN 'Aguardando documentação do prestador'
        WHEN 6 THEN 'Solicitação cancelada'
        WHEN 7 THEN 'Autorizado parcialmente'
        WHEN 99 THEN 'Concluir'
        WHEN 101 THEN 'Autorizado TMS (Senha no TMS)'
        WHEN 255 THEN 'Em Edição'
        ELSE 'Status desconhecido'
    END AS status_solicitacao,
    RT03.qtdsolicitada,
    RT03.qtdautorizada,
    RT03.nroservico,
    PS01.nmeservico,
    RT01.nrocontratado,
    P.nmefantasia,
    RT01.nroinscricao,
    RT01.seqcliente,
    RT01.dtaautorizacao,
    YEAR(RT01.dtaautorizacao) AS AnoAutorizacao,
    MONTH(RT01.dtaautorizacao) AS MesAutorizacao
FROM "bronze"."geap_rt001_solicitacao_autorizacao_regulacao_tiss" RT01
LEFT JOIN "bronze"."geap_rt003_item_solicitacao_autorizacao" RT03
    ON RT01.nrogspsolicitacao = RT03.nrogspsolicitacao
LEFT JOIN "bronze"."geap_ps01_servico" PS01
    ON CAST(RT03.nroservico AS INT) = PS01.nroservico
LEFT JOIN "bronze"."geap_d024_contratado" P
    ON CAST(RT01.nrocontratado AS INTEGER) = P.nrocontratado
WHERE date(RT01.dtaautorizacao) BETWEEN date '2023-01-01' AND current_date
  AND RT03.nroservico IN (30101271, 30101972, 31002218, 31002390, 30301220, 30401054, 30401070, 30501342, 30501369, 30602033, 30602114, 30602327, 30602351, 31009050, 30301165, 30301181, 30907136, 30907144, 30907152)
