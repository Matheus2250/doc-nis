-- =============================================================================
-- APS — SCORE DE RISCO POR BENEFICIÁRIO/ANO
-- Calcula score de risco anual de beneficiários de APS (Sírio DF/SP e Iron) a
-- partir do faturamento desde 2024: preventivos (mamografia/papanicolau/PSA),
-- cardiovascular (CIDs), consultas eletivas/urgência e internações.
-- Documentação: ..\aps_risco.md
-- Arquivo original documentado: queries\Query's\APS - RISCO.txt
-- Uso: identificar beneficiários APS de maior risco assistencial por ano.
--
-- PARÂMETROS:
--   * NroContratado IN (23029196, 21007853) — Sírio DF e SP (hardcoded)
--   * IE.competencia = (SELECT MAX(competencia) ...) — dinâmico
--   * F.DtaAtendimento >= DATE '2024-01-01' (hardcoded)
--   * Janelas fixas 12m/24m relativas a current_date (flags preventivas)
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

WITH APS_SIRIO AS (
    SELECT DISTINCT
        usercpf,
        NroContratado,
        DtaInscricao
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (23029196, 21007853)
),

APS_IRON AS (
    SELECT
        IE.usuario_cod,
        CAST(IE.usuario_cpf AS VARCHAR) AS cpf_aps,
        IE.enquadramento,
        IRS2.usuario_dt_captacao_aps
    FROM "bronze"."iron_enquadramento" IE
    LEFT JOIN "bronze"."iron_resumo_saude" IRS2 ON IE.usuario_cod = IRS2.usuario_cod
    WHERE IE.competencia = (SELECT MAX(competencia) FROM "bronze"."iron_enquadramento")
      AND IE.enquadramento IN ('A','B','C','D','E')
),

INTERNACAO_MAP AS (
    SELECT
        autorizacao,
        Idcliente,
        CASE
            WHEN MAX(CASE WHEN CAST(NroServico AS VARCHAR) IN
                -- ? lista extensa de códigos de internação/domiciliar não documentada integralmente
                ('50000543', '50000551') THEN 1 ELSE 0 END) = 1 THEN 'Domiciliar'
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado
    WHERE (regexp_like(CAST(NroServico AS VARCHAR), '^(6|9598|98)') -- ? lista extensa de códigos de internação (prefixos 6xxxxxxx/9598xxxx/98xxxxxx, doc aps_risco.md)
           OR NroServico IN (50000543, 50000551) -- domiciliares
           OR NroTpoGsp = 11)
      AND NroServico NOT IN (97950017)
    GROUP BY autorizacao, Idcliente
),

