-- =============================================================================
-- PERFIL DE BENEFICIÁRIOS APS DIGITAL (enquadramento IRON + resumo de saúde)
-- Perfil de saúde dos beneficiários enquadrados na APS (A–E) no sistema IRON:
-- flags de resumo_saude, estratificação e antiguidade da captação.
-- Documentação: ..\aws_perfil_aps_digital.md
-- Arquivo original: queries\Query's\AWS - Perfil APS digital.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * IE.enquadramento IN ('A','B','C','D','E') (hardcoded)
--   * Filtros comentados: competencia, captação (IRS2 — bug latente) e Situacao = 'Ativo'
-- =============================================================================

SELECT DISTINCT
    IE.usuario_cod,
    IRS.usuario_estratificacao_atual,
    IE.enquadramento,
    IE.competencia,
    IRS.resumosaude_diabetes,                 -- nomes reais das flags resumosaude_* verificados via EXPLAIN (correções aplicadas)
    IRS.resumosaude_hipertensao,
    IRS.resumosaude_cardiopatia,
    IRS.resumosaude_doenca_respiratoria,      -- era resumosaude_respiratoria
    IRS.resumosaude_asma_bronquite,
    IRS.resumosaude_renal,
    IRS.resumosaude_doenca_osteomuscular,     -- era resumosaude_osteomuscular
    IRS.resumosaude_dislipidemia,
    IRS.resumosaude_saude_mental,
    IRS.resumosaude_artrite,
    IRS.resumosaude_osteoporose,
    IRS.resumosaude_doenca_cerebrovascular,   -- era resumosaude_cerebrovascular
    IRS.resumosaude_doenca_sistema_endocrino, -- era resumosaude_endocrino
    IRS.resumosaude_consumo_alcool,
    IRS.resumosaude_frequencia_atividade_fisica,  -- era resumosaude_atividade_fisica
    IRS.resumosaude_consumo_gordura_trans,   -- era resumosaude_gordura_trans
    IRS.resumosaude_classificacao_obesidade, -- era resumosaude_obesidade
    date_diff('day', CAST(IRS.usuario_dt_captacao_aps AS date), current_date) AS dias_desde_captacao,
    format_datetime(CAST(IRS.usuario_dt_captacao_aps AS TIMESTAMP), 'yyyy-MM') AS DtaCaptacao
FROM "bronze"."iron_enquadramento" IE
LEFT JOIN "bronze"."iron_resumo_saude" IRS
    ON IE.usuario_cod = IRS.usuario_cod
LEFT JOIN "bronze"."geap_vw_beneficiario" VW
    ON CAST(VW.NroCpfCliente AS VARCHAR) = IRS.usuario_cpf  -- join sem efeito (nenhuma coluna selecionada)
WHERE IE.enquadramento IN ('A', 'B', 'C', 'D', 'E')  -- hardcoded — enquadramentos válidos da APS
-- AND IE.competencia = '202602'
-- AND IRS2.usuario_dt_captacao_aps is not null   -- ? bug latente: alias IRS2 não existe (deveria ser IRS)
-- AND VW.Situacao = 'Ativo'
