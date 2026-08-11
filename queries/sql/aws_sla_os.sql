-- =============================================================================
-- SLA DE ORDENS DE SERVIÇO (casos/OS com cálculo de prazo em dias úteis)
-- Calcula a data-limite em dias úteis (sem fins de semana e feriados) a partir da
-- data-base do prazo e compara com a data de fechamento para classificar a OS.
-- Documentação: ..\aws_sla_os.md
-- Arquivo original: queries\Query's\AWS - SLA OS.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * DtaCaso >= DATE '2023-01-01' (hardcoded no CTE QUERY)
--   * Tipos de caso 148,159,20,11,155,157,10 e 16,17,27,161 (hardcoded no CTE REGRAS)
--   * NroTpoCaso = 157 (reanálise) e NroTpoPrazo = 1 (prazo corrido) — hardcoded
--   * Sem filtro de NroContratado/NroUA — aplicar WHERE externo
-- =============================================================================

WITH FERIADOS AS (
    -- Dias não úteis materializados (fonte do calendário)
    SELECT DISTINCT CAST(dtanaoutil AS date) AS DtaNaoUtil
    FROM "bronze"."geap_ta16_dia_nao_util"
),

QUERY AS (
    -- Base com joins e parâmetros de prazo
    SELECT
        CA01.NroCaso,
        CA03.NroItem,
        CA01.DtaCaso,
        CA03.DtaPrazoReanalise,  -- ? coluna de reanálise do item (nomes não documentados no .md)
        CA01.DtaAtualizacao,     -- ? coluna de atualização (nome presumido)
        CA01.DtaFechamento,
        CA93.StaFechado,          -- geap_ca01 não possui StaFechado — coluna está em geap_ca93_situacao_caso
        CA93.NmeSitCaso AS Situacao,
        CA01.NroInscricao,
        CA01.SeqCliente,         -- ? seq do beneficiário (nomes não documentados no .md)
        D037.DesVinculo AS Vinculo,
        SS17.AbrLotacao AS Tramitacao,
        SS13.AbrUa AS UF,
        CA01.NroContratado,      -- ? coluna de contratado (nome presumido)
        CA91.NroTpoCaso,
        CA03.NroMtvAtendimentoItem,
        CA03.StaItem,             -- usado no FINAL (M.StaItem = 0)
        CASE
            WHEN CA03.NroMtvAtendimentoItem = 0 THEN CA97.NroPrazo
            ELSE CA96.NroPrazo
        END AS NroPrazo,
        CASE
            WHEN CA03.NroMtvAtendimentoItem = 0 THEN CA97.NroPrazoSecundario
            ELSE CA96.NroPrazoSecundario
        END AS NroPrazoSecundario,
        CASE
            WHEN CA03.NroMtvAtendimentoItem = 0 THEN NULL   -- geap_ca97 não possui NroTpoPrazo
            ELSE CA96.NroTpoPrazo
        END AS NroTpoPrazo,
        CASE
            WHEN CA03.NroMtvAtendimentoItem = 0 THEN NULL   -- geap_ca97 não possui StaPrazoEmHoras
            ELSE CA96.StaPrazoEmHoras
        END AS StaPrazoEmHoras,
        CASE
            WHEN CA91.NroTpoCaso = 157 THEN CA03.DtaPrazoReanalise
            ELSE CA01.DtaCaso
        END AS DataBasePrazo,
        CASE
            WHEN NIP007.NroInscricao IS NOT NULL THEN 1
            ELSE 0
        END AS StaNIP
    FROM "bronze"."geap_ca01_caso" CA01
    INNER JOIN "bronze"."geap_ca03_caso_item" CA03
        ON CA01.NroCaso = CA03.NroCaso
    INNER JOIN "bronze"."geap_ca93_situacao_caso" CA93
        ON CA01.NroSitCaso = CA93.NroSitCaso
    LEFT JOIN "bronze"."geap_ca91_tipo_caso" CA91
        ON CA03.NroTpoCaso = CA91.NroTpoCaso
    LEFT JOIN "bronze"."geap_ca97_motivo_atendimento" CA97
        ON CA91.NroTpoCaso = CA97.NroTpoCaso        -- ? chave exata não documentada no .md
       AND CA03.NroMtvAtendimento = CA97.NroMtvAtendimento
    LEFT JOIN "bronze"."geap_ca96_motivo_atendimento_item" CA96
        ON CA97.NroMtvAtendimento = CA96.NroMtvAtendimento  -- ? chave exata não documentada no .md
       AND CA03.NroMtvAtendimentoItem = CA96.NroMtvAtendimentoItem
    LEFT JOIN "bronze"."geap_d030_cliente" D030
        ON CA01.NroInscricao = D030.NroInscricao
       AND CA01.SeqCliente = D030.SeqCliente
    LEFT JOIN "bronze"."geap_d020_inscricao" D020
        ON CA01.NroInscricao = D020.NroInscricao      -- ? chave exata não documentada no .md
    LEFT JOIN "bronze"."geap_d037_vinculo" D037
        ON D037.NroVinculo = CASE
            WHEN D020.NroInsCoresponsavel IS NULL THEN D030.NroVinculo
            ELSE D020.NroVncCoresponsavel
        END
    LEFT JOIN "bronze"."geap_ss13_unidade_administrativa" SS13
        ON CA01.NroUa = SS13.NroUa                   -- ? chave exata não documentada no .md
    LEFT JOIN "bronze"."geap_ss17_lotacao" SS17
        ON CA01.NroLotacaoDestino = SS17.NroLotacao
    -- LEFT JOIN "bronze"."geap_gs11_tabela_generica" GS11 ON 1 = 1  -- join morto (canal) — removido; chave não documentada
    LEFT JOIN (
        SELECT DISTINCT NroInscricao, SeqCliente
        FROM "bronze"."geap_nip007_ans_detalhamento_nip"
    ) NIP007
        ON NIP007.NroInscricao = D030.NroInscricao
       AND NIP007.SeqCliente = D030.SeqCliente
    WHERE CAST(CA01.DtaCaso AS date) >= DATE '2023-01-01'  -- hardcoded — recorte temporal
),

