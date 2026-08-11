-- =============================================================================
-- STAGING GEPROM.GUIAS_ID — BASE DE GUIAS DE INTERNAÇÃO DOMICILIAR
-- Consolida guias quitadas (GUIA_QUITADA) e em faturamento (FATURAMENTO_OK)
-- cruzadas com as autorizações de internação em regime domiciliar (regulação
-- TISS), com hierarquia de autorizações mãe/filha/neta.
-- Arquivo documentado: ..\painel_atencao_a_saude_stg_geprom_guias_id.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: T-SQL (SQL Server legado) — hints NOLOCK e servidor remoto
-- [DE-SRV-BD11] no original; não roda no Athena.
-- OBSERVAÇÕES:
--   * UNION ALL sem deduplicação: a mesma GSP pode existir nos dois bancos
--     (estados do ciclo de vida).
--   * INNER JOIN por autorização = filtro de domínio (internação domiciliar).
-- =============================================================================

DECLARE @DTAATENDIMENTO INT = 201901   -- ? hardcoded: marco inicial (AAAAMM) das guias

;WITH ASP01 AS (  -- ? guias + itens dos dois bancos (nomes dos CTEs do original não documentados)
    -- Passo 1 — guias quitadas (BASE = 'QUITADA')
    SELECT
        FT001.NROGSP,
        FT001.NROAUTORIZACAO,
        FT001.NROCONTRATADO,
        FT001.NROUA,
        FT001.NROTPOGSP,
        FT001.NROCARTAO,
        FT001.NROINSCRICAO,
        FT001.SEQCLIENTE,
        FT001.DTABASECALCULO,
        FT001.DTAQUITADA,
        FT003.DTAATENDIMENTO,
        FT003.NROSERVICO,
        FT003.QTDSERVICO,
        FT003.VLRCALCULADO,
        FT003.VLRPARTICIPACAO,
        'QUITADA' AS BASE
    FROM GUIA_QUITADA.FT001_GUIA FT001
    INNER JOIN GUIA_QUITADA.FT003_ITEM FT003
        ON FT001.NROGSP = FT003.NROGSP
    WHERE (FT001.CODCONDICAOC IS NULL OR FT001.CODCONDICAOC <> '6')
      AND (FT001.CODUSOX IS NULL OR FT001.CODUSOX NOT IN ('G', '4'))
      AND YEAR(FT003.DTAATENDIMENTO) * 100 + MONTH(FT003.DTAATENDIMENTO) >= @DTAATENDIMENTO
    -- ? CODCONDICAOC/CODUSOX podem estar no item (FT003) em vez da guia — .md
    --   não distingue a tabela de origem dos filtros

    UNION ALL

    -- Passo 2 — guias em faturamento (BASE = 'FATURAMENTO_OK') — filtros idênticos
    SELECT
        FT001.NROGSP,
        FT001.NROAUTORIZACAO,
        FT001.NROCONTRATADO,
        FT001.NROUA,
        FT001.NROTPOGSP,
        FT001.NROCARTAO,
        FT001.NROINSCRICAO,
        FT001.SEQCLIENTE,
        FT001.DTABASECALCULO,
        FT001.DTAQUITADA,
        FT003.DTAATENDIMENTO,
        FT003.NROSERVICO,
        FT003.QTDSERVICO,
        FT003.VLRCALCULADO,
        FT003.VLRPARTICIPACAO,
        'FATURAMENTO_OK' AS BASE
    FROM FATURAMENTO_OK.FT001_GUIA FT001
    INNER JOIN FATURAMENTO_OK.FT003_ITEM FT003
        ON FT001.NROGSP = FT003.NROGSP
    WHERE (FT001.CODCONDICAOC IS NULL OR FT001.CODCONDICAOC <> '6')
      AND (FT001.CODUSOX IS NULL OR FT001.CODUSOX NOT IN ('G', '4'))
      AND YEAR(FT003.DTAATENDIMENTO) * 100 + MONTH(FT003.DTAATENDIMENTO) >= @DTAATENDIMENTO
),

