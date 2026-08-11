-- =============================================================================
-- TIPOS DE EVENTO IRON (MÉTRICAS ANTES/PÓS CAPTAÇÃO)
-- Classifica os eventos de beneficiários captados pela IRON (competência de
-- enquadramento 202602, enquadramento A–E) e compara quantidade e internações
-- antes vs depois da captação na APS, com status do vínculo (Ativo/Cancelado)
-- e contagem de agendamentos concluídos na plataforma.
-- Documentação: ..\aws_tipos_de_evento_iron.md
-- Arquivo original: queries\Query's\AWS - Tipos de Evento IRON.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * competencia = '202602' — hardcoded (atualizar a cada ciclo)
--   * enquadramento IN ('A'..'E') — hardcoded
--   * F.DtaAtendimento BETWEEN DATE '2025-06-01' AND current_date — hardcoded início
--   * CONCAT(NroInscricao,'-',SeqCliente) = '1109437-0' — hardcoded (beneficiário da análise)
--   * b.APS_IRON = 'SIM' — hardcoded
-- =============================================================================

WITH IRS_DEDUP AS (
    SELECT
        usuario_cpf,
        MAX_BY(usuario_cod, usuario_dt_captacao_aps) AS usuario_cod,   -- código da captação mais recente
        MAX(usuario_dt_captacao_aps) AS dt_captacao,
        MAX_BY(usuario_estratificacao_atual, usuario_dt_captacao_aps) AS usuario_estratificacao_atual  -- ? nome da coluna — aproximado
    FROM "bronze"."iron_resumo_saude"
    GROUP BY usuario_cpf
),

ENQUADRAMENTO_COMP AS (
    SELECT
        usuario_cpf,
        competencia
    FROM "bronze"."iron_enquadramento"
    WHERE competencia = '202602'                       -- hardcoded — atualizar a cada ciclo
      AND enquadramento IN ('A', 'B', 'C', 'D', 'E')
    GROUP BY usuario_cpf, competencia                  -- ? pares cpf+competência — aproximado
),

APS_FLAG AS (
    SELECT DISTINCT
        usuario_cpf AS cpf_aps
    FROM "bronze"."iron_enquadramento"
    WHERE competencia = '202602'                       -- hardcoded
      AND enquadramento IN ('A', 'B', 'C', 'D', 'E')
),

IRON_AGENDA AS (
    SELECT
        usuario_cod,
        COUNT(*) AS Iron_Consulta                      -- total histórico, sem recorte de data
    FROM "bronze"."iron_agendamento"
    WHERE agendamento_status = 'Completed'
    GROUP BY usuario_cod
),

-- Varre o faturamento_consolidado INTEIRO (sem filtro de data) — etapa cara;
-- lista curta de códigos (10) — domiciliares NÃO estão no filtro (limitação documentada)
INTERNACAO_MAP AS (
    SELECT
        F.autorizacao AS autorizacao,              -- coluna real: autorizacao (decimal) no schema prata
        F.IdCliente AS idcliente,
        CASE
            WHEN COUNT_IF(F.nroservico IN (98012053, 98980050)) > 0 THEN 'Domiciliar'  -- ? lista domiciliar incompleta
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado F
    WHERE F.nrotpogsp = 11
       OR F.nroservico IN (60000023)                 -- ? 10 códigos de internação não documentados
    GROUP BY F.autorizacao, F.IdCliente
),