BASE AS (
    SELECT
        F.Idcliente,
        F.Autorizacao,
        F.NroInscricao,
        F.SeqCliente,
        F.NroServico,
        F.NroTpoGsp,
        F.NroGrpSIP,
        F.CodCid1,
        F.Qtdpaga,
        F.VlrCalculado,
        F.DtaAtendimento,
        VW.IdadeAtual,
        VW.SglSexo,
        VW.UFResidencia,
        VW.FaixaEtaria,
        APS.NroContratado,
        APS.DtaInscricao AS DtaInscricaoSirio,
        IRON.cpf_aps,
        IRON.enquadramento,
        IRON.usuario_dt_captacao_aps,
        format_datetime(F.DtaAtendimento, 'yyyy-MM') AS AnoMes,
        CASE
            -- TODO: listas de serviços (urgência/eletiva/TEA/PGC/APS/mammo/PSA/
            -- colonoscopia/hipertensão) não documentadas — substituídas por
            -- condição neutra (IN ('') = nunca casa); papanicolau tem códigos reais
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Urgência'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Eletiva'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'TEA'
            WHEN F.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) THEN 'Oncologia'
            WHEN F.NroGrpSIP = 30 THEN 'Terapias'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'PGC'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'APS'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Mamografia'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('83310231', '97850314') THEN 'Papanicolau'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'PSA'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Colonoscopia'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Hipertensão'
            WHEN F.NroGrpSIP = 20 THEN 'Exames'
            WHEN F.NroGrpSIP = 85 THEN 'Odonto'
            WHEN F.NroGrpSIP IN (81, 80, 82) OR F.NroGrpSIP IS NULL THEN 'MAT/MED'
            WHEN F.NroGrpSIP = 96 THEN 'OPME'
            ELSE 'Outros'
        END AS TpoEvento_Base,
        CASE
            WHEN VW.SglSexo = 'F' AND VW.IdadeAtual BETWEEN 50 AND 69
             AND CAST(F.NroServico AS VARCHAR) IN ('') -- TODO: lista de mamografia (32080050.../97850306) não documentada — flag neutra
             AND F.DtaAtendimento >= date_add('month', -12, current_date) THEN 1 ELSE 0
        END AS fl_mammo_12m,
        CASE
            WHEN VW.SglSexo = 'F' AND VW.IdadeAtual BETWEEN 50 AND 69
             AND CAST(F.NroServico AS VARCHAR) IN ('') -- TODO: lista de mamografia não documentada — flag neutra
             AND F.DtaAtendimento >= date_add('month', -24, current_date) THEN 1 ELSE 0
        END AS fl_mammo_24m,
        CASE
            WHEN VW.SglSexo = 'F' AND VW.IdadeAtual BETWEEN 25 AND 64
             AND CAST(F.NroServico AS VARCHAR) IN ('83310231', '97850314') -- papanicolau
             AND F.DtaAtendimento >= date_add('month', -12, current_date) THEN 1 ELSE 0
        END AS fl_papa_12m,
        CASE
            WHEN VW.SglSexo = 'F' AND VW.IdadeAtual BETWEEN 25 AND 64
             AND CAST(F.NroServico AS VARCHAR) IN ('83310231', '97850314')
             AND F.DtaAtendimento >= date_add('month', -24, current_date) THEN 1 ELSE 0
        END AS fl_papa_24m,
        CASE
            WHEN VW.SglSexo = 'M' AND VW.IdadeAtual >= 50
             AND CAST(F.NroServico AS VARCHAR) IN ('') -- TODO: lista de PSA (28061624.../40712150) não documentada — flag neutra
             AND F.DtaAtendimento >= date_add('month', -12, current_date) THEN 1 ELSE 0
        END AS fl_psa_12m,
        CASE
            WHEN VW.SglSexo = 'M' AND VW.IdadeAtual >= 50
             AND CAST(F.NroServico AS VARCHAR) IN ('') -- TODO: lista de PSA não documentada — flag neutra
             AND F.DtaAtendimento >= date_add('month', -24, current_date) THEN 1 ELSE 0
        END AS fl_psa_24m,
        CASE
            WHEN regexp_like(F.CodCid1, '^(I10|I11|I12|I13|E1[0-4]|E78|E66|J44|J45|I50|M80|M82)') THEN 1 ELSE 0
        END AS fl_cid_cardio,
        CASE WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 1 ELSE 0 END AS fl_eletiva, -- TODO: lista de consultas eletivas não documentada — flag neutra
        CASE WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 1 ELSE 0 END AS fl_urgencia -- TODO: lista de consultas de urgência não documentada — flag neutra
    FROM prata.faturamento_consolidado F
    INNER JOIN "bronze"."geap_vw_beneficiario" VW
        ON F.NroInscricao = VW.NroInscricao AND F.SeqCliente = VW.SeqCliente
    LEFT JOIN APS_SIRIO APS ON VW.NroCpfCliente = APS.usercpf
    LEFT JOIN APS_IRON IRON ON CAST(VW.NroCpfCliente AS VARCHAR) = IRON.cpf_aps
    WHERE F.DtaAtendimento >= DATE '2024-01-01'
),

