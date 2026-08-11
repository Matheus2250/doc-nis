-- =============================================================================
-- INDICADORES DE RASTREIO DE ONCOLOGIA (ONCOREDE) — MAMOGRAFIA, HPV E SANGUE OCULTO
-- Calcula indicadores de rastreio oncológico por faixa etária e janela (12m/24m)
-- para a população elegível da UA 23, comparando utilização
-- (faturamento_consolidado) contra a carteira de beneficiários.
-- Arquivo original documentado: queries\Query's\Indicadores de Rastreio Oncologia AWS.txt
-- Documentação: ..\indicadores_rastreio_oncologia_aws.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * nroua = 23 (hardcoded — UA de negócio)
--   * Janelas móveis 12m/24m a partir de current_date
--   * Listas de nroservico hardcoded (ver CTE claims)
-- =============================================================================

WITH params AS (
    SELECT
        current_date AS dt_fim,
        date_add('month', -12, current_date) AS dt_inicio_12m,
        date_add('month', -24, current_date) AS dt_inicio_24m,
        CAST(date_format(date_add('month', -24, current_date), '%Y%m') AS INT) AS anomes_carteira_ini
),

carteira AS (
    SELECT
        anomescarga,
        nroinscricao,
        seqcliente,
        nrosexo,
        nroidade,
        nroua,
        nroplano
    FROM "bronze"."geap_ft001_bi_carteira_beneficiario"
    CROSS JOIN params
    WHERE anomescarga >= params.anomes_carteira_ini
      AND NroStaReciprocidade = 0
      AND NroDetSitBeneficiario IN (1, 2, 3, 4)
      AND nroua = 23
),

claims AS (
    SELECT
        CONCAT(CAST(F.NroInscricao AS VARCHAR), '-',
               CAST(F.SeqCliente AS VARCHAR)) AS idcliente,
        F.NroInscricao,
        F.SeqCliente,
        F.DtaAtendimento,
        CASE WHEN F.nroservico IN (32080050, 40808033, 83310355) THEN 1 ELSE 0 END AS is_mamografia,  -- ? 7 códigos — exemplos
        CASE WHEN F.nroservico IN (28062213, 40314154, 40314421) THEN 1 ELSE 0 END AS is_hpv_molecular, -- 3 códigos
        CASE WHEN F.nroservico IN (28030176, 40303136, 40303250) THEN 1 ELSE 0 END AS is_sof,          -- 3 códigos
        CASE WHEN F.nroservico IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17) THEN 1 ELSE 0 END AS is_colonoscopia,  -- TODO: 17 códigos não documentados
        CASE WHEN F.nroservico IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21) THEN 1 ELSE 0 END AS is_retossig, -- TODO: 21 códigos não documentados
        CASE WHEN FALSE THEN 1 ELSE 0 END AS is_onco_consulta,        -- TODO: flags sempre 0
        CASE WHEN FALSE THEN 1 ELSE 0 END AS is_multiprof,            -- TODO: flags sempre 0
        CASE WHEN FALSE THEN 1 ELSE 0 END AS is_quimio_infusional,    -- TODO: flags sempre 0
        CASE WHEN FALSE THEN 1 ELSE 0 END AS is_biopsia,              -- TODO: flags sempre 0
        CASE WHEN FALSE THEN 1 ELSE 0 END AS is_inicio_trat_onc       -- TODO: flags sempre 0
    FROM prata.faturamento_consolidado F
    CROSS JOIN params
    WHERE CAST(F.DtaAtendimento AS DATE) BETWEEN params.dt_inicio_24m AND params.dt_fim
),

pop_elegivel AS (
    SELECT
        c.nroinscricao,
        c.seqcliente,
        CONCAT(CAST(c.nroinscricao AS VARCHAR), '-',
               CAST(c.seqcliente AS VARCHAR)) AS idcliente,
        c.nrosexo,
        c.nroidade,
        CASE
            WHEN c.nroidade BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.nroidade BETWEEN 50 AND 69 THEN '50-69'
            WHEN c.nroidade BETWEEN 70 AND 74 THEN '70-74'
            WHEN c.nroidade >= 75 THEN '75+'
            ELSE NULL
        END AS faixa_mamo_40plus,
        CASE WHEN c.nroidade BETWEEN 25 AND 60 THEN '25-60' ELSE NULL END AS faixa_hpv_25_60,
        CASE WHEN c.nroidade BETWEEN 50 AND 75 THEN '50-75' ELSE NULL END AS faixa_sof_50_75
    FROM carteira c
),

