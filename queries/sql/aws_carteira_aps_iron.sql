-- =============================================================================
-- CARTEIRA APS IRON (SÉRIE MENSAL DE CAPTAÇÃO/ENQUADRAMENTO)
-- Monta a série mensal do total de usuários da carteira APS na plataforma
-- Iron: captação APS via iron_resumo_saude até 2024-08 (acumulado) e
-- enquadramento (A–E) via iron_enquadramento a partir de 2024-09 (mensal).
-- Documentação: ..\aws_carteira_aps_iron.md
-- Arquivo original: queries\Query's\AWS - Carteira APS IRON.txt
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * Corte hardcoded 2024-09-01 nos dois CTEs (metodologia RS → IE)
--   * enquadramento IN ('A','B','C','D','E') fixo
--   * Sem filtros de contratado/plano/UF
-- =============================================================================

WITH

-- Captação APS via resumo de saúde até 2024-08: usuários distintos por mês
base1 AS (
    SELECT
        date_trunc('month', CAST(IRS.usuario_dt_captacao_aps AS date)) AS mes,
        format_datetime(date_trunc('month', CAST(IRS.usuario_dt_captacao_aps AS date)),
                        'yyyy-MM') AS ano_mes,
        COUNT(DISTINCT IRS.usuario_cod) AS qtd_mes
    FROM "bronze"."iron_resumo_saude" IRS
    WHERE IRS.usuario_aps_captado = TRUE
      AND CAST(IRS.usuario_dt_captacao_aps AS date) < DATE '2024-09-01'
    GROUP BY 1
),

-- Acumulado mensal de captações (janela unbounded preceding)
base1_acum AS (
    SELECT
        mes,
        ano_mes,
        qtd_mes,
        SUM(qtd_mes) OVER (ORDER BY mes
                           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS acumulado
    FROM base1
),

-- Enquadramento a partir de 2024-09: usuários distintos por competência
base2 AS (
    SELECT
        date_trunc('month', CAST(date_parse(IE.competencia, '%Y%m') AS date)) AS mes,
        format_datetime(date_trunc('month', CAST(date_parse(IE.competencia, '%Y%m') AS date)),
                        'yyyy-MM') AS ano_mes,
        COUNT(DISTINCT IE.usuario_cod) AS qtd_mes
    FROM "bronze"."iron_enquadramento" IE
    WHERE IE.enquadramento IN ('A', 'B', 'C', 'D', 'E')
      AND IE.competencia IS NOT NULL
      AND CAST(date_parse(IE.competencia, '%Y%m') AS date) >= DATE '2024-09-01'
    GROUP BY 1
)

SELECT
    COALESCE(b2.ano_mes, b1.ano_mes) AS ano_mes,
    -- Total: acumulado (até 2024-08) ou contagem mensal (de 2024-09 em diante)
    COALESCE(b2.qtd_mes, b1.acumulado) AS Total
FROM base2 b2
FULL OUTER JOIN base1_acum b1 ON b2.ano_mes = b1.ano_mes
ORDER BY COALESCE(b2.mes, b1.mes)
