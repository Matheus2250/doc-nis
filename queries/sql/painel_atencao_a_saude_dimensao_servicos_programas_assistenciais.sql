-- =============================================================================
-- PAINEL ATENÇÃO À SAÚDE — DIMENSÃO SERVIÇOS DOS PROGRAMAS ASSISTENCIAIS
-- Dimensão de serviços dos programas assistenciais do painel (PGC, Tratamento
-- Seriado, Hiperdia e Internação Domiciliar), enriquecida com as descrições do
-- catálogo SIP (ps01/ps45/ps47/ps49/ps50) e chave SKSERVICO.
-- Documentação: ..\painel_atencao_a_saude_dimensao_servicos_programas_assistenciais.md
-- Arquivo original documentado: queries\Query's\Painel Atenção à Saúde\Dimensão Serviços Programas Assistenciais.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * Listas fixas hardcoded: 34 PGC + 16 Tratamento Seriado + 11 Hiperdia
--   * Bloco dinâmico (Internação Domiciliar): DATE(dtaatendimento) >= DATE '2021-01-01'
-- =============================================================================

WITH servicos AS (
    -- Lista única de NroServico dos programas (UNION deduplica entre os blocos)
    SELECT nroservico
    FROM (
        -- TODO: 34 códigos PGC (9789xxxx/979xxxxx) — lista não documentada no .md
        -- (ex.: 97890014, 97950203, 97960209)
        SELECT 97890014 AS nroservico UNION
        SELECT 97950203 UNION
        SELECT 97960209
        -- TODO: demais códigos PGC
    ) pgc

    UNION

    SELECT nroservico
    FROM (
        -- TODO: 16 códigos Tratamento Seriado — lista não documentada no .md
        -- (ex.: 97870803, 97920096, 97930180)
        SELECT 97870803 AS nroservico UNION
        SELECT 97920096 UNION
        SELECT 97930180
        -- TODO: demais códigos Tratamento Seriado
    ) ts

    UNION

    SELECT nroservico
    FROM (
        -- 11 códigos Hiperdia (lista documentada em
        -- painel_atencao_a_saude_fato_hiperdia.md)
        SELECT 97850012 AS nroservico UNION
        SELECT 97850322 UNION
        SELECT 97850330 UNION
        SELECT 97850446 UNION
        SELECT 97960179 UNION
        SELECT 97960187 UNION
        SELECT 98920006 UNION
        SELECT 98920014 UNION
        SELECT 98920022 UNION
        SELECT 98920030 UNION
        SELECT 97060046
    ) hiperdia

    UNION

    -- Bloco dinâmico: Internação Domiciliar derivada do faturamento
    SELECT DISTINCT nroservico
    FROM prata.faturamento_consolidado
    WHERE nrotpointernacao_reg = 1
      AND nroregimeinternacao_reg = 3
      AND DATE(dtaatendimento) >= DATE '2021-01-01'
)

SELECT DISTINCT
    -- ?: ROW_NUMBER sobre SELECT DISTINCT (numeração por nroservico, documentada no .md)
    ROW_NUMBER() OVER (ORDER BY ps01.nroservico) AS SKSERVICO,
    ps47.nmegrpservico,
    ps49.nmegrpsip,
    ps01.nmeservico,
    ps50.nmesubgrpsip,
    ps45.nmetabservico,
    ps01.nroprtanestesico,
    s.nroservico
FROM servicos s
INNER JOIN "bronze"."geap_ps01_servico" ps01 ON s.nroservico = ps01.nroservico
LEFT JOIN "bronze"."geap_ps45_tabela_servico" ps45 ON ps01.nrotabservico = ps45.nrotabservico
LEFT JOIN "bronze"."geap_ps47_grupo_servico" ps47 ON ps01.nrogrpservico = ps47.nrogrpservico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" ps50 ON ps01.nrosubgrpsip = ps50.nrosubgrpsip
LEFT JOIN "bronze"."geap_ps49_grupo_sip" ps49 ON ps50.nrogrpsip = ps49.nrogrpsip
