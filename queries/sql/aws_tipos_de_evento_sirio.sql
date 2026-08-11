-- =============================================================================
-- TIPOS DE EVENTO SÍRIO (MÉTRICAS ANTES/PÓS INSCRIÇÃO)
-- Classifica os eventos (faturamento) dos beneficiários captados pelo Sírio
-- (DF 23029196 e SP 21007853) e compara consumo (valor, quantidade e
-- internações) antes vs depois da data de inscrição na APS.
-- Documentação: ..\aws_tipos_de_evento_sirio.md
-- Arquivo original: queries\Query's\AWS - Tipos de Evento Sírio.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * NroContratado IN (23029196, 21007853) — hardcoded (Sírio DF e SP)
--   * F.DtaAtendimento BETWEEN DATE '2023-06-01' AND DATE '2025-10-01' — hardcoded (revisar periodicamente)
--   * VW.Situacao = 'Ativo' — hardcoded
--   * b.APS_SIRIO IN ('SírioDF','SírioSP') — hardcoded
-- =============================================================================

WITH APS_SIRIO AS (
    SELECT DISTINCT
        NroContratado,
        UserCpf,
        DtaInscricao
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (23029196, 21007853)   -- Sírio DF e SP — hardcoded
),

-- Varre o faturamento_consolidado INTEIRO (sem filtro de data) — etapa cara
INTERNACAO_MAP AS (
    SELECT
        F.autorizacao AS Autorizacao,              -- coluna real: autorizacao (decimal) no schema prata
        CASE
            WHEN COUNT_IF(F.nroservico IN (98012053, 98980050)) > 0 THEN 'Domiciliar'  -- ? lista domiciliar (~...50000551) incompleta
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado F
    WHERE F.nroservico IN (60000023)               -- ? ~260 códigos de internação não documentados
       OR F.nrotpogsp = 11                         -- sem exclusão de 97950017 (diferente da versão geral)
    GROUP BY F.autorizacao
),

b AS (
    SELECT
        CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)) AS Matricula,
        F.autorizacao AS Autorizacao,
        CAST(F.DtaAtendimento AS DATE) AS DtAtend,
        date_format(CAST(F.DtaAtendimento AS DATE), '%Y-%m') AS AnoMes,
        CASE
            -- TODO: condições das classes não documentadas; prioridade:
            -- Consulta de Urgencia → Consulta Eletiva → TEA → Oncologia
            -- (subgrupo 3030/3035/8102/8103/8104) → Terapias Exceto TEA
            -- (NroGrpSIP=30) → PGC (códigos fixos ou NroGrpSIP=93) → Exames
            -- (20) → Odontologia (85) → MAT/MED (81/80/82/NULL) → OPME (96)
            -- → Outros
            WHEN F.nrosubgrpsip IN (3030, 3035, 8102, 8103, 8104) THEN 'Oncologia'   -- nrosubgrpsip é int no schema
            WHEN F.nrogrpsip = 30 THEN 'Terapias Exceto TEA'                          -- nrogrpsip é int no schema
            WHEN F.nrogrpsip = 93 THEN 'PGC'
            WHEN F.nrogrpsip = 20 THEN 'Exames'
            WHEN F.nrogrpsip = 85 THEN 'Odontologia'
            WHEN F.nrogrpsip IN (81, 80, 82) OR F.nrogrpsip IS NULL THEN 'MAT/MED'
            WHEN F.nrogrpsip = 96 THEN 'OPME'
            ELSE 'Outros'
        END AS TpoEvento_Base,
        CASE
            WHEN APS.NroContratado = 23029196 THEN 'SírioDF'
            WHEN APS.NroContratado = 21007853 THEN 'SírioSP'
            ELSE 'NÃO'
        END AS APS_SIRIO,
        APS.DtaInscricao,
        VW.IdadeAtual,
        VW.SglSexo,
        VW.UFResidencia,
        VW.FaixaEtaria,
        VW.FaixaRemuneracaoANS,          -- ? nome da coluna na view — aproximado
        F.CodCid1,
        F.Qtdpaga,
        F.VlrCalculado
    FROM prata.faturamento_consolidado F
    JOIN "bronze"."geap_vw_beneficiario" VW
        ON F.nroinscricao = VW.nroinscricao
       AND F.seqcliente = VW.seqcliente
    LEFT JOIN APS_SIRIO APS ON LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0') = LPAD(CAST(APS.UserCpf AS VARCHAR), 11, '0')  -- CPF normalizado (LPAD 11) — correção
    WHERE F.DtaAtendimento BETWEEN DATE '2023-06-01' AND DATE '2025-10-01'  -- hardcoded — revisar limite superior
      AND VW.Situacao = 'Ativo'                                 -- hardcoded
)

