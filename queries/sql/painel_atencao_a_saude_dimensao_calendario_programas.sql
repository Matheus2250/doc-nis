-- =============================================================================
-- PAINEL ATENÇÃO À SAÚDE — DIMENSÃO CALENDÁRIO DOS PROGRAMAS
-- Dimensão de datas do painel: todos os dias com atendimento em
-- faturamento_consolidado desde 2021-01-01 até hoje, com hierarquia de ano,
-- mês, semana, trimestre e indicadores (dia da semana, fim de semana).
-- Documentação: ..\painel_atencao_a_saude_dimensao_calendario_programas.md
-- Arquivo original documentado: queries\Query's\Painel Atenção à Saúde\Dimensão Calendário Programas.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE — janela do painel
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
WITH datas AS (
    -- Dias com atendimento no período (sem gap-fill)
    SELECT DISTINCT CAST(dtaatendimento AS DATE) AS data
    FROM prata.faturamento_consolidado
    WHERE dtaatendimento IS NOT NULL
      AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
)

SELECT
    d.data,
    YEAR(d.data) AS ano,
    YEAR(d.data) AS ano_por_ordem_numerico,
    DAY(d.data) AS dia_do_mes,
    DAY_OF_YEAR(d.data) AS dia_do_ano,
    -- ?: mapeamento exato do CASE não documentado; .md indica 1=DOMINGO…7=SÁBADO
    -- (ajustar conforme o dialeto de DAY_OF_WEEK da engine de execução)
    DAY_OF_WEEK(d.data) AS dia_da_semana_numero,
    CASE DAY_OF_WEEK(d.data)
        WHEN 1 THEN 'DOMINGO'
        WHEN 2 THEN 'SEGUNDA'
        WHEN 3 THEN 'TERCA'
        WHEN 4 THEN 'QUARTA'
        WHEN 5 THEN 'QUINTA'
        WHEN 6 THEN 'SEXTA'
        WHEN 7 THEN 'SABADO'
    END AS dia_da_semana_nome,
    -- ?: CASE documentado (1->7, senão DAY_OF_WEEK-1) assumindo DAY_OF_WEEK com 1=DOMINGO
    CASE DAY_OF_WEEK(d.data)
        WHEN 1 THEN 7
        ELSE DAY_OF_WEEK(d.data) - 1
    END AS dia_da_semana_por_ordem_d_n,
    FORMAT_DATETIME(CAST(d.data AS TIMESTAMP), 'dd/MM/yyyy') AS day_desc,
    CASE
        WHEN DAY_OF_WEEK(d.data) IN (1, 7) THEN 'SIM'
        ELSE 'NAO'
    END AS fim_de_semana_indicador,
    MONTH(d.data) AS mes_numero,
    CASE MONTH(d.data)
        WHEN 1 THEN 'JAN'
        WHEN 2 THEN 'FEV'
        WHEN 3 THEN 'MAR'
        WHEN 4 THEN 'ABR'
        WHEN 5 THEN 'MAI'
        WHEN 6 THEN 'JUN'
        WHEN 7 THEN 'JUL'
        WHEN 8 THEN 'AGO'
        WHEN 9 THEN 'SET'
        WHEN 10 THEN 'OUT'
        WHEN 11 THEN 'NOV'
        WHEN 12 THEN 'DEZ'
    END AS mes_abrev,
    CASE MONTH(d.data)
        WHEN 1 THEN 'JANEIRO'
        WHEN 2 THEN 'FEVEREIRO'
        WHEN 3 THEN 'MARCO'
        WHEN 4 THEN 'ABRIL'
        WHEN 5 THEN 'MAIO'
        WHEN 6 THEN 'JUNHO'
        WHEN 7 THEN 'JULHO'
        WHEN 8 THEN 'AGOSTO'
        WHEN 9 THEN 'SETEMBRO'
        WHEN 10 THEN 'OUTUBRO'
        WHEN 11 THEN 'NOVEMBRO'
        WHEN 12 THEN 'DEZEMBRO'
    END AS mes_nome,
    -- ?: formato exato ('JAN/2025') — concatenação não documentada literalmente
    CONCAT(CASE MONTH(d.data)
                WHEN 1 THEN 'JAN' WHEN 2 THEN 'FEV' WHEN 3 THEN 'MAR'
                WHEN 4 THEN 'ABR' WHEN 5 THEN 'MAI' WHEN 6 THEN 'JUN'
                WHEN 7 THEN 'JUL' WHEN 8 THEN 'AGO' WHEN 9 THEN 'SET'
                WHEN 10 THEN 'OUT' WHEN 11 THEN 'NOV' WHEN 12 THEN 'DEZ'
           END,
           '/', CAST(YEAR(d.data) AS VARCHAR)) AS mes_ano,
    YEAR(d.data) * 100 + MONTH(d.data) AS indice_ano_mes,
    DAY(LAST_DAY_OF_MONTH(d.data)) AS qtd_de_dias_no_mes,
    WEEK(d.data) AS semana_do_ano_numero,
    -- ?: formato 'SEM 01' — concatenação com zero à esquerda não documentada literalmente
    CONCAT('SEM ', LPAD(CAST(WEEK(d.data) AS VARCHAR), 2, '0')) AS semana_nome,
    -- ?: nomenclatura inconsistente — usa WEEK (semana do ano), ver §9 do .md
    WEEK(d.data) AS semana_do_mes_numero,
    -- ?: 'SEM 05/03' = semana do ano + mês — formato não documentado literalmente
    CONCAT('SEM ', LPAD(CAST(WEEK(d.data) AS VARCHAR), 2, '0'), '/',
           LPAD(CAST(MONTH(d.data) AS VARCHAR), 2, '0')) AS semana_do_mes_nome,
    QUARTER(d.data) AS trimestre_numero,
    CASE QUARTER(d.data)
        WHEN 1 THEN 'T1'
        WHEN 2 THEN 'T2'
        WHEN 3 THEN 'T3'
        WHEN 4 THEN 'T4'
    END AS trimestre_nome,
    -- ?: formato '2025 - T1' — concatenação não documentada literalmente
    CONCAT(CAST(YEAR(d.data) AS VARCHAR), ' - ',
           CASE QUARTER(d.data)
               WHEN 1 THEN 'T1'
               WHEN 2 THEN 'T2'
               WHEN 3 THEN 'T3'
               WHEN 4 THEN 'T4'
           END) AS trimestre_ano_nome
FROM datas d
ORDER BY d.data