AJUSTE_BASE AS (
    -- IsBaseBusiness: a data-base já é dia útil (não é fim de semana nem feriado)?
    SELECT
        Q.*,
        CASE
            WHEN day_of_week(CAST(Q.DataBasePrazo AS date)) IN (6, 7) THEN 0
            WHEN CAST(Q.DataBasePrazo AS date) IN (SELECT DtaNaoUtil FROM FERIADOS) THEN 0
            ELSE 1
        END AS IsBaseBusiness
    FROM QUERY Q
),

NEXT_BUSINESS AS (
    -- Próximo dia útil a partir de bases não úteis (janela de 14 dias);
    -- só para prazos em dias úteis (NroTpoPrazo IS NULL OR NroTpoPrazo <> 1)
    SELECT
        NroCaso,
        NroItem,
        MIN(d) AS NextBusinessDate
    FROM AJUSTE_BASE Q
    CROSS JOIN UNNEST(sequence(CAST(Q.DataBasePrazo AS date) + INTERVAL '1' day,
                               CAST(Q.DataBasePrazo AS date) + INTERVAL '14' day,
                               INTERVAL '1' day)) AS t(d)
    WHERE Q.IsBaseBusiness = 0
      AND (Q.NroTpoPrazo IS NULL OR Q.NroTpoPrazo <> 1)
      AND day_of_week(d) NOT IN (6, 7)
      AND d NOT IN (SELECT DtaNaoUtil FROM FERIADOS)
    GROUP BY NroCaso, NroItem
),

AJUSTE_INICIO AS (
    -- DataOcorrenciaUtil: data-base ajustada para dia útil quando o prazo é em dias úteis
    SELECT
        AB.*,
        CASE
            WHEN AB.NroTpoPrazo = 1 THEN CAST(AB.DataBasePrazo AS date)            -- prazo corrido
            WHEN AB.IsBaseBusiness = 1 THEN CAST(AB.DataBasePrazo AS date)         -- base já útil
            ELSE NB.NextBusinessDate
        END AS DataOcorrenciaUtil
    FROM AJUSTE_BASE AB
    LEFT JOIN NEXT_BUSINESS NB
        ON NB.NroCaso = AB.NroCaso
       AND NB.NroItem = AB.NroItem
),

REGRAS AS (
    -- DiasUteisOffset: prazo ajustado por tipo de caso / deslocamento de base
    SELECT
        AI.*,
        CASE
            WHEN AI.NroTpoCaso IN (148, 159, 20, 11, 155, 157, 10)
                 AND (AI.IsBaseBusiness = 0 OR AI.NroTpoCaso = 157)
                 THEN AI.NroPrazoSecundario - 1
            WHEN AI.NroTpoCaso IN (16, 17, 27, 161)
                 AND (AI.NroTpoPrazo IS NULL OR AI.NroTpoPrazo <> 1)
                 THEN CASE WHEN AI.NroPrazo - 1 > 0 THEN AI.NroPrazo - 1 ELSE 0 END  -- ? sinal exato do CASE não documentado
            ELSE AI.NroPrazo
        END AS DiasUteisOffset
    FROM AJUSTE_INICIO AI
),

