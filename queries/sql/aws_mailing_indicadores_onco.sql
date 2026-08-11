-- =============================================================================
-- MAILING DE INDICADORES DE RASTREIO ONCOLÓGICO (12m/24m)
-- Base de mailing de rastreio oncológico: beneficiários ativos da UA 23 (carteira
-- dos últimos 24 meses), elegibilidade por sexo/faixa etária e realização de
-- mamografia, HPV molecular, SOF, colonoscopia e retossigmoidoscopia em 12/24 meses.
-- Documentação: ..\aws_mailing_indicadores_onco.md
-- Arquivo original: queries\Query's\AWS - Mailling indicadores onco.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS (hardcoded):
--   * c.nroua = 23; c.NroStaReciprocidade = 0; c.NroDetSitBeneficiario IN (1,2,3,4)
--   * Listas de nroservico (mamografia 7, HPV 3, SOF 3, colonoscopia 17, retossig 21)
--   * b.situacao = 'Ativo'
--   * Janelas dinâmicas de 12/24 meses via CTE params
-- =============================================================================

WITH params AS (
    SELECT
        current_date AS dt_fim,
        date_add('month', -12, current_date) AS dt_inicio_12m,
        date_add('month', -24, current_date) AS dt_inicio_24m,
        date_format(date_add('month', -24, current_date), '%Y%m') AS anomes_carteira_ini  -- ? formato yyyyMM presumido
),

carteira AS (
    -- População base: carteira da UA 23, situações 1–4, sem reciprocidade, 24 meses
    SELECT
        c.nroinscricao,
        c.seqcliente,
        c.nroinscricao AS nrocarteira,  -- ft001 não possui nrocarteira — carteira = nroinscricao
        CASE WHEN c.nrosexo = 1 THEN 'F' ELSE 'M' END AS sglsexo,  -- ft001.nrosexo — 1 = feminino (.md)
        c.nroidade AS idadeatual,  -- ft001 não possui idadeatual (uso o código da carga)
        c.nromunicipio AS ufresidencia,  -- ? UF/cidade não existem na ft001 — código IBGE do município
        c.nromunicipio AS nmecidade,     -- ? idem — mesma coluna usada para cidade
        c.anomescarga
    FROM "bronze"."geap_ft001_bi_carteira_beneficiario" c
    CROSS JOIN params p
    WHERE c.nroua = 23  -- hardcoded — UA da população-alvo
      AND c.NroStaReciprocidade = 0
      AND c.NroDetSitBeneficiario IN (1, 2, 3, 4)
      AND CAST(c.anomescarga AS INTEGER) >= CAST(p.anomes_carteira_ini AS INTEGER)  -- dinâmico (24 meses)
),

claims AS (
    -- Utilização: procedimentos de rastreio em 24 meses
    SELECT
        f.nroinscricao,
        f.seqcliente,
        f.dtaatendimento AS dt_atend,
        f.nroservico,          -- ? colunas selecionadas no original mas não usadas (mortas):
        f.nmeservico,          -- ? nmeservico, nmecontratado, ufprestador, cidadeprestador,
        f.vlrcalculado,        -- ? vlrcalculado, idade, idcliente
        f.idade,
        f.idcliente,
        CASE WHEN f.nroservico IN (32080050, 40808033, 40808041, 40808173, 83310355, 83310800, 97850306) THEN 1 ELSE 0 END AS is_mamografia,
        CASE WHEN f.nroservico IN (28062213, 40314154, 40314421) THEN 1 ELSE 0 END AS is_hpv_molecular,
        CASE WHEN f.nroservico IN (28030176, 40303136, 40303250) THEN 1 ELSE 0 END AS is_sof,
        CASE WHEN f.nroservico IN (98300001, 98300002) THEN 1 ELSE 0 END AS is_colonoscopia,   -- ? lista de 17 códigos 9830xxxx/984xxxxx incompleta
        CASE WHEN f.nroservico IN (98304380, 98400001) THEN 1 ELSE 0 END AS is_retossig        -- ? lista de 21 códigos (inclui colonoscopias altas) incompleta
    FROM "prata"."faturamento_consolidado" f
    CROSS JOIN params p
    WHERE CAST(f.dtaatendimento AS DATE) BETWEEN p.dt_inicio_24m AND p.dt_fim
),

util_12m_benef AS (
    -- Realização em 12 meses por beneficiário
    SELECT
        nroinscricao,
        seqcliente,
        MAX(is_mamografia) AS mamo_12m,
        MAX(is_hpv_molecular) AS hpv_molecular_12m,
        MAX(is_sof) AS sof_12m,
        MAX(is_colonoscopia) AS colonoscopia_12m,
        MAX(is_retossig) AS retossig_12m,
        MAX(CASE WHEN is_mamografia = 1 THEN dt_atend END) AS dt_ult_mamo_12m,
        MAX(CASE WHEN is_hpv_molecular = 1 THEN dt_atend END) AS dt_ult_hpv_12m,
        MAX(CASE WHEN is_sof = 1 THEN dt_atend END) AS dt_ult_sof_12m,
        MAX(CASE WHEN is_colonoscopia = 1 THEN dt_atend END) AS dt_ult_colono_12m,
        MAX(CASE WHEN is_retossig = 1 THEN dt_atend END) AS dt_ult_retossig_12m
    FROM claims
    CROSS JOIN params p
    WHERE CAST(dt_atend AS DATE) BETWEEN p.dt_inicio_12m AND p.dt_fim
    GROUP BY nroinscricao, seqcliente
),

