-- =============================================================================
-- TOTAL DE BENEFICIÁRIOS CORPORATIVO ABERTO (POR CIDADE E PLANO)
-- Conta beneficiários da carteira ouro (ouro.carteira_beneficiario) por cidade
-- e plano, a partir da competência 202401 — sem a lógica de fallback de mês
-- (está comentada) e sem UF.
-- Documentação: ..\aws_total_beneficiario_corporativo_aberto.md
-- Arquivo original: queries\Query's\AWS - Total Beneficiário corporativo aberto.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * CB.NroStaReciprocidade = 0 — hardcoded (exclui recíprocos)
--   * CB.NroDetSitBeneficiario IN (1,2,3,4) — hardcoded (situações válidas)
--   * CB.AnoMesCarga >= 202401 — hardcoded (competência inicial)
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

WITH CTE_BASE AS (
    SELECT
        CONCAT(CAST(CB.NroInscricao AS VARCHAR), '-', CAST(CB.SeqCliente AS VARCHAR)) AS IDCliente,
        COUNT(*) AS Total,
        V.nroplano,                  -- plano vem da viw001; coluna real é 'nroplano'
        COALESCE(CB.nromunicipioresidencia, 0) AS NroCidade,  -- ouro não tem NroCidade; coluna real é 'nromunicipioresidencia'
        CB.AnoMesCarga
    FROM ouro.carteira_beneficiario CB
    -- join D038 (geap_d038_orgao_local) comentado: join morto, nenhuma coluna usada
    -- LEFT JOIN "bronze"."geap_d038_orgao_local" D038
    --     ON CB.NroUA = D038.NroOl
    LEFT JOIN (
        SELECT DISTINCT
            nroinscricao, seqcliente, nrocidade, nroplano
        FROM "bronze"."geap_viw001_cliente_informacao_geral"
    ) V ON CONCAT(CAST(CB.NroInscricao AS VARCHAR), '-', CAST(CB.SeqCliente AS VARCHAR))
          = CONCAT(CAST(V.nroinscricao AS VARCHAR), '-', CAST(V.seqcliente AS VARCHAR))
    WHERE CB.NroStaReciprocidade = 0
      AND CB.NroDetSitBeneficiario IN (1, 2, 3, 4)
      AND CB.AnoMesCarga >= 202401
    GROUP BY
        CONCAT(CAST(CB.NroInscricao AS VARCHAR), '-', CAST(CB.SeqCliente AS VARCHAR)),
        V.nroplano,
        COALESCE(CB.NroCidade, 0),
        CB.AnoMesCarga
)

-- CTEs de fallback de mês (cte_dates, CTE_FILTRADA, CTE_FINAL) — COMENTADOS no
-- original (desativados): o resultado traz todas as competências desde 202401.
-- Reativar copiando de ..\aws_total_beneficiario_por_cidade.sql se quiser só o
-- mês corrente/anterior.

SELECT DISTINCT
    IDCliente,
    AnoMesCarga,
    NroCidade,
    nroplano,
    SUM(Total) AS Total
FROM CTE_BASE
GROUP BY IDCliente, AnoMesCarga, NroCidade, nroplano
-- Sem UF (Viw001.Uf comentado) e sem nome da cidade (NmeCidade comentado) no original