CAL_UTIL_CAND AS (
    -- Gera dias úteis a partir de DataOcorrenciaUtil (janela offset*2 + 30 dias)
    SELECT
        R.NroCaso,
        R.NroItem,
        d AS DiaUtil,
        row_number() OVER (PARTITION BY R.NroCaso, R.NroItem ORDER BY d) AS rn
    FROM REGRAS R
    CROSS JOIN UNNEST(sequence(R.DataOcorrenciaUtil,
                               R.DataOcorrenciaUtil + INTERVAL '1' day * (R.DiasUteisOffset * 2 + 30),
                               INTERVAL '1' day)) AS t(d)
    WHERE day_of_week(d) NOT IN (6, 7)
      AND d NOT IN (SELECT DtaNaoUtil FROM FERIADOS)
),

DATA_LIMITE_UTEIS AS (
    -- Dia útil de ordem offset + 1 (o dia que cai exatamente no prazo)
    SELECT
        C.NroCaso,
        C.NroItem,
        C.DiaUtil AS DataLimiteUteis
    FROM CAL_UTIL_CAND C
    JOIN REGRAS R
        ON R.NroCaso = C.NroCaso
       AND R.NroItem = C.NroItem
    WHERE C.rn = R.DiasUteisOffset + 1  -- ? lógica do offset conforme descrito no .md
),

LIMITE AS (
    SELECT
        R.NroCaso,
        R.NroItem,
        CASE
            WHEN R.NroTpoPrazo = 1 THEN date_add('day', R.DiasUteisOffset, R.DataOcorrenciaUtil)
            ELSE DLU.DataLimiteUteis
        END AS DataLimiteDate,
        COALESCE(CAST(R.DtaFechamento AS date), current_date) AS EndDate
    FROM REGRAS R
    LEFT JOIN DATA_LIMITE_UTEIS DLU
        ON DLU.NroCaso = R.NroCaso
       AND DLU.NroItem = R.NroItem
),

FERIADOS_CONT AS (
    -- Conta feriados entre DataLimiteDate e EndDate (positivos/negativos)
    -- (lambda com subquery não é suportado no Trino — reescrito com subquery escalar)
    SELECT
        L.NroCaso,
        L.NroItem,
        COALESCE((SELECT COUNT(*)
                  FROM FERIADOS F
                  WHERE F.DtaNaoUtil BETWEEN L.DataLimiteDate AND L.EndDate), 0) AS FeriadosPositivos,
        COALESCE((SELECT COUNT(*)
                  FROM FERIADOS F
                  WHERE F.DtaNaoUtil BETWEEN L.EndDate AND L.DataLimiteDate), 0) AS FeriadosNegativos
    FROM LIMITE L
),

MEDIDAS AS (
    SELECT
        R.*,
        L.DataLimiteDate,
        L.EndDate,
        FC.FeriadosPositivos,
        FC.FeriadosNegativos,
        date_diff('day', R.DtaCaso, L.DataLimiteDate) AS DiasLimite,
        date_diff('day', R.DtaCaso, L.EndDate) AS SlaOS,
        CASE
            WHEN L.DataLimiteDate IS NULL THEN 999
            ELSE date_diff('day', L.DataLimiteDate, L.EndDate)
        END AS AtrasoBase
    FROM REGRAS R
    LEFT JOIN LIMITE L
        ON L.NroCaso = R.NroCaso
       AND L.NroItem = R.NroItem
    LEFT JOIN FERIADOS_CONT FC
        ON FC.NroCaso = R.NroCaso
       AND FC.NroItem = R.NroItem
),

FINAL AS (
    SELECT
        M.*,
        CASE
            WHEN M.AtrasoBase = 999 THEN 999
            WHEN M.DataLimiteDate <= M.EndDate THEN M.AtrasoBase - M.FeriadosPositivos
            ELSE M.AtrasoBase + M.FeriadosNegativos
        END AS Atraso,
        CASE
            WHEN M.NroTpoCaso = 157 AND M.DtaPrazoReanalise IS NULL AND M.StaItem = 0
                THEN 'Análise pendente'
            ELSE date_format(CAST(M.DataLimiteDate AS timestamp), '%d/%m/%Y')
        END AS DataLimiteFmt
    FROM MEDIDAS M
)

-- TODO: colunas derivadas finais (StatusOSGeral, StatusOS2, Parecer, Procedimento,
-- DataLimite, Matricula) dependem de expressões não documentadas no .md
SELECT
    NroCaso,
    NroItem,
    DtaCaso,
    DtaPrazoReanalise,
    DtaAtualizacao,
    DtaFechamento,
    StaFechado,
    Situacao,
    Tramitacao,
    NroInscricao,
    SeqCliente,
    Vinculo,
    DataLimiteFmt AS DataLimite,
    DiasLimite,
    SlaOS,
    Atraso,
    NroContratado,
    UF,
    StaNIP
FROM FINAL
-- Sem filtro de NroContratado/NroUA na query — aplicar WHERE externo conforme a demanda
-- ORDER BY NroCaso
