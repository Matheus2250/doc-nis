-- =============================================================================
-- TOTAL DE BENEFICIÁRIOS APS POR UF (SÍRIO, IRON, AMPARO)
-- Conta beneficiários ativos captados nas operadoras de APS (Sírio, IRON e
-- Amparo), por UF proprietária, com sinalização de conflitos (mesmo CPF em
-- duas operadoras).
-- Documentação: ..\aws_total_beneficiarios_aps.md
-- Arquivo original: queries\Query's\AWS - Total beneficiários APS.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * NroContratado IN (21102864) — Amparo (hardcoded)
--   * NroContratado IN (23029196, 21007853) — Sírio DF e SP (hardcoded)
--   * IE.competencia = MAX(competencia) — dinâmico (última competência)
--   * IE.enquadramento IN ('A'..'E') — hardcoded
--   * VW.Situacao = 'Ativo' e APS <> 'NÃO' — hardcoded
-- =============================================================================

WITH APS_AMPARO AS (
    SELECT DISTINCT
        CAST(UserCpf AS VARCHAR) AS cpf
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (21102864)          -- Amparo — hardcoded
),

APS_SIRIO AS (
    SELECT DISTINCT
        CAST(UserCpf AS VARCHAR) AS cpf
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (23029196, 21007853)  -- Sírio DF e SP — hardcoded
),

APS_IRON AS (
    SELECT
        IE.usuario_cod,
        IRS2.usuario_cpf AS cpf_aps,
        IRS2.usuario_dt_captacao_aps AS DtaInscricaoIron,  -- ? nome da coluna de captação — aproximado
        IE.enquadramento
    FROM "bronze"."iron_enquadramento" IE
    JOIN "bronze"."iron_resumo_saude" IRS2
        ON IE.usuario_cod = IRS2.usuario_cod
    WHERE IE.competencia = (SELECT MAX(competencia) FROM "bronze"."iron_enquadramento")
      AND IE.enquadramento IN ('A', 'B', 'C', 'D', 'E')
),

BASE AS (
    SELECT
        CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)) AS Matricula,
        VW.UFProprietaria,                 -- ? nome exato da coluna de UF na view — aproximado
        CASE
            WHEN APS_SIRIO.cpf IS NOT NULL THEN 'SÍRIO'    -- prioridade: SÍRIO > IRON > AMPARO > NÃO
            WHEN APS_IRON.cpf_aps IS NOT NULL THEN 'IRON'
            WHEN APS_AMPARO.cpf IS NOT NULL THEN 'AMPARO'
            ELSE 'NÃO'
        END AS APS,
        CASE
            WHEN APS_SIRIO.cpf IS NOT NULL AND APS_IRON.cpf_aps IS NOT NULL THEN 'ConflitoSirio'
            WHEN APS_AMPARO.cpf IS NOT NULL AND APS_IRON.cpf_aps IS NOT NULL THEN 'ConflitoAmparo'
            ELSE 'Não'
        END AS APS_CONFLITOS
    FROM "bronze"."geap_vw_beneficiario" VW
    LEFT JOIN APS_SIRIO  ON CAST(VW.NroCpfCliente AS VARCHAR) = APS_SIRIO.cpf
    LEFT JOIN APS_AMPARO ON CAST(VW.NroCpfCliente AS VARCHAR) = APS_AMPARO.cpf
    LEFT JOIN APS_IRON   ON CAST(VW.NroCpfCliente AS VARCHAR) = APS_IRON.cpf_aps
    WHERE VW.Situacao = 'Ativo'            -- carteira ativa — hardcoded
)

SELECT
    COUNT(Matricula) AS Matricula,  -- contagem de beneficiários (nome da coluna é a contagem)
    UFProprietaria,
    APS,
    APS_CONFLITOS
FROM BASE
WHERE APS <> 'NÃO'                       -- só captados — hardcoded
GROUP BY UFProprietaria, APS, APS_CONFLITOS
ORDER BY UFProprietaria, APS
