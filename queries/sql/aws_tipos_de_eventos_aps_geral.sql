-- =============================================================================
-- TIPOS DE EVENTOS APS GERAL (COM SCORES DE RISCO)
-- Classifica cada autorização (evento) de beneficiários APS — Sírio (DF/SP) e
-- IRON — por tipo de evento e calcula scores de risco individuais
-- (preventivos, cardiovascular, fragmentação, pronto-atendimento), a partir de
-- 2024-01-01.
-- Documentação: ..\aws_tipos_de_eventos_aps_geral.md
-- Arquivo original: queries\Query's\AWS - Tipos de Eventos APS Geral.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * NroContratado IN (23029196, 21007853) — Sírio (hardcoded)
--   * IE.competencia = MAX(competencia) — dinâmico (última competência)
--   * IE.enquadramento IN ('A'..'E') — hardcoded
--   * F.DtaAtendimento >= DATE '2024-01-01' — hardcoded (janela dos eventos)
--   * NroServico NOT IN (97950017) — hardcoded (exclusão de código)
--   * LIMIT 100 — hardcoded (amostra; remover para o universo completo)
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

WITH APS_SIRIO AS (
    SELECT DISTINCT
        UserCpf,                      -- ? nome da coluna de CPF — aproximado
        NroContratado,
        DtaInscricao
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (23029196, 21007853)   -- Sírio DF e SP — hardcoded
),

APS_IRON AS (
    SELECT
        IRS2.usuario_cpf AS cpf_aps,
        IRS2.usuario_dt_captacao_aps AS DtaInscricaoIron,  -- ? nome da coluna — aproximado
        IE.enquadramento
    FROM "bronze"."iron_enquadramento" IE
    JOIN "bronze"."iron_resumo_saude" IRS2
        ON IE.usuario_cod = IRS2.usuario_cod
    WHERE IE.competencia = (SELECT MAX(competencia) FROM "bronze"."iron_enquadramento")
      AND IE.enquadramento IN ('A', 'B', 'C', 'D', 'E')
),

-- Varre o faturamento_consolidado INTEIRO (sem filtro de data) — etapa de alto
-- custo (~226M linhas); restringir com DtaAtendimento se possível
INTERNACAO_MAP AS (
    SELECT
        F.autorizacao AS autorizacao,             -- faturamento_consolidado não tem NroAutorizacao; coluna real é 'autorizacao' (decimal)
        -- F.IdCliente removido do SELECT: era código morto (não participava do
        -- join no AGG) e tornava 'idcliente' ambíguo no GROUP BY do AGG
        CASE
            WHEN COUNT_IF(F.NroServico IN (98012053, 98980050)) > 0 THEN 'Domiciliar'  -- ? lista domiciliar (~...50000551) incompleta
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado F
    WHERE (F.NroServico IN (60000023) OR F.NroTpoGsp = 11)  -- ? ~300 códigos de internação não documentados
      AND F.NroServico NOT IN (97950017)                    -- exclusão de código — hardcoded
    GROUP BY F.autorizacao
),

BASE AS (
    SELECT
        F.IdCliente AS Idcliente,
        F.autorizacao AS autorizacao,             -- faturamento_consolidado não tem NroAutorizacao; coluna real é 'autorizacao'
        CAST(F.DtaAtendimento AS DATE) AS DtAtend,
        date_format(CAST(F.DtaAtendimento AS DATE), '%Y-%m') AS AnoMes,
        CASE
            -- TODO: condições das classes não documentadas; preencher conforme
            -- prioridade: Consulta de Urgencia → Consulta Eletiva → TEA →
            -- Oncologia → Terapias Exceto TEA → PGC → APS → Mamografia →
            -- Papanicolau → PSA → Colonoscopia → Hipertensao → Exames →
            -- Odontologia → MAT/MED → OPME → Outros
            -- nrosubgrpsip/nrogrpsip são INTEGER no schema real (listas sem aspas)
            WHEN F.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) THEN 'Oncologia'
            WHEN F.NroGrpSIP = 30 THEN 'Terapias Exceto TEA'
            WHEN F.NroGrpSIP = 20 THEN 'Exames'
            WHEN F.NroGrpSIP = 85 THEN 'Odontologia'
            WHEN F.NroGrpSIP IN (81, 80, 82) OR F.NroGrpSIP IS NULL THEN 'MAT/MED'
            WHEN F.NroGrpSIP = 96 THEN 'OPME'
            ELSE 'Outros'
        END AS TpoEvento_Base,
        -- Flags 0/1 por linha: janelas de 12/24 meses relativas a current_date
        -- TODO: lógica de rastreio (idade/sexo/códigos) não documentada —
        -- placeholders '...' substituídos por condição falsa (flag = 0, neutro)
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_mammo_12m,
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_mammo_24m,
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_papa_12m,
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_papa_24m,
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_psa_12m,
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_psa_24m,
        CASE WHEN regexp_like(F.CodCid1, 'I10|I11|I12|I13|E10|E11|E12|E13|E14|E78|E66|J44|J45|I50|M80|M82') THEN 1 ELSE 0 END AS fl_cid_cardio,  -- ? regex aproximada
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_eletiva,     -- ? TODO: lógica não documentada — flag zerada
        CASE WHEN 1 = 0 THEN 1 ELSE 0 END AS fl_urgencia,    -- ? TODO: lógica não documentada — flag zerada
        F.tpointernacao_fat AS TpoInt,  -- código morto: não usado no AGG
        VW.IdadeAtual,
        VW.SglSexo,
        VW.UFResidencia,
        VW.FaixaEtaria,
        F.CodCid1,
        F.Qtdpaga,
        F.VlrCalculado,
        CASE
            WHEN APS_SIRIO.UserCpf IS NOT NULL AND APS_SIRIO.NroContratado = 23029196 THEN 'Sírio DF'
            WHEN APS_SIRIO.UserCpf IS NOT NULL AND APS_SIRIO.NroContratado = 21007853 THEN 'Sírio SP'
            WHEN APS_IRON.cpf_aps IS NOT NULL THEN 'Iron'
            ELSE 'Não'
        END AS APS,
        CASE
            WHEN APS_SIRIO.UserCpf IS NOT NULL AND APS_IRON.cpf_aps IS NOT NULL THEN 'Conflito'
            ELSE NULL                                   -- ? valor padrão do flag — aproximado
        END AS APS_Conflito
    FROM prata.faturamento_consolidado F
    JOIN "bronze"."geap_vw_beneficiario" VW
        ON F.NroInscricao = VW.NroInscricao
       AND F.SeqCliente = VW.SeqCliente
    LEFT JOIN APS_SIRIO ON VW.NroCpfCliente = APS_SIRIO.UserCpf        -- ? cast VARCHAR implícito
    LEFT JOIN APS_IRON  ON CAST(VW.NroCpfCliente AS VARCHAR) = APS_IRON.cpf_aps
    WHERE F.DtaAtendimento >= DATE '2024-01-01'        -- janela dos eventos — hardcoded
),

