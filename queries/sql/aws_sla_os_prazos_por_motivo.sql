-- =============================================================================
-- SLA DE OS — PRAZOS ABERTOS POR TIPO DE CASO / MOTIVO / MOTIVO-ITEM
-- Variante de queries\sql\aws_sla_os.sql (mesma lógica de cálculo de SLA/Atraso
-- em dias úteis) que expõe, além do prazo já mesclado usado no cálculo, os
-- valores BRUTOS de prazo definidos em cada nível (ca97 = motivo, ca96 = item),
-- para permitir enxergar o prazo configurado por NmeTpoCaso, NmeMtvAtendimento
-- e NmeMtvAtendimentoItem.
-- Documentação: ..\aws_sla_os_prazos_por_motivo.md
--
-- Criada em 2026-08-14 a pedido do usuário, a partir da query real de
-- queries\sql\aws_sla_os.sql. Schemas de bronze.geap_ca97_motivo_atendimento e
-- bronze.geap_ca96_motivo_atendimento_item conferidos via Glue Data Catalog
-- (AWS MCP) em 2026-08-14 — execução de query no Athena bloqueada por permissão
-- (AccessDeniedException em athena:StartQueryExecution) nesta sessão, não
-- validada via EXPLAIN/execução real.
--
-- DIFERENÇAS EM RELAÇÃO A aws_sla_os.sql:
--   1) CTE QUERY: adiciona NroPrazoMotivo/NroPrazoSecundarioMotivo (brutos de
--      ca97) e NroPrazoItem/NroPrazoSecundarioItem (brutos de ca96) — antes só
--      entravam no CASE mesclado NroPrazo/NroPrazoSecundario.
--   2) SELECT final: expõe esses 4 campos brutos + PrazoEmHoras/TipoPrazo
--      (rótulos legíveis de StaPrazoEmHoras/NroTpoPrazo) + PrazoAplicado/
--      PrazoSecundarioAplicado (o NroPrazo/NroPrazoSecundario mesclado que a
--      query já usava internamente no cálculo de Atraso/DataLimite).
-- =============================================================================

WITH

-- =========================
-- 0) Materializa feriados UMA única vez
-- =========================
FERIADOS AS (
    SELECT DISTINCT CAST(DtaNaoUtil AS date) AS DiaFeriado
    FROM bronze.geap_ta16_dia_nao_util
),

