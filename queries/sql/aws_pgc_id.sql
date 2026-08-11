-- =============================================================================
-- IDENTIFICAÇÃO DE CLIENTES PGC / DOMICILIAR (com flag de oncologia)
-- Lista de clientes (idcliente) com serviços PGC ou assistência domiciliar desde
-- 2025, distinguindo tipo_domiciliar (Domiciliar × PGC) e flag de oncologia.
-- Documentação: ..\aws_pgc_id.md
-- Arquivo original: queries\Query's\AWS - PGC - ID.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS (hardcoded):
--   * F.nroservico IN (17 códigos PGC/Domiciliar) — CTE PGC_ID
--   * DATE(F.dtaatendimento) BETWEEN DATE '2025-01-01' AND current_date — CTE PGC_ID
--   * NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) — flag oncologia
-- =============================================================================

WITH PGC_ID AS (
    -- Clientes com pedidos PGC/Domiciliar desde 2025
    SELECT DISTINCT
        F.nrogsp,
        F.idcliente,
        F.autorizacao,
        CASE
            WHEN F.nroservico IN (
                98012053, 98012010, 98012029, 98012169, 98012126, 98012134,
                98012118, 98012142, 98012150, 98012002, 50000543, 50000551
            ) THEN 'Domiciliar'
            ELSE 'PGC'
        END AS tipo_domiciliar
    FROM "prata"."faturamento_consolidado" F
    WHERE F.nroservico IN (
        97950238, 97950246, 97950254, 97950262, 97930172, 98012053, 98012010,
        98012029, 98012169, 98012126, 98012134, 98012118, 98012142, 98012150,
        98012002, 50000543, 50000551
    )
      AND DATE(F.dtaatendimento) BETWEEN DATE '2025-01-01' AND current_date  -- hardcoded — recorte temporal
)

SELECT DISTINCT
    F.idcliente,
    F.faixaetaria,
    F.idade,
    F.sglsexo,
    VW.nmecliente,
    VW.ufresidencia,
    PGC_ID.tipo_domiciliar,
    CASE
        WHEN PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) THEN 'Oncologia'
        ELSE NULL
    END AS oncologia
FROM PGC_ID
JOIN "prata"."faturamento_consolidado" F
    ON PGC_ID.idcliente = F.idcliente  -- JOIN por idcliente apenas — TODOS os serviços do cliente
LEFT JOIN "bronze"."geap_vw_beneficiario" VW
    ON F.nroinscricao = VW.nroinscricao
   AND F.seqcliente = VW.seqcliente
LEFT JOIN "bronze"."geap_ps01_servico" PS01
    ON F.nroservico = PS01.nroservico
-- Sem filtro de data/serviço no JOIN final (intencional — flag oncologia considera
-- qualquer serviço do cliente; custo alto)