SELECT
    Matricula,
    MAX(IdadeAtual) AS IdadeAtual,
    MAX(SglSexo) AS SglSexo,
    MAX(UFResidencia) AS UFResidencia,
    MAX(FaixaEtaria) AS FaixaEtaria,
    MAX(FaixaRemuneracaoANS) AS FaixaRemuneracaoANS,
    AnoMes,
    MAX(CodCid1) AS CodCid1,
    COALESCE(IM.TpoInt, b.TpoEvento_Base) AS TpoEvento,          -- internação sobrescreve a base
    SUM(Qtdpaga) AS QtdTotal,
    SUM(VlrCalculado) AS ValorTotal,
    -- Janela "antes" espelhada: DtAtend < DtaInscricao e
    -- DtAtend >= DtaInscricao - (current_date - DtaInscricao)
    SUM(CASE WHEN b.DtAtend < b.DtaInscricao
              AND b.DtAtend >= date_add('day', -date_diff('day', b.DtaInscricao, current_date), b.DtaInscricao)
             THEN b.VlrCalculado END) AS VlrAntesInscricao_Sirio,   -- ? DtaInscricao agregada (MAX) — aproximado
    SUM(CASE WHEN b.DtAtend >= b.DtaInscricao THEN b.VlrCalculado END) AS VlrPosInscricao_Sirio,
    SUM(CASE WHEN b.DtAtend < b.DtaInscricao
              AND b.DtAtend >= date_add('day', -date_diff('day', b.DtaInscricao, current_date), b.DtaInscricao)
             THEN b.Qtdpaga END) AS QtdAntesInscricao_Sirio,
    SUM(CASE WHEN b.DtAtend >= b.DtaInscricao THEN b.Qtdpaga END) AS QtdPosInscricao_Sirio,
    COUNT(DISTINCT CASE WHEN b.DtAtend < b.DtaInscricao
                         AND b.DtAtend >= date_add('day', -date_diff('day', b.DtaInscricao, current_date), b.DtaInscricao)
                         AND COALESCE(IM.TpoInt, b.TpoEvento_Base) IN ('Hospitalar', 'Domiciliar')
                        THEN b.Autorizacao END) AS QtdInternacoesAntesInscricao_Sirio,
    COUNT(DISTINCT CASE WHEN b.DtAtend >= b.DtaInscricao
                         AND COALESCE(IM.TpoInt, b.TpoEvento_Base) IN ('Hospitalar', 'Domiciliar')
                        THEN b.Autorizacao END) AS QtdInternacoesPosInscricao_Sirio,
    date_diff('day', MAX(b.DtaInscricao), current_date) AS TmpVinculacao,   -- dias desde a inscrição
    MAX(b.APS_SIRIO) AS APS_SIRIO
FROM b
LEFT JOIN INTERNACAO_MAP IM ON b.Autorizacao = IM.Autorizacao
WHERE b.APS_SIRIO IN ('SírioDF', 'SírioSP')          -- recorte da população — hardcoded
GROUP BY Matricula, AnoMes, COALESCE(IM.TpoInt, b.TpoEvento_Base)