b AS (
    SELECT
        F.IdCliente AS idcliente,
        CONCAT(CAST(F.NroInscricao AS VARCHAR), '-', CAST(F.SeqCliente AS VARCHAR)) AS Matricula,
        F.autorizacao AS Autorizacao,
        CAST(F.DtaAtendimento AS DATE) AS DtAtend,
        date_format(CAST(F.DtaAtendimento AS DATE), '%Y-%m') AS AnoMes,
        CASE
            -- TODO: versão IRON do CASE — TEA com lista reduzida, sem
            -- Hipertensao/Mamografia/Papanicolau/PSA/Colonoscopia; classes:
            -- urgência/eletiva/TEA/Oncologia/Terapias/PGC/APS (98303503...
            -- 97930378)/Exames/Odontologia/MAT-MED/OPME/Outros
            WHEN F.nrosubgrpsip IN (3030, 3035, 8102, 8103, 8104) THEN 'Oncologia'   -- nrosubgrpsip é int no schema
            WHEN F.nrogrpsip = 30 THEN 'Terapias'                                    -- nrogrpsip é int no schema
            WHEN F.nrogrpsip = 20 THEN 'Exames'
            WHEN F.nrogrpsip = 85 THEN 'Odontologia'
            WHEN F.nrogrpsip IN (81, 80, 82) OR F.nrogrpsip IS NULL THEN 'MAT/MED'
            WHEN F.nrogrpsip = 96 THEN 'OPME'
            ELSE 'Outros'
        END AS TpoEvento_Base,
        CASE WHEN AF.cpf_aps IS NOT NULL THEN 'SIM' ELSE 'NÃO' END AS APS_IRON,
        IRS.dt_captacao,
        IRS.usuario_estratificacao_atual,
        IRS.usuario_cod,
        IA.Iron_Consulta,                            -- projetado aqui para uso no SELECT final (correção)
        VW.IdadeAtual,
        VW.SglSexo,
        VW.UFResidencia,
        VW.FaixaEtaria,
        VW.dtacancelamento,
        F.CodCid1 AS CodCid,
        F.tpointernacao_fat AS TpoInternacao,
        F.Qtdpaga,
        F.VlrCalculado
    FROM prata.faturamento_consolidado F
    JOIN "bronze"."geap_vw_beneficiario" VW
        ON F.nroinscricao = VW.nroinscricao
       AND F.seqcliente = VW.seqcliente
    LEFT JOIN IRS_DEDUP IRS
        ON LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0') = IRS.usuario_cpf   -- CPF normalizado (LPAD)
    LEFT JOIN IRON_AGENDA IA ON IRS.usuario_cod = IA.usuario_cod
    LEFT JOIN APS_FLAG AF
        ON LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0') = AF.cpf_aps
    WHERE F.DtaAtendimento BETWEEN DATE '2025-06-01' AND current_date  -- início hardcoded + fim dinâmico
      AND CONCAT(CAST(F.NroInscricao AS VARCHAR), '-', CAST(F.SeqCliente AS VARCHAR)) = '1109437-0'  -- beneficiário fixo — hardcoded
)

SELECT
    b.idcliente,
    MAX(b.IdadeAtual) AS IdadeAtual,
    MAX(b.SglSexo) AS SglSexo,
    MAX(b.UFResidencia) AS UFResidencia,
    MAX(b.FaixaEtaria) AS FaixaEtaria,
    AnoMes,
    -- status: Cancelado se diferença em meses entre dtacancelamento e a
    -- competência 202602 é >= 3; senão Ativo (sem dtacancelamento → Ativo)
    CASE
        WHEN date_diff('month', MAX(b.dtacancelamento), from_iso8601_date('2026-02-01')) >= 3 THEN 'Cancelado'  -- ? competência 202602 como data — aproximado
        ELSE 'Ativo'
    END AS status,
    COALESCE(IM.TpoInt, b.TpoEvento_Base) AS TpoEvento_Base,   -- internação sobrescreve a base
    MAX(b.CodCid) AS CodCid,
    MAX(b.TpoInternacao) AS TpoInternacao,                     -- pode divergir do IM.TpoInt (limitação documentada)
    SUM(b.Qtdpaga) AS QtdTotal,
    SUM(b.VlrCalculado) AS ValorTotal,
    SUM(CASE WHEN b.DtAtend < b.dt_captacao THEN b.Qtdpaga END) AS QtdAntesInscricao_Iron,
    SUM(CASE WHEN b.DtAtend >= b.dt_captacao THEN b.Qtdpaga END) AS QtdPosInscricao_Iron,
    -- Internações: autorizações distintas com TpoInt IN ('Hospitalar','Domiciliar');
    -- janela "antes" espelhada (dt_captacao - (current_date - dt_captacao))
    COUNT(DISTINCT CASE WHEN b.DtAtend < b.dt_captacao
                         AND b.DtAtend >= date_add('day', -date_diff('day', b.dt_captacao, current_date), b.dt_captacao)
                         AND IM.TpoInt IN ('Hospitalar', 'Domiciliar')
                        THEN b.Autorizacao END) AS QtdInternacoesAntesInscricao_Iron,
    COUNT(DISTINCT CASE WHEN b.DtAtend >= b.dt_captacao
                         AND IM.TpoInt IN ('Hospitalar', 'Domiciliar')
                        THEN b.Autorizacao END) AS QtdInternacoesPosInscricao_Iron,
    MAX(b.usuario_estratificacao_atual) AS usuario_estratificacao_atual,
    MAX(IA.Iron_Consulta) AS Iron_Consulta,                    -- agendamentos concluídos (histórico total)
    date_diff('day', MAX(b.dt_captacao), current_date) AS TmpVinculacao,
    MAX(b.APS_IRON) AS APS_IRON
FROM b
LEFT JOIN INTERNACAO_MAP IM
    ON b.Autorizacao = IM.autorizacao
   AND b.idcliente = IM.idcliente
WHERE b.APS_IRON = 'SIM'                                       -- recorte da população — hardcoded
GROUP BY b.idcliente, AnoMes, COALESCE(IM.TpoInt, b.TpoEvento_Base)