RT001 AS (  -- Passo 3 — autorizações de internação domiciliar (regulação TISS)
    -- Principais: raiz da cadeia, internação (tipo 1) + regime domiciliar (3)
    SELECT
        RT.NROSENHAAUTORIZACAO,
        RT.NROSENHAAUTORIZACAOMAE,  -- NULL na raiz
        RT.NROTPOSOLICITACAO,       -- 1 = internação
        RT.NROREGIMEINTERNACAO,     -- 3 = domiciliar
        RT.NROTPOINTERNACAO,
        RT.NROUA                    AS NROUAINT,  -- UA da autorização
        RT.DTAALTA
    FROM REGULACAO_TISS.RT001_SOLICITACAO_AUTORIZACAO RT
    WHERE RT.NROSENHAAUTORIZACAOMAE IS NULL
      AND RT.NROTPOSOLICITACAO = 1
      AND RT.NROREGIMEINTERNACAO = 3

    UNION ALL

    -- ? Filhas: autorização cujo NROSENHAAUTORIZACAOMAE aponta para uma principal;
    --   herdam tipo/regime/UA/data de alta da principal (seleção exata não documentada)
    SELECT
        F.NROSENHAAUTORIZACAO,
        P.NROSENHAAUTORIZACAO,      -- senha mãe original herdada
        P.NROTPOSOLICITACAO,
        P.NROREGIMEINTERNACAO,
        P.NROTPOINTERNACAO,
        P.NROUA,
        P.DTAALTA
    FROM REGULACAO_TISS.RT001_SOLICITACAO_AUTORIZACAO F
    INNER JOIN REGULACAO_TISS.RT001_SOLICITACAO_AUTORIZACAO P
        ON P.NROSENHAAUTORIZACAO = F.NROSENHAAUTORIZACAOMAE
    WHERE P.NROSENHAAUTORIZACAOMAE IS NULL
      AND P.NROTPOSOLICITACAO = 1
      AND P.NROREGIMEINTERNACAO = 3

    UNION ALL

    -- ? Netas: segundo nível de filiação (RT001A -> RT001B), sempre herdando a
    --   senha mãe original; seleção exata não documentada
    SELECT
        N.NROSENHAAUTORIZACAO,
        P.NROSENHAAUTORIZACAO,      -- senha mãe original herdada
        P.NROTPOSOLICITACAO,
        P.NROREGIMEINTERNACAO,
        P.NROTPOINTERNACAO,
        P.NROUA,
        P.DTAALTA
    FROM REGULACAO_TISS.RT001_SOLICITACAO_AUTORIZACAO N
    INNER JOIN REGULACAO_TISS.RT001_SOLICITACAO_AUTORIZACAO F
        ON F.NROSENHAAUTORIZACAO = N.NROSENHAAUTORIZACAOMAE
    INNER JOIN REGULACAO_TISS.RT001_SOLICITACAO_AUTORIZACAO P
        ON P.NROSENHAAUTORIZACAO = F.NROSENHAAUTORIZACAOMAE
    WHERE P.NROSENHAAUTORIZACAOMAE IS NULL
      AND P.NROTPOSOLICITACAO = 1
      AND P.NROREGIMEINTERNACAO = 3
    -- Sem filtro de data neste bloco — o recorte temporal fica nas guias
)

-- Passo 4 — SELECT final: guias × autorizações domiciliares (INNER = filtro de domínio)
SELECT
    YEAR(ASP01.DTAATENDIMENTO) * 100 + MONTH(ASP01.DTAATENDIMENTO) AS ANOMESATENDIMENTO,
    ASP01.NROGSP,
    ASP01.NROAUTORIZACAO,
    ASP01.NROCONTRATADO,
    ASP01.NROUA,                     -- UA da guia
    ASP01.NROTPOGSP,
    ASP01.NROCARTAO,
    ASP01.NROINSCRICAO,
    ASP01.SEQCLIENTE,
    ASP01.DTABASECALCULO,
    ASP01.DTAQUITADA,
    ASP01.DTAATENDIMENTO,
    ASP01.NROSERVICO,
    ASP01.QTDSERVICO,
    ASP01.VLRCALCULADO,
    ASP01.VLRPARTICIPACAO,
    ASP01.BASE,                      -- 'QUITADA' / 'FATURAMENTO_OK'
    RT001.NROSENHAAUTORIZACAOMAE,    -- senha da autorização mãe (raiz da cadeia)
    RT001.NROTPOSOLICITACAO,
    RT001.NROREGIMEINTERNACAO,
    RT001.NROTPOINTERNACAO,
    RT001.NROUAINT,                  -- UA da autorização (RT001.NROUA)
    RT001.DTAALTA
FROM ASP01
INNER JOIN RT001
    ON ASP01.NROAUTORIZACAO = RT001.NROSENHAAUTORIZACAO
