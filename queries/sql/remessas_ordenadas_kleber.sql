-- =============================================================================
-- REMESSAS ORDENADAS — STATUS TMS (ORIGINAIS + RECURSOS) [KLEBER]
-- Status completo das remessas no TMS: remessas originais e suas
-- revisões/recursos emparelhados por ordenação (ordem 1 = original, ordem 2 =
-- recurso), com situação, valores, glosa calculada, grupo econômico e situação
-- GEAP.
-- Arquivo original documentado: queries\Query's\Remessas Ordenadas - Kleber.txt
-- Documentação: ..\remessas_ordenadas_kleber.md
--
-- PARÂMETROS:
--   * ind_situacao <> 11 (hardcoded) — exclui a situação 11
--   * Filtro opcional comentado: cod_prestador IN (...) (aplicar também na subquery do bloco 2)
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- VALIDAÇÃO:
--   * Núcleo da query (ts_ctm_nr × ts_situacao_remessa × ts_prestador_servico
--     + subquery v1_geap_integracao_guia_situacao_v2) validado via EXPLAIN.
--   * As 3 subqueries do schema migracao (vw_prestador_servico, grupo_economico,
--     grupo_economico_composicao) NÃO puderam ser validadas — a sessão não tem
--     permissão Lake Formation sobre o schema migracao (erro de acesso, não de
--     sintaxe). Conferir colunas antes de executar: v.ua / v.cod_prestador,
--     g.grupo_economico / g.cod_grupo_economico, gc.cod_prestador /
--     gc.cod_grupo_economico.
--   * CORREÇÃO APLICADA: a.cod_ts_nr_recurso não existe em ts_ctm_nr
--     → cod_ts_nr (o recurso é a própria NR).

SELECT
    1 AS ordem,
    a.cod_prestador,
    replace(c.nome_prestador, '&Amp;', ' ') AS nome_prestador,
    (SELECT MAX(v.ua)
     FROM migracao.vw_prestador_servico v
     WHERE v.cod_prestador = a.cod_prestador) AS ua, -- ? subquery correlacionada (MAX); coluna de junção presumida
    a.mes_ano_ref,
    date_trunc('month', a.data_emissao) AS mes_ano_ref_entrega,
    a.num_grd AS num_grd_origem,
    NULL AS num_grd_recurso,
    NULL AS cod_ts_nr_recurso,
    a.valor_contas_lidas,
    a.val_aprovado,
    a.valor_contas_lidas - a.val_aprovado AS val_glosa_calculado,
    a.val_aprovado_dif,
    a.ind_situacao,
    b.nome_situacao,
    (SELECT MAX(g.grupo_economico)
     FROM migracao.grupo_economico g
     JOIN migracao.grupo_economico_composicao gc
       ON gc.cod_grupo_economico = g.cod_grupo_economico -- ? colunas do join não documentadas
     WHERE gc.cod_prestador = a.cod_prestador) AS grupo_economico, -- ? junção por cod_prestador presumida
    (SELECT MAX(v2.situacao)
     FROM "bronze"."v1_geap_integracao_guia_situacao_v2" v2
     WHERE v2.nrocontratado = CAST(a.cod_prestador AS BIGINT)
       AND v2.nroprotocoloexterno = CAST(a.num_grd AS BIGINT)) AS situacao_geap -- ? nome da coluna de situação presumido
FROM "bronze"."ts_ctm_nr" a,
     "bronze"."ts_situacao_remessa" b,
     "bronze"."ts_prestador_servico" c
WHERE a.ind_situacao = b.ind_situacao
  AND a.cod_prestador_ts = c.cod_prestador_ts
  AND a.ind_situacao <> 11
  AND a.ind_uso = 'A'
-- AND a.cod_prestador IN () -- filtro opcional de prestador

UNION

SELECT
    2 AS ordem,
    a.cod_prestador,
    replace(c.nome_prestador, '&Amp;', ' ') AS nome_prestador,
    (SELECT MAX(v.ua)
     FROM migracao.vw_prestador_servico v
     WHERE v.cod_prestador = a.cod_prestador) AS ua, -- ? subquery correlacionada (MAX)
    a.mes_ano_ref,
    date_trunc('month', a.data_emissao) AS mes_ano_ref_entrega,
    CAST(a.num_grd_srcrev AS VARCHAR) AS num_grd_origem, -- ? cast BIGINT → VARCHAR (num_grd_srcrev)
    a.num_grd AS num_grd_recurso,
    a.cod_ts_nr AS cod_ts_nr_recurso, -- coluna real: cod_ts_nr (não existe cod_ts_nr_recurso; o recurso é a própria NR)
    a.valor_contas_lidas,
    a.val_aprovado,
    a.valor_contas_lidas - a.val_aprovado AS val_glosa_calculado,
    a.val_aprovado_dif,
    a.ind_situacao,
    b.nome_situacao,
    (SELECT MAX(g.grupo_economico)
     FROM migracao.grupo_economico g
     JOIN migracao.grupo_economico_composicao gc
       ON gc.cod_grupo_economico = g.cod_grupo_economico -- ? colunas do join não documentadas
     WHERE gc.cod_prestador = a.cod_prestador) AS grupo_economico, -- ? junção por cod_prestador presumida
    (SELECT MAX(v2.situacao)
     FROM "bronze"."v1_geap_integracao_guia_situacao_v2" v2
     WHERE v2.nrocontratado = CAST(a.cod_prestador AS BIGINT)
       AND v2.nroprotocoloexterno = CAST(a.num_grd AS BIGINT)) AS situacao_geap -- ? nome da coluna de situação presumido
FROM "bronze"."ts_ctm_nr" a,
     "bronze"."ts_situacao_remessa" b,
     "bronze"."ts_prestador_servico" c
WHERE a.ind_situacao = b.ind_situacao
  AND a.cod_prestador_ts = c.cod_prestador_ts
  AND a.ind_situacao <> 11
  AND a.ind_uso = 'R'
  AND CAST(a.num_grd_srcrev AS BIGINT) IN (
      SELECT DISTINCT CAST(num_grd AS BIGINT)
      FROM "bronze"."ts_ctm_nr"
      WHERE ind_uso = 'A'
        AND ind_situacao <> 11
  )
-- AND a.cod_prestador IN () -- filtro opcional de prestador (aplicar também na subquery acima)
ORDER BY cod_prestador, nome_prestador, num_grd_origem, ordem, num_grd_recurso