AGG AS (
    SELECT
        b.Idcliente,
        b.autorizacao,
        b.AnoMes,
        MAX(b.IdadeAtual) AS IdadeAtual,
        MAX(b.SglSexo) AS SglSexo,
        MAX(b.UFResidencia) AS UFResidencia,
        MAX(b.FaixaEtaria) AS FaixaEtaria,
        MAX(b.CodCid1) AS CodCid1,
        MAX(b.fl_mammo_12m) AS fl_mammo_12m,   -- ? somas das flags no AGG — aproximado
        MAX(b.fl_mammo_24m) AS fl_mammo_24m,
        MAX(b.fl_papa_12m) AS fl_papa_12m,
        MAX(b.fl_papa_24m) AS fl_papa_24m,
        MAX(b.fl_psa_12m) AS fl_psa_12m,
        MAX(b.fl_psa_24m) AS fl_psa_24m,
        SUM(b.fl_cid_cardio) AS cnt_cid_cardio,
        SUM(b.fl_eletiva) AS cnt_eletiva,
        SUM(b.fl_urgencia) AS cnt_urgencia,
        COALESCE(arbitrary(im.TpoInt), MAX(b.TpoEvento_Base)) AS TpoEvento,  -- internação sobrescreve a base
        MAX(b.APS) AS APS,
        MAX(b.APS_Conflito) AS APS_Conflito,
        SUM(b.Qtdpaga) AS QtdTotal,
        SUM(b.VlrCalculado) AS ValorTotal
    FROM BASE b
    LEFT JOIN INTERNACAO_MAP im ON b.autorizacao = im.autorizacao
    GROUP BY b.Idcliente, b.autorizacao, b.AnoMes
)

SELECT
    Idcliente,
    autorizacao,
    AnoMes,
    substr(AnoMes, 1, 4) AS Ano,
    substr(AnoMes, 6, 2) AS Mes,
    IdadeAtual,
    SglSexo,
    UFResidencia,
    FaixaEtaria,
    CodCid1,
    TpoEvento AS TpoInt,                       -- ? nome/duplicidade das colunas TpoInt/TpoEvento — aproximado
    APS,
    APS_Conflito,
    Score_Preventivos,
    Score_Cardiovascular,
    Score_Fragmentado,
    Score_PA,
    COALESCE(Score_Preventivos, 0) + COALESCE(Score_Cardiovascular, 0)
        + COALESCE(Score_Fragmentado, 0) + COALESCE(Score_PA, 0) AS Score_Total,
    CAST(QtdTotal AS INTEGER) AS QtdTotal,
    CAST(ValorTotal AS INTEGER) AS ValorTotal
FROM (
    SELECT
        AGG.*,
        CASE
            WHEN fl_mammo_12m + fl_papa_12m + fl_psa_12m > 0 THEN 0    -- ? lógica do Score_Preventivos — aproximada
            WHEN fl_mammo_24m + fl_papa_24m + fl_psa_24m > 0 THEN 1
            -- ? faixas de idade/sexo conforme doc §7 (Rastreamento por idade/sexo):
            -- Mamografia F 50–69, Papanicolau F 25–64, PSA M >= 50 — conferir antes de usar
            WHEN (SglSexo = 'F' AND IdadeAtual BETWEEN 25 AND 69)
              OR (SglSexo = 'M' AND IdadeAtual >= 50) THEN 2
            ELSE NULL
        END AS Score_Preventivos,
        CASE
            WHEN cnt_cid_cardio = 0 THEN 0
            WHEN cnt_cid_cardio = 1 THEN 1
            WHEN cnt_cid_cardio = 2 THEN 2
            ELSE 3
        END AS Score_Cardiovascular,
        CASE
            WHEN cnt_eletiva <= 3 THEN 0
            WHEN cnt_eletiva IN (4, 5) THEN 1
            ELSE 2
        END AS Score_Fragmentado,
        CASE
            WHEN cnt_urgencia = 0 THEN 0
            WHEN cnt_urgencia = 2 THEN 1
            WHEN cnt_urgencia > 2 THEN 2
            ELSE NULL                              -- 1 ocorrência cai em NULL (comportamento documentado)
        END AS Score_PA
    FROM AGG
) S
ORDER BY Idcliente, AnoMes, TpoEvento
LIMIT 100                                    -- amostra — hardcoded; remover para o universo completo