util_24m_benef AS (
    -- Realização em 24 meses por beneficiário (todos os claims, que já são 24m)
    SELECT
        nroinscricao,
        seqcliente,
        MAX(is_mamografia) AS mamo_24m,
        MAX(is_hpv_molecular) AS hpv_molecular_24m,
        MAX(is_sof) AS sof_24m,
        MAX(is_colonoscopia) AS colonoscopia_24m,
        MAX(is_retossig) AS retossig_24m,
        MAX(CASE WHEN is_mamografia = 1 THEN dt_atend END) AS dt_ult_mamo_24m,
        MAX(CASE WHEN is_hpv_molecular = 1 THEN dt_atend END) AS dt_ult_hpv_24m,
        MAX(CASE WHEN is_sof = 1 THEN dt_atend END) AS dt_ult_sof_24m,
        MAX(CASE WHEN is_colonoscopia = 1 THEN dt_atend END) AS dt_ult_colono_24m,
        MAX(CASE WHEN is_retossig = 1 THEN dt_atend END) AS dt_ult_retossig_24m
    FROM claims
    GROUP BY nroinscricao, seqcliente
),

pop_elegivel AS (
    -- Carteira + faixas etárias de elegibilidade
    SELECT
        c.*,
        CASE
            WHEN c.idadeatual BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.idadeatual BETWEEN 50 AND 69 THEN '50-69'
            WHEN c.idadeatual BETWEEN 70 AND 74 THEN '70-74'
            WHEN c.idadeatual >= 75 THEN '75+'
            ELSE NULL
        END AS faixa_mamografia,     -- ? nomes das faixas não documentados no .md
        CASE WHEN c.idadeatual BETWEEN 25 AND 60 THEN 1 ELSE 0 END AS faixa_hpv,
        CASE WHEN c.idadeatual BETWEEN 50 AND 75 THEN 1 ELSE 0 END AS faixa_50_75
    FROM carteira c
)

SELECT DISTINCT
    p.nroinscricao,
    p.seqcliente,
    p.nrocarteira,
    b.situacao,
    p.sglsexo,
    p.idadeatual,
    p.ufresidencia,
    p.nmecidade,
    COALESCE(b.email, b.email2) AS email,
    COALESCE(b.nrocelular1, b.nrocelular2) AS celular,
    CASE WHEN p.sglsexo = 'F' AND p.faixa_mamografia IS NOT NULL THEN 'SIM' ELSE 'NÃO' END AS elig_mamografia,  -- sglsexo derivado de ft001.nrosexo (1 = feminino)
    CASE WHEN p.faixa_hpv = 1 THEN 'SIM' ELSE 'NÃO' END AS elig_hpv_molecular,
    CASE WHEN p.faixa_50_75 = 1 THEN 'SIM' ELSE 'NÃO' END AS elig_sof,
    CASE WHEN p.faixa_50_75 = 1 THEN 'SIM' ELSE 'NÃO' END AS elig_colonoscopia,
    CASE WHEN p.faixa_50_75 = 1 THEN 'SIM' ELSE 'NÃO' END AS elig_retossig,
    CASE WHEN u12.mamo_12m = 1 THEN 'SIM' ELSE 'NÃO' END AS mamo_12m,
    CASE WHEN u12.hpv_molecular_12m = 1 THEN 'SIM' ELSE 'NÃO' END AS hpv_molecular_12m,
    CASE WHEN u12.sof_12m = 1 THEN 'SIM' ELSE 'NÃO' END AS sof_12m,
    CASE WHEN u12.colonoscopia_12m = 1 THEN 'SIM' ELSE 'NÃO' END AS colonoscopia_12m,
    CASE WHEN u12.retossig_12m = 1 THEN 'SIM' ELSE 'NÃO' END AS retossig_12m,
    CASE WHEN u24.mamo_24m = 1 THEN 'SIM' ELSE 'NÃO' END AS mamo_24m,
    CASE WHEN u24.hpv_molecular_24m = 1 THEN 'SIM' ELSE 'NÃO' END AS hpv_molecular_24m,
    CASE WHEN u24.sof_24m = 1 THEN 'SIM' ELSE 'NÃO' END AS sof_24m,
    CASE WHEN u24.colonoscopia_24m = 1 THEN 'SIM' ELSE 'NÃO' END AS colonoscopia_24m,
    CASE WHEN u24.retossig_24m = 1 THEN 'SIM' ELSE 'NÃO' END AS retossig_24m,
    u12.dt_ult_mamo_12m, u24.dt_ult_mamo_24m,
    u12.dt_ult_hpv_12m, u24.dt_ult_hpv_24m,
    u12.dt_ult_sof_12m, u24.dt_ult_sof_24m,
    u12.dt_ult_colono_12m, u24.dt_ult_colono_24m,
    u12.dt_ult_retossig_12m, u24.dt_ult_retossig_24m
FROM pop_elegivel p
LEFT JOIN util_12m_benef u12
    ON u12.nroinscricao = p.nroinscricao
   AND u12.seqcliente = p.seqcliente
LEFT JOIN util_24m_benef u24
    ON u24.nroinscricao = p.nroinscricao
   AND u24.seqcliente = p.seqcliente
LEFT JOIN "bronze"."geap_vw_beneficiario" b
    ON p.nroinscricao = b.nroinscricao
   AND p.seqcliente = b.seqcliente
WHERE b.situacao = 'Ativo'  -- hardcoded — só beneficiários ativos no mailing
ORDER BY nroinscricao