-- =========================
-- 1) Base com joins e parâmetros de prazo
-- =========================
QUERY AS (
    SELECT
          CA01.NroCaso
        , CA03.NroItem
        , CA01.DtaCaso
        , CA03.DtaPrazoReanalise
        , CA01.DtaAtualizacao
        , CA01.DtaFechamento
        , CA93.StaFechado
        , CA03.NroTpoCaso
        , CA91.NmeTpoCaso
        ,CA97.NroMtvAtendimento
        , CA97.NmeMtvAtendimento
        , CA03.NroMtvAtendimentoItem
        , CA96.NmeMtvAtendimentoItem
        , ss17.AbrLotacao                                    AS Tramitacao
        , CA93.NmeSitCaso                                    AS Situacao
        , CA01.NroUA
        , CA01.NroContratado
        , SS13.AbrUa                                         AS UF
        , D030.NroInscricao
        , D030.SeqCliente
        , D037.DesVinculo                                    AS Vinculo
        , CA03.StaItem
        , CA03.NroParecer
        , CA03.NroTpoProcedimento
        , CA03.NroMtvAtendimento
        , CA03.NroMtvAtendimentoItem
        , CA03.NroCanalAtendimento

        -- Prazos brutos por nível (para abrir por NmeTpoCaso/NmeMtvAtendimento/NmeMtvAtendimentoItem)
        , CA97.NroPrazo                                      AS NroPrazoMotivo
        , CA97.NroPrazoSecundario                             AS NroPrazoSecundarioMotivo
        , CA96.NroPrazo                                      AS NroPrazoItem
        , CA96.NroPrazoSecundario                             AS NroPrazoSecundarioItem

        -- Prazos (mesclado — o que a query efetivamente aplica no cálculo)
        , CASE
            WHEN COALESCE(CA03.NroMtvAtendimentoItem, 0) = 0
            THEN COALESCE(CA97.NroPrazo, 0)
            ELSE COALESCE(CA96.NroPrazo, 0)
          END AS NroPrazo
        , CASE
            WHEN COALESCE(CA03.NroMtvAtendimentoItem, 0) = 0
            THEN COALESCE(CA97.NroPrazoSecundario, 0)
            ELSE COALESCE(CA96.NroPrazoSecundario, 0)
            END AS NroPrazoSecundario
        , CA97.NroTpoCaso                                    AS NroTpoCaso97
        , CASE
               WHEN COALESCE(CA03.NroMtvAtendimentoItem, 0) = 0
               THEN NULL
               ELSE CA96.StaPrazoEmHoras
               END       AS StaPrazoEmHoras
        , CASE
                WHEN COALESCE(CA03.NroMtvAtendimentoItem, 0) = 0
                THEN NULL ELSE CA96.NroTpoPrazo
                END       AS NroTpoPrazo

        , CASE
            WHEN CA01.NroTpoCaso = 157
            THEN CA03.DtaPrazoReanalise
            ELSE CA01.DtaCaso
          END                                                AS DataBasePrazo

        , CASE
                WHEN NIP007.NroInscricao IS NOT NULL
                THEN 1
                ELSE 0
                END AS StaNIP,
                ss17a.AbrLotacao Ultima_Lotacao
    FROM bronze.geap_ca01_caso CA01
    -- Filtro de partição empurrado o mais cedo possível

    INNER JOIN bronze.geap_ca03_caso_item CA03                  ON CA01.NroCaso = CA03.NroCaso
    INNER JOIN bronze.geap_ca93_situacao_caso CA93              ON CA01.NroSitCaso = CA93.NroSitCaso
    LEFT JOIN bronze.geap_d020_inscricao D020                   ON CA01.NroInscricao = D020.NroInscricao
    LEFT JOIN bronze.geap_d030_cliente D030                     ON CA01.NroInscricao = D030.NroInscricao  AND CA01.SeqCliente   = D030.SeqCliente
    LEFT JOIN bronze.geap_d037_vinculo D037                     ON D037.NroVinculo = CASE WHEN D020.NroInsCoresponsavel IS NULL THEN D030.NroVinculo ELSE D020.NroVncCoresponsavel  END
    LEFT JOIN bronze.geap_ss13_unidade_administrativa SS13      ON CA01.NroUA = SS13.NroUA
    LEFT JOIN bronze.geap_ca91_tipo_caso CA91                   ON CA03.NroTpoCaso = CA91.NroTpoCaso
    LEFT JOIN bronze.geap_ca97_motivo_atendimento CA97          ON CA91.NroTpoCaso        = CA97.NroTpoCaso       AND CA03.NroMtvAtendimento = CA97.NroMtvAtendimento
    LEFT JOIN bronze.geap_ca96_motivo_atendimento_item CA96     ON CA97.NroMtvAtendimento     = CA96.NroMtvAtendimento    AND CA03.NroMtvAtendimentoItem = CA96.NroMtvAtendimentoItem
    LEFT JOIN bronze.geap_ss17_lotacao ss17                     ON CA01.NroLotacaoDestino = ss17.NroLotacao
    LEFT JOIN bronze.geap_gs11_tabela_generica GS11             ON NmeTabela = 'nrocanalatendimento'       AND CA03.NroCanalAtendimento = GS11.SeqTabela
    LEFT JOIN (SELECT DISTINCT NroInscricao, SeqCliente FROM bronze.geap_nip007_ans_detalhamento_nip) NIP007  ON NIP007.NroInscricao = D030.NroInscricao  AND NIP007.SeqCliente   = D030.SeqCliente
    LEFT JOIN (SELECT *, row_number () OVER (PARTITION BY nrocaso ORDER BY DtaAtualizacao DESC) ORDEM FROM bronze.geap_ca11_caso_historico) CA11 ON CA01.nrocaso = CA11.nrocaso AND  ORDEM = 1
    LEFT JOIN bronze.geap_ss17_lotacao ss17a                     ON CA11.NroLotacaoDestino = ss17a.NroLotacao
    -- ✅ Filtro de data aplicado direto na tabela principal
   -- WHERE CAST(CA01.DtaCaso AS date) >= DATE '2023-01-01' AND Ca01.nrocaso = 27732299
),