AGG AS (
    SELECT
        b.Idcliente,          -- prefixo b.: INTERNACAO_MAP também tem Idcliente (ambiguidade)
        b.Autorizacao,
        b.AnoMes,
        SUM(CAST(Qtdpaga AS INT)) AS Qtdpaga,
        CAST(SUM(VlrCalculado) AS INTEGER) AS VlrCalculado, -- truncamento monetário (original)
        SUM(fl_mammo_12m) AS cnt_mammo_12m,
        SUM(fl_mammo_24m) AS cnt_mammo_24m,
        SUM(fl_papa_12m) AS cnt_papa_12m,
        SUM(fl_papa_24m) AS cnt_papa_24m,
        SUM(fl_psa_12m) AS cnt_psa_12m,
        SUM(fl_psa_24m) AS cnt_psa_24m,
        SUM(fl_cid_cardio) AS cnt_cid_cardio,
        SUM(fl_eletiva) AS cnt_eletiva,
        SUM(fl_urgencia) AS cnt_urgencia,
        COALESCE(arbitrary(im.TpoInt), MAX(TpoEvento_Base)) AS TpoEvento,
        arbitrary(im.TpoInt) AS TpoInt
    FROM BASE b
    LEFT JOIN INTERNACAO_MAP im ON b.autorizacao = im.autorizacao
    GROUP BY b.Idcliente, b.Autorizacao, b.AnoMes
),

YEARLY AS (
    SELECT
        Idcliente,
        substr(AnoMes, 1, 4) AS Ano,
        SUM(Qtdpaga) AS QtdTotal,
        SUM(VlrCalculado) AS ValorTotal,
        SUM(cnt_mammo_12m) AS cnt_mammo_12m,
        SUM(cnt_mammo_24m) AS cnt_mammo_24m,
        SUM(cnt_papa_12m) AS cnt_papa_12m,
        SUM(cnt_papa_24m) AS cnt_papa_24m,
        SUM(cnt_psa_12m) AS cnt_psa_12m,
        SUM(cnt_psa_24m) AS cnt_psa_24m,
        SUM(cnt_cid_cardio) AS cnt_cid_cardio,
        SUM(cnt_eletiva) AS cnt_eletiva,
        SUM(cnt_urgencia) AS cnt_urgencia,
        COUNT(DISTINCT CASE WHEN TpoInt IS NOT NULL THEN Autorizacao END) AS AutInt_QtdAutorizacoes,
        COUNT(DISTINCT CASE WHEN TpoInt = 'Hospitalar' THEN Autorizacao END) AS AutInt_Hospitalar,
        COUNT(DISTINCT CASE WHEN TpoInt = 'Domiciliar' THEN Autorizacao END) AS AutInt_Domiciliar
    FROM AGG
    GROUP BY Idcliente, substr(AnoMes, 1, 4)
)

