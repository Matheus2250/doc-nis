-- =============================================================================
-- CONSULTAS IRON (PA + AGENDAMENTOS)
-- Consolida as consultas concluídas da plataforma IRON — atendimentos de
-- programa (PA) e agendamentos — vinculadas ao beneficiário GEAP, com
-- profissional, especialidade, NPS e cabine.
-- Documentação: ..\aws_consultas_iron.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Status 'Completed' e período >= 202401 hardcoded
--   * Colunas de conferência (usuario_cod, cpf_iron, cpf_geap) comentadas
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

-- Bloco 1: atendimentos PA
SELECT
    CONCAT(CAST(VW.nroinscricao AS VARCHAR), '-', CAST(VW.seqcliente AS VARCHAR)) AS Matricula,
    PA.pa_cod AS codigoconsulta,
    PA.pa_status AS status,
    date_format(CAST(PA.pa_dt_registro AS TIMESTAMP), '%d/%m/%Y') AS dt_consulta, -- ? coluna de data presumida
    date_format(CAST(PA.pa_dt_registro AS TIMESTAMP), '%Y%m') AS ano_mes, -- ? coluna de data presumida
    TRANSLATE(PA.profissional_tipo,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS profissional,
    NULL AS especialidade, -- ? bloco PA não possui especialidade documentada
    'PA' AS programa_tipo,
    PA.pa_avaliacao_nota AS NPS,
    PA.pa_cabine AS CABINE -- iron_pa não tem coluna CABINE; coluna real é 'pa_cabine'
FROM "bronze"."iron_pa" PA
LEFT JOIN "bronze"."iron_resumo_saude" IRS
    ON PA.usuario_cod = IRS.usuario_cod
INNER JOIN prata.beneficiario VW
    ON CAST(IRS.usuario_cpf AS VARCHAR) = LPAD(CAST(CAST(VW.nrocpfcliente AS BIGINT) AS VARCHAR), 11, '0')
WHERE PA.pa_status = 'Completed'
  AND date_format(CAST(PA.pa_dt_registro AS TIMESTAMP), '%Y%m') >= '202401'
--  , IRS.usuario_cod, IRS.usuario_cpf AS cpf_iron, VW.nrocpfcliente AS cpf_geap -- colunas de conferência (descomentar)

UNION

-- Bloco 2: agendamentos
SELECT
    CONCAT(CAST(VW.nroinscricao AS VARCHAR), '-', CAST(VW.seqcliente AS VARCHAR)) AS Matricula,
    AG.agendamento_cod AS codigoconsulta,
    AG.agendamento_status AS status,
    date_format(CAST(AG.agendamento_dt_consulta AS TIMESTAMP), '%d/%m/%Y') AS dt_consulta,
    date_format(CAST(AG.agendamento_dt_consulta AS TIMESTAMP), '%Y%m') AS ano_mes,
    TRANSLATE(AG.agendamento_especialidade,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS profissional,
    TRANSLATE(AG.agendamento_especialidade,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS especialidade, -- ? origem exata da especialidade presumida
    TRANSLATE(AG.agendamento_programa_tipo,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS programa_tipo,
    AG.agendamento_avaliacao_nota AS NPS,
    AG.agendamento_cabine AS CABINE -- iron_agendamento não tem coluna CABINE; coluna real é 'agendamento_cabine'
FROM "bronze"."iron_agendamento" AG
LEFT JOIN "bronze"."iron_resumo_saude" IRS
    ON AG.usuario_cod = IRS.usuario_cod
INNER JOIN prata.beneficiario VW
    ON CAST(IRS.usuario_cpf AS VARCHAR) = LPAD(CAST(CAST(VW.nrocpfcliente AS BIGINT) AS VARCHAR), 11, '0')
WHERE AG.agendamento_status = 'Completed'
  AND date_format(CAST(AG.agendamento_dt_consulta AS TIMESTAMP), '%Y%m') >= '202401'
--  , IRS.usuario_cod, IRS.usuario_cpf AS cpf_iron, VW.nrocpfcliente AS cpf_geap -- colunas de conferência (descomentar)