util_12m AS (
    SELECT DISTINCT idcliente, is_mamografia, is_hpv_molecular, is_sof
    FROM claims
    CROSS JOIN params
    WHERE CAST(DtaAtendimento AS DATE) BETWEEN params.dt_inicio_12m AND params.dt_fim
),

util_24m AS (
    SELECT DISTINCT idcliente, is_mamografia, is_hpv_molecular, is_sof
    FROM claims
    CROSS JOIN params
    WHERE CAST(DtaAtendimento AS DATE) BETWEEN params.dt_inicio_24m AND params.dt_fim
),

mamo_12m AS (
    SELECT
        'mammography_12m' AS indicador,
        p.faixa_mamo_40plus AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END) AS num_mamo,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_mamo,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_12m u ON u.idcliente = p.idcliente
    WHERE p.faixa_mamo_40plus IS NOT NULL
      AND p.nrosexo = 1
    GROUP BY p.faixa_mamo_40plus
),

mamo_12m_total AS (
    SELECT
        'mammography_12m' AS indicador,
        '40+' AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END) AS num_mamo,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_mamo,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_12m u ON u.idcliente = p.idcliente
    WHERE p.faixa_mamo_40plus IS NOT NULL
      AND p.nrosexo = 1
),

mamo_24m AS (
    SELECT
        'mammography_24m' AS indicador,
        p.faixa_mamo_40plus AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END) AS num_mamo,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_mamo,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_24m u ON u.idcliente = p.idcliente
    WHERE p.faixa_mamo_40plus IS NOT NULL
      AND p.nrosexo = 1
    GROUP BY p.faixa_mamo_40plus
),

mamo_24m_total AS (
    SELECT
        'mammography_24m' AS indicador,
        '40+' AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END) AS num_mamo,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_mamo,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_mamografia = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_24m u ON u.idcliente = p.idcliente
    WHERE p.faixa_mamo_40plus IS NOT NULL
      AND p.nrosexo = 1
),

hpv_12m AS (
    SELECT
        'hpv_25_60_12m' AS indicador,
        p.faixa_hpv_25_60 AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_hpv_molecular = 1 THEN u.idcliente END) AS num_hpv,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_hpv,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_hpv_molecular = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_12m u ON u.idcliente = p.idcliente
    WHERE p.faixa_hpv_25_60 IS NOT NULL
      AND p.nrosexo = 1
    GROUP BY p.faixa_hpv_25_60
),

hpv_24m AS (
    SELECT
        'hpv_25_60_24m' AS indicador,
        p.faixa_hpv_25_60 AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_hpv_molecular = 1 THEN u.idcliente END) AS num_hpv,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_hpv,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_hpv_molecular = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_24m u ON u.idcliente = p.idcliente
    WHERE p.faixa_hpv_25_60 IS NOT NULL
      AND p.nrosexo = 1
    GROUP BY p.faixa_hpv_25_60
),

sof_12m AS (
    SELECT
        'sof_50_75_12m' AS indicador,
        p.faixa_sof_50_75 AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_sof = 1 THEN u.idcliente END) AS num_sof,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_sof,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_sof = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_12m u ON u.idcliente = p.idcliente
    WHERE p.faixa_sof_50_75 IS NOT NULL
    GROUP BY p.faixa_sof_50_75
),

sof_24m AS (
    SELECT
        'sof_50_75_24m' AS indicador,
        p.faixa_sof_50_75 AS faixa_etaria,
        COUNT(DISTINCT CASE WHEN u.is_sof = 1 THEN u.idcliente END) AS num_sof,
        COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)) AS den_sof,
        100.0 * COUNT(DISTINCT CASE WHEN u.is_sof = 1 THEN u.idcliente END)
            / NULLIF(COUNT(DISTINCT CAST(p.nroinscricao AS VARCHAR) || '-' || CAST(p.seqcliente AS VARCHAR)), 0) AS percentual
    FROM pop_elegivel p
    LEFT JOIN util_24m u ON u.idcliente = p.idcliente
    WHERE p.faixa_sof_50_75 IS NOT NULL
    GROUP BY p.faixa_sof_50_75
)

SELECT * FROM mamo_12m
UNION ALL SELECT * FROM mamo_12m_total
UNION ALL SELECT * FROM mamo_24m
UNION ALL SELECT * FROM mamo_24m_total
UNION ALL SELECT * FROM hpv_12m
UNION ALL SELECT * FROM hpv_24m
UNION ALL SELECT * FROM sof_12m
UNION ALL SELECT * FROM sof_24m