-- =========================
-- 2) Flag: a data base já é dia útil?
-- =========================
AJUSTE_BASE AS (
    SELECT
        q.*,
        CASE
            WHEN day_of_week(CAST(q.DataBasePrazo AS date)) NOT IN (6, 7)  AND F.DiaFeriado IS NULL
            THEN 1
            ELSE 0
            END AS IsBaseBusiness
    FROM QUERY q
    LEFT JOIN FERIADOS F ON F.DiaFeriado = CAST(q.DataBasePrazo AS date)
),

-- =========================
-- 3) Próximo dia útil (mantém UNNEST, mas com janela menor e filtro antecipado)
-- =========================
NEXT_BUSINESS AS (
    SELECT
        a.NroCaso,
        a.NroItem,
        MIN(d) AS NextBusinessDate
    FROM AJUSTE_BASE a
    CROSS JOIN UNNEST(
        sequence(
            CAST(a.DataBasePrazo AS date) + INTERVAL '1' day,
            CAST(a.DataBasePrazo AS date) + INTERVAL '14' day,  -- ✅ 14 dias cobrem qualquer feriado + fim de semana
            INTERVAL '1' day
        )
    ) AS t(d)
    LEFT JOIN FERIADOS H             ON H.DiaFeriado = d                           -- ✅ reutiliza CTE materializada

    WHERE

        a.DataBasePrazo IS NOT NULL
        AND (a.NroTpoPrazo IS NULL OR a.NroTpoPrazo <> 1)
        AND a.IsBaseBusiness = 0
        AND day_of_week(d) NOT IN (6, 7)
        AND H.DiaFeriado IS NULL

    GROUP BY a.NroCaso, a.NroItem
),

-- =========================
-- 4) DataOcorrenciaUtil
-- =========================
AJUSTE_INICIO AS (
    SELECT
        a.*,
        CASE
            WHEN a.DataBasePrazo IS NULL       THEN NULL
            WHEN a.NroTpoPrazo = 1             THEN CAST(a.DataBasePrazo AS date)
            WHEN a.IsBaseBusiness = 1          THEN CAST(a.DataBasePrazo AS date)
            ELSE nb.NextBusinessDate
        END AS DataOcorrenciaUtil
    FROM AJUSTE_BASE a
    LEFT JOIN NEXT_BUSINESS nb
        ON nb.NroCaso = a.NroCaso AND nb.NroItem = a.NroItem
),

-- =========================
-- 5) DiasUteisOffset
-- =========================
REGRAS AS (
    SELECT
        a.*,
        CASE
            WHEN a.DataOcorrenciaUtil IS NULL THEN NULL
            WHEN a.NroTpoCaso97 IN (148,159,20,11,155,157,10) THEN
                COALESCE(a.NroPrazoSecundario, 0)
                - CASE WHEN (a.DataOcorrenciaUtil > CAST(a.DataBasePrazo AS date)
                              OR a.NroTpoCaso97 = 157)
                       THEN 1 ELSE 0 END
            WHEN a.NroTpoCaso97 IN (16,17,27,161)
                 AND (a.StaPrazoEmHoras IS NULL OR a.StaPrazoEmHoras = 0) THEN
                CASE WHEN a.NroPrazo > 0 THEN a.NroPrazo - 1 ELSE 0 END
            ELSE
                a.NroPrazo
        END AS DiasUteisOffset
    FROM AJUSTE_INICIO a
),

-- =========================
-- 6) ✅ Calendário de dias úteis com janela controlada
--    Reduzida de 5 anos para prazo máximo real + folga
-- =========================
CAL_UTIL_CAND AS (
    SELECT
        r.NroCaso,
        r.NroItem,
        r.DiasUteisOffset,
        d,
        row_number() OVER (
            PARTITION BY r.NroCaso, r.NroItem
            ORDER BY d
        ) AS rn
    FROM REGRAS r
    CROSS JOIN UNNEST(
        sequence(
            r.DataOcorrenciaUtil,
            -- ✅ Janela proporcional: dias úteis * 1.5 para absorver fds e feriados
            r.DataOcorrenciaUtil + CAST(COALESCE(r.DiasUteisOffset, 0) * 2 + 30 AS BIGINT) * INTERVAL '1' day,
            INTERVAL '1' day
        )
    ) AS t(d)
    LEFT JOIN FERIADOS H                                         -- ✅ reutiliza CTE materializada
        ON H.DiaFeriado = d
    WHERE
        r.DataOcorrenciaUtil IS NOT NULL
        AND (r.NroTpoPrazo IS NULL OR r.NroTpoPrazo <> 1)
        AND day_of_week(d) NOT IN (6, 7)
        AND H.DiaFeriado IS NULL
),