SELECT
    Y.Idcliente,
    MAX(B.IdadeAtual) AS IdadeAtual,
    MAX(B.SglSexo) AS SglSexo,
    MAX(B.UFResidencia) AS UFResidencia,
    MAX(B.FaixaEtaria) AS FaixaEtaria,
    Y.Ano,
    CASE
        WHEN MAX(B.NroContratado) = 23029196 THEN 'Sírio DF'
        WHEN MAX(B.NroContratado) = 21007853 THEN 'Sírio SP'
        WHEN MAX(B.cpf_aps) IS NOT NULL THEN 'Iron'
        ELSE 'Não'
    END AS APS,
    CASE
        WHEN COUNT(DISTINCT B.NroContratado) > 1 OR (MAX(B.NroContratado) IS NOT NULL AND MAX(B.cpf_aps) IS NOT NULL)
            THEN 'Conflito'
        ELSE NULL
    END AS APS_Conflito,
    CASE
        WHEN MAX(B.SglSexo) = 'F' AND MAX(B.IdadeAtual) BETWEEN 50 AND 69 THEN
            CASE
                WHEN SUM(Y.cnt_mammo_12m) > 0 THEN 0
                WHEN SUM(Y.cnt_mammo_24m) > 0 THEN 1
                ELSE 2
            END
        WHEN MAX(B.SglSexo) = 'F' AND MAX(B.IdadeAtual) BETWEEN 25 AND 64 THEN
            CASE
                WHEN SUM(Y.cnt_papa_12m) > 0 THEN 0
                WHEN SUM(Y.cnt_papa_24m) > 0 THEN 1
                ELSE 2
            END
        WHEN MAX(B.SglSexo) = 'M' AND MAX(B.IdadeAtual) >= 50 THEN
            CASE
                WHEN SUM(Y.cnt_psa_12m) > 0 THEN 0
                WHEN SUM(Y.cnt_psa_24m) > 0 THEN 1
                ELSE 2
            END
        ELSE NULL
    END AS Score_Preventivos,
    CASE
        WHEN SUM(Y.cnt_cid_cardio) = 0 THEN 0
        WHEN SUM(Y.cnt_cid_cardio) = 1 THEN 1
        WHEN SUM(Y.cnt_cid_cardio) = 2 THEN 2
        ELSE 3
    END AS Score_Cardiovascular,
    SUM(Y.cnt_eletiva) AS Consultas_Eletivas,
    SUM(Y.cnt_urgencia) AS Consultas_Urgencia,
    SUM(Y.AutInt_QtdAutorizacoes) AS AutInt_QtdAutorizacoes,
    SUM(Y.AutInt_Hospitalar) AS AutInt_Hospitalar,
    SUM(Y.AutInt_Domiciliar) AS AutInt_Domiciliar,
    COALESCE(
        CASE
            WHEN MAX(B.SglSexo) = 'F' AND MAX(B.IdadeAtual) BETWEEN 50 AND 69 THEN
                CASE WHEN SUM(Y.cnt_mammo_12m) > 0 THEN 0 WHEN SUM(Y.cnt_mammo_24m) > 0 THEN 1 ELSE 2 END
            WHEN MAX(B.SglSexo) = 'F' AND MAX(B.IdadeAtual) BETWEEN 25 AND 64 THEN
                CASE WHEN SUM(Y.cnt_papa_12m) > 0 THEN 0 WHEN SUM(Y.cnt_papa_24m) > 0 THEN 1 ELSE 2 END
            WHEN MAX(B.SglSexo) = 'M' AND MAX(B.IdadeAtual) >= 50 THEN
                CASE WHEN SUM(Y.cnt_psa_12m) > 0 THEN 0 WHEN SUM(Y.cnt_psa_24m) > 0 THEN 1 ELSE 2 END
            ELSE NULL
        END, 0)
    + COALESCE(
        CASE
            WHEN SUM(Y.cnt_cid_cardio) = 0 THEN 0
            WHEN SUM(Y.cnt_cid_cardio) = 1 THEN 1
            WHEN SUM(Y.cnt_cid_cardio) = 2 THEN 2
            ELSE 3
        END, 0)
    + COALESCE(
        CASE
            WHEN SUM(Y.cnt_eletiva) <= 3 THEN 0
            WHEN SUM(Y.cnt_eletiva) BETWEEN 4 AND 5 THEN 1
            ELSE 2
        END, 0)
    + COALESCE(
        CASE
            WHEN SUM(Y.cnt_urgencia) = 0 THEN 0
            WHEN SUM(Y.cnt_urgencia) > 2 THEN 2
            WHEN SUM(Y.cnt_urgencia) = 2 THEN 1
            ELSE NULL
        END, 0)
    AS Score_Risco,
    SUM(Y.QtdTotal) AS QtdTotal,
    SUM(Y.ValorTotal) AS ValorTotal
FROM YEARLY Y
LEFT JOIN BASE B ON Y.Idcliente = B.Idcliente
GROUP BY Y.Idcliente, Y.Ano
ORDER BY Y.Idcliente, Y.Ano
-- TODO: origem exata das flags de demografia (MAX(B.*)) e das faixas de pontuação
--       de urgência (1 → NULL → 0) deve ser conferida no original
