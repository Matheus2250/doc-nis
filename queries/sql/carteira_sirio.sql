-- =============================================================================
-- CARTEIRA SÍRIO — SÉRIE MENSAL DE CADASTRADOS NA APS
-- Acompanha a evolução mensal de beneficiários cadastrados na APS Sírio
-- (contratados DF e SP): CPFs distintos por mês de inscrição e soma acumulada
-- dos CPFs do mês anterior.
-- Documentação: ..\carteira_sirio.md
-- Arquivo original documentado: queries\Query's\Carteira Sírio.txt
-- Uso: série mensal de captação na APS Sírio.
--
-- PARÂMETROS:
--   * APS.StaSituacao = 0 (hardcoded)
--   * VW.Situacao = 'Ativo' (hardcoded)
--   * APS.NroContratado IN (23029196, 21007853) (hardcoded — Sírio DF e SP)
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- =============================================================================

WITH dados AS (
    SELECT
        format_datetime(APS.DtaInscricao, 'yyyy-MM') AS AnoMes,
        COUNT(DISTINCT APS.UserCpf) AS cpf_aps
    FROM "bronze"."geap_pr491_atencao_primaria_saude" APS
    LEFT JOIN "bronze"."geap_vw_beneficiario" VW
        ON APS.UserCpf = VW.NroCpfCliente -- ? cast sugerido no original se os tipos divergirem
    WHERE APS.StaSituacao = 0
      AND VW.Situacao = 'Ativo'
      AND APS.NroContratado IN (23029196, 21007853)
    GROUP BY format_datetime(APS.DtaInscricao, 'yyyy-MM')
),

base AS (
    SELECT
        d1.AnoMes,
        d1.cpf_aps,
        d2.cpf_aps AS cpf_aps_mes_anterior
    FROM dados d1
    LEFT JOIN dados d2
        ON d1.AnoMes = format_datetime(date_add('month', -1, from_iso8601_date(d2.AnoMes || '-01')), 'yyyy-MM')
)

SELECT
    AnoMes,
    cpf_aps,
    cpf_aps_mes_anterior,
    SUM(COALESCE(cpf_aps_mes_anterior, 0)) OVER (
        ORDER BY AnoMes
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS soma_acumulada_mes_anterior
FROM base