DATA_LIMITE_UTEIS AS (
    SELECT NroCaso, NroItem, d AS DataLimiteUteis
    FROM CAL_UTIL_CAND
    WHERE rn = COALESCE(DiasUteisOffset, 0) + 1
),

-- =========================
-- 7) DataLimite + EndDate
-- =========================
LIMITE AS (
    SELECT
        r.*,
        CASE
            WHEN r.DataOcorrenciaUtil IS NULL OR r.DiasUteisOffset IS NULL THEN NULL
            WHEN r.NroTpoPrazo = 1
                THEN date_add('day', r.DiasUteisOffset, r.DataOcorrenciaUtil)
            ELSE u.DataLimiteUteis
        END AS DataLimiteDate,
        COALESCE(CAST(r.DtaFechamento AS date), current_date) AS EndDate
    FROM REGRAS r
    LEFT JOIN DATA_LIMITE_UTEIS u
        ON u.NroCaso = r.NroCaso AND u.NroItem = r.NroItem
),

-- =========================
-- 8) ✅ Feriados no intervalo — substituído por COUNT com join direto (sem range aberto)
-- =========================
FERIADOS_CONT AS (
    SELECT
        l.NroCaso,
        l.NroItem,
        COUNT(CASE WHEN l.EndDate > l.DataLimiteDate AND F.DiaFeriado IS NOT NULL THEN 1 END) AS FeriadosPos,
        COUNT(CASE WHEN l.EndDate < l.DataLimiteDate AND F.DiaFeriado IS NOT NULL THEN 1 END) AS FeriadosNeg
    FROM LIMITE l
    LEFT JOIN FERIADOS F
        ON l.DataLimiteDate IS NOT NULL
       AND (l.NroTpoPrazo IS NOT NULL AND l.NroTpoPrazo <> 1)
       AND F.DiaFeriado BETWEEN least(l.DataLimiteDate, l.EndDate)
                             AND greatest(l.DataLimiteDate, l.EndDate)
    GROUP BY l.NroCaso, l.NroItem
),

-- =========================
-- 9) Métricas
-- =========================
MEDIDAS AS (
    SELECT
        l.*,
        CASE WHEN l.DataLimiteDate IS NULL THEN NULL
             ELSE date_diff('day', CAST(l.DtaCaso AS date), l.DataLimiteDate)
        END                                                      AS DiasLimite,
        date_diff('day', CAST(l.DtaCaso AS date), l.EndDate)    AS SlaOS,
        CASE WHEN l.DataLimiteDate IS NULL THEN 999
             ELSE date_diff('day', l.DataLimiteDate, l.EndDate)
        END                                                      AS AtrasoBase,
        COALESCE(f.FeriadosPos, 0)                               AS FeriadosPos,
        COALESCE(f.FeriadosNeg, 0)                               AS FeriadosNeg
    FROM LIMITE l
    LEFT JOIN FERIADOS_CONT f
        ON f.NroCaso = l.NroCaso AND f.NroItem = l.NroItem
),

FINAL AS (
    SELECT
        m.*,
        CASE
            WHEN m.AtrasoBase = 999 THEN 999
            WHEN m.NroTpoPrazo IS NOT NULL AND m.NroTpoPrazo <> 1 AND m.AtrasoBase > 0
                THEN m.AtrasoBase - m.FeriadosPos
            WHEN m.NroTpoPrazo IS NOT NULL AND m.NroTpoPrazo <> 1 AND m.AtrasoBase < 0
                THEN m.AtrasoBase + m.FeriadosNeg
            ELSE m.AtrasoBase
        END AS Atraso,
        CASE
            WHEN m.NroTpoCaso97 = 157
             AND m.DtaPrazoReanalise IS NULL
             AND m.StaItem = 0       THEN 'Análise pendente'
            ELSE date_format(m.DataLimiteDate, '%d/%m/%Y')
        END AS DataLimiteFmt
    FROM MEDIDAS m
)

