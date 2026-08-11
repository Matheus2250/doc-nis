-- =============================================================================
-- REMESSAS DEVOLVIDAS (POR PRESTADOR)
-- Remessas (NR) de um prestador com dados de devolução (data, observação) e
-- valores (contas, glosado, aprovado) — consulta simples de devoluções TMS.
-- Arquivo original documentado: queries\Query's\Remessas Devolvidas.txt
-- Documentação: ..\remessas_devolvidas.md
--
-- PARÂMETROS:
--   * Prestador (hardcoded: cod_prestador IN ('17074592') — string)
--   * Filtros opcionais comentados: dt_registro_devolucao IS NOT NULL e num_grd IN (...)
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.

SELECT
    tsrr.cod_prestador,
    tsrr.num_grd,
    tsrr.data_entrega,
    tsrr.ind_uso,
    tsrr.dt_devolucao,
    tsrr.obs_devolucao,
    CAST(tsrr.valor_contas AS DECIMAL(12,2)) AS valor_contas,
    CAST(tsrr.valor_glosado AS DECIMAL(12,2)) AS valor_glosado,
    CAST(tsrr.val_aprovado AS DECIMAL(12,2)) AS val_aprovado
FROM "bronze"."ts_ctm_nr" tsrr
WHERE tsrr.cod_prestador IN ('17074592')
-- AND tsrr.dt_registro_devolucao IS NOT NULL -- filtro opcional: apenas remessas com data de devolução
-- AND num_grd IN () -- filtro opcional: remessa específica
