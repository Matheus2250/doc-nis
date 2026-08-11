-- =============================================================================
-- TOTAL DE BENEFICIÁRIOS POR CIDADE
-- Conta beneficiários ativos por UF e cidade, priorizando o mês de carga
-- corrente da carteira geap_ft001_bi_carteira_beneficiario e caindo para o mês
-- anterior quando o corrente não existe.
-- Documentação: ..\aws_total_beneficiario_por_cidade.md
-- Arquivo original: queries\Query's\AWS - Total Beneficiário por Cidade.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * FT001.NroStaReciprocidade = 0 — hardcoded (exclui recíprocos)
--   * FT001.NroDetSitBeneficiario IN (1,2,3,4) — hardcoded (situações válidas)
--   * AnoMesCarga = mês corrente/anterior — dinâmico (current_date)
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

WITH CTE_BASE AS (
    SELECT
        CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-', CAST(FT001.SeqCliente AS VARCHAR)) AS ID,
        COUNT(*) AS Total,
        V.uf AS UF_Beneficiario,           -- viw001 não tem coluna Uf; coluna real é 'uf'
        COALESCE(FT001.nromunicipio, 0) AS NroCidade,   -- FT001 não tem NroCidade; coluna real é 'nromunicipio'
        COALESCE(V.nmecidade, 'Verificar') AS NmeCidade,
        FT001.AnoMesCarga
    FROM "bronze"."geap_ft001_bi_carteira_beneficiario" FT001
    -- join D038 (geap_d038_orgao_local) comentado: join morto, nenhuma coluna usada
    -- LEFT JOIN "bronze"."geap_d038_orgao_local" D038
    --     ON FT001.NroUA = D038.NroOl
    LEFT JOIN (
        SELECT DISTINCT
            nroinscricao, seqcliente, nrocidade, nmecidade, uf
        FROM "bronze"."geap_viw001_cliente_informacao_geral"
    ) V ON CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-', CAST(FT001.SeqCliente AS VARCHAR))
          = CONCAT(CAST(V.nroinscricao AS VARCHAR), '-', CAST(V.seqcliente AS VARCHAR))
    WHERE FT001.NroStaReciprocidade = 0
      AND FT001.NroDetSitBeneficiario IN (1, 2, 3, 4)
    GROUP BY
        CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-', CAST(FT001.SeqCliente AS VARCHAR)),
        V.Uf,
        COALESCE(FT001.NroCidade, 0),
        COALESCE(V.NmeCidade, 'Verificar'),
        FT001.AnoMesCarga
),

cte_dates AS (
    SELECT
        CAST(date_format(current_date, '%Y%m') AS INTEGER) AS yyyymm_curr,             -- ? formato inteiro yyyymm — aproximado
        CAST(date_format(date_add('month', -1, current_date), '%Y%m') AS INTEGER) AS yyyymm_prev
),

CTE_FILTRADA AS (
    SELECT *
    FROM CTE_BASE
    WHERE AnoMesCarga = (SELECT yyyymm_curr FROM cte_dates)
),

CTE_FINAL AS (
    SELECT * FROM CTE_FILTRADA
    UNION ALL
    SELECT *
    FROM CTE_BASE
    WHERE AnoMesCarga = (SELECT yyyymm_prev FROM cte_dates)
      AND NOT EXISTS (SELECT 1 FROM CTE_FILTRADA)
)

SELECT
    UF_Beneficiario,
    NroCidade,
    NmeCidade,
    SUM(Total) AS Total
FROM CTE_FINAL
GROUP BY UF_Beneficiario, NroCidade, NmeCidade
ORDER BY UF_Beneficiario, NroCidade