SELECT
      NroCaso
    , NroItem
    , DtaCaso
    , DtaPrazoReanalise
    , DtaAtualizacao
    , DtaFechamento
    , StaFechado
    , NmeTpoCaso
    , NmeMtvAtendimento
    , NmeMtvAtendimentoItem

    -- Prazos por NmeTpoCaso / NmeMtvAtendimento (nível motivo, tabela ca97)
    , NroPrazoMotivo
    , NroPrazoSecundarioMotivo

    -- Prazos por NmeMtvAtendimentoItem (nível item, tabela ca96)
    , NroPrazoItem
    , NroPrazoSecundarioItem
    , CASE WHEN StaPrazoEmHoras = 1 THEN 'Sim' ELSE 'Não' END       AS PrazoEmHoras
    , CASE WHEN NroTpoPrazo = 1 THEN 'Dias corridos' ELSE 'Dias úteis' END AS TipoPrazo

    -- Prazo efetivamente aplicado no cálculo (mescla motivo x item — já existia internamente)
    , NroPrazo            AS PrazoAplicado
    , NroPrazoSecundario  AS PrazoSecundarioAplicado

    , Situacao
    , Tramitacao
    , Ultima_Lotacao
    , UF
    , NroInscricao
    , SeqCliente
    , concat(CAST(NroInscricao AS varchar), '-', CAST(SeqCliente AS varchar)) AS Matricula
    , Vinculo
    , DataLimiteFmt                                              AS DataLimite
    , DiasLimite
    , CASE
        WHEN Atraso = 999 THEN ''
        WHEN Atraso > 0 THEN
            CASE WHEN StaItem = 1 AND DtaFechamento IS NOT NULL
                 THEN 'Fechado com ' || CAST(Atraso AS varchar) || ' dia(s) em atraso.'
                 ELSE CAST(Atraso AS varchar) || '  dia(s) em atraso'
            END
        WHEN Atraso < 0 THEN
            CASE WHEN StaItem = 1 AND DtaFechamento IS NOT NULL
                 THEN 'Fechado com ' || CAST(abs(Atraso) AS varchar) || '  dia(s) a vencer.'
                 ELSE CAST(abs(Atraso) AS varchar) || '  dia(s) a vencer'
            END
        ELSE
            CASE WHEN StaItem = 1 AND DtaFechamento IS NOT NULL
                 THEN 'Fechado no Prazo'
                 ELSE 'Vence hoje!'
            END
      END                                                        AS StatusOSGeral
    , CASE
        WHEN StaFechado = 1      THEN '0-Fechado'
        WHEN SlaOS <  DiasLimite THEN '1-Dentro do prazo'
        WHEN SlaOS =  DiasLimite THEN '2-Vence hoje'
        WHEN SlaOS >  DiasLimite THEN '3-Fora do prazo'
      END                                                        AS StatusOS2
    , SlaOS
    , NroContratado
    , CASE NroParecer
        WHEN 0 THEN 'Procede'
        WHEN 1 THEN 'Procede Parcialmente'
        WHEN 2 THEN 'Não Procede'
      END AS Parecer
    , CASE NroTpoProcedimento
        WHEN 0 THEN 'OPME'
        WHEN 1 THEN 'ODONTOLOGIA'
        WHEN 2 THEN 'PROCEDIMENTOS'
        WHEN 3 THEN 'PGC'
        WHEN 4 THEN 'HOME CARE'
        WHEN 5 THEN 'TRANSLADO/UTI VIDA'
        WHEN 6 THEN 'FISIOTERAPIA DOMICILIAR'
        WHEN 7 THEN 'LAUDO 34'
      END AS Procedimento
    , CASE WHEN StaNIP = 1 THEN 'Sim' ELSE 'Não' END AS StaNIP

FROM FINAL

--WHERE nrocaso = 27732299

--COUNT(*)
