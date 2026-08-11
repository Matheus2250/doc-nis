-- =============================================================================
-- ANÁLISE IRON POR COMPETÊNCIA (perfil demográfico e utilização 12M)
-- Retrato de cada beneficiário IRON (APS) da competência: demografia, status,
-- estratificação, vinculação, agenda IRON e flags/métricas de consumo 12M.
-- Documentação: ..\analise_iron_por_competencia.md
-- Arquivo original documentado: queries\Query's\Análise IRON por competência.txt
-- Uso: perfil demográfico e de utilização de saúde dos beneficiários IRON (APS)
--      de uma competência — 1 linha por matrícula.
--
-- PARÂMETROS:
--   * IE.competencia = '202603' (hardcoded — trocar para a competência a conferir)
--   * IE.enquadramento IN ('A','B','C','D','E') (hardcoded)
--   * Janela de utilização: 12 meses móveis relativos a current_date
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

WITH BENEFICIARIO_VALIDO AS (
    SELECT
        CAST(IE.usuario_cpf AS VARCHAR) AS cpf_padrao,
        IE.usuario_cod,
        IE.competencia,
        IE.enquadramento,
        VW.*,
        ROW_NUMBER() OVER (
            PARTITION BY VW.NroCpfCliente
            ORDER BY
                CASE WHEN VW.dtacancelamento IS NULL THEN 0 ELSE 1 END,
                VW.dtacancelamento DESC,
                VW.dtainscricao DESC
        ) AS ordem,
        CASE
            WHEN VW.dtacancelamento IS NOT NULL
             AND date_diff('month', CAST(VW.dtacancelamento AS DATE), from_iso8601_date(IE.competencia || '-01')) >= 3
                THEN 'Cancelado'
            ELSE 'Ativo'
        END AS status_validacao
    FROM "bronze"."iron_enquadramento" IE
    LEFT JOIN "bronze"."geap_vw_beneficiario" VW
        ON CAST(IE.usuario_cpf AS VARCHAR) = LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0')
    WHERE IE.enquadramento IN ('A','B','C','D','E')
      AND IE.competencia = '202603'
),

BENEFICIARIO_ATIVO AS (
    SELECT * FROM BENEFICIARIO_VALIDO WHERE ordem = 1
),

IRS_DEDUP AS (
    SELECT
        usuario_cpf,
        MAX_BY(usuario_cod, usuario_dt_captacao_aps) AS usuario_cod,
        MAX_BY(usuario_estratificacao_atual, usuario_dt_captacao_aps) AS usuario_estratificacao_atual,
        MAX(usuario_dt_captacao_aps) AS usuario_dt_captacao_aps
    FROM "bronze"."iron_resumo_saude"
    GROUP BY usuario_cpf
),

IRON_AGENDA AS (
    SELECT
        usuario_cod,
        COUNT(*) AS Iron_Consulta
    FROM "bronze"."iron_agendamento"
    WHERE agendamento_status = 'Completed'
    GROUP BY usuario_cod
),

INTERNACAO AS (
    SELECT
        autorizacao,
        nrogsp,
        idcliente,
        NroServico,
        CASE
            WHEN CAST(NroServico AS VARCHAR) IN
                ('98012053', '98012010', '98012029', '98012169', '98012126', '98012134',
                 '98012118', '98012142', '98012150', '98012002', '50000543', '50000551') -- lista de 12 códigos domiciliares (doc aws_pgc_id.md)
                THEN 'Domiciliar'
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado
    WHERE NroTpoGsp = 11
      AND NroServico NOT IN (97950017)
      AND DtaAtendimento >= date_add('month', -12, current_date)
      AND DtaAtendimento < current_date
),

INTERNACAO_MAP AS (
    SELECT DISTINCT autorizacao, nrogsp, TpoInt
    FROM INTERNACAO
),

Imuno AS (
    SELECT DISTINCT autorizacao
    FROM prata.faturamento_consolidado
    WHERE NroServico IN (20104391, 20204167, 20104421, 20204175, 20104510,
                         20204230, 20104464, 20204183, 20104545, 20204256,
                         20104588, 20104480, 20104383, 20204159) -- lista de 14 códigos de imunoterapia (doc aws_classificacoes.md)
      AND DtaAtendimento >= date_add('month', -12, current_date)
      AND DtaAtendimento < current_date
),

Onco AS (
    SELECT DISTINCT autorizacao
    FROM prata.faturamento_consolidado
    WHERE NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
      AND DtaAtendimento >= date_add('month', -12, current_date)
      AND DtaAtendimento < current_date
),

FAT_BASE AS (
    SELECT
        F.*,
        IMU.autorizacao AS autorizacao_imuno,
        OC.autorizacao AS autorizacao_onco,
        CASE
            -- TODO: listas de serviços (urgência 15/eletiva 52/TEA 12/PGC 35) não
            -- documentadas — substituídas por condição neutra (IN ('') = nunca casa)
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Consulta de Urgência'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Consulta Eletiva'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'Terapias (TEA)'
            WHEN IMU.autorizacao IS NOT NULL THEN 'Imunoterapia'
            WHEN OC.autorizacao IS NOT NULL THEN 'Oncologia'
            WHEN F.NroGrpSIP = 30 AND CAST(F.NroServico AS VARCHAR) NOT IN ('') THEN 'Terapias (exceto TEA)'
            WHEN CAST(F.NroServico AS VARCHAR) IN ('') THEN 'PGC'
            WHEN F.NroServico IN (98303503, 97930288, 97930261,
                                  97930300, 97930296, 97930378) THEN 'APS' -- lista de 6 códigos APS (doc aws_classificacoes.md)
            WHEN F.NroGrpSIP = 20 THEN 'Exames'
            WHEN F.NroGrpSIP = 85 THEN 'Odontologia'
            WHEN F.NroGrpSIP IN (81, 80, 82) OR F.NroGrpSIP IS NULL THEN 'MAT/MED'
            WHEN F.NroGrpSIP = 96 THEN 'OPME'
            ELSE 'Outros'
        END AS TpoEvento_Base
    FROM prata.faturamento_consolidado F
    LEFT JOIN Imuno IMU ON F.autorizacao = IMU.autorizacao
    LEFT JOIN Onco OC ON F.autorizacao = OC.autorizacao
)

SELECT
    CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)) AS Matricula,
    B.usuario_cod,
    B.cpf_padrao,
    VW.NmeCliente,
    B.competencia,
    B.enquadramento,
    VW.IdadeAtual,
    VW.SglSexo,
    VW.UFResidencia,
    VW.FaixaEtaria,
    B.status_validacao AS status,
    MAX(VW.dtacancelamento) AS dtacancelamento, -- ? B.dtacancelamento não estava no GROUP BY no original (erro conhecido)
    MAX(CASE WHEN FAT.TpoEvento_Base = 'Oncologia' THEN 'SIM' ELSE 'NÃO' END) AS Flag_Oncologia,
    MAX(CASE WHEN IM.TpoInt = 'Domiciliar' THEN 'SIM' ELSE 'NÃO' END) AS Flag_Domiciliar,
    COUNT(DISTINCT CASE WHEN IM.TpoInt = 'Hospitalar' THEN FAT.Autorizacao END) AS Qtd_Internacoes_Hospitalares,
    SUM(CASE WHEN FAT.TpoEvento_Base = 'Consulta Eletiva' THEN FAT.Qtdpaga ELSE 0 END) AS Qtd_Consulta_Eletiva,
    SUM(CASE WHEN FAT.TpoEvento_Base = 'Consulta de Urgência' THEN FAT.Qtdpaga ELSE 0 END) AS Qtd_Consulta_Urgencia,
    IRS.usuario_estratificacao_atual,
    IA.Iron_Consulta,
    date_diff('day', IRS.usuario_dt_captacao_aps, CAST(current_date AS TIMESTAMP)) AS TmpVinculacao,
    CASE WHEN COUNT(FAT.idcliente) > 0 THEN 'SIM' ELSE 'NÃO' END AS Teve_Utilizacao_Ultimos_12_Meses
FROM BENEFICIARIO_ATIVO B
LEFT JOIN "bronze"."geap_vw_beneficiario" VW ON B.cpf_padrao = LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0')
LEFT JOIN FAT_BASE FAT
    ON FAT.idcliente = CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR))
   AND FAT.DtaAtendimento >= date_add('month', -12, current_date)
   AND FAT.DtaAtendimento < current_date
LEFT JOIN IRS_DEDUP IRS ON B.cpf_padrao = IRS.usuario_cpf
LEFT JOIN IRON_AGENDA IA ON IRS.usuario_cod = IA.usuario_cod
LEFT JOIN INTERNACAO_MAP IM ON FAT.nrogsp = IM.nrogsp
GROUP BY
    CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)),
    B.usuario_cod,
    B.cpf_padrao,
    VW.NmeCliente,
    B.competencia,
    B.enquadramento,
    VW.IdadeAtual,
    VW.SglSexo,
    VW.UFResidencia,
    VW.FaixaEtaria,
    B.status_validacao,
    IRS.usuario_estratificacao_atual,
    IA.Iron_Consulta,
    IRS.usuario_dt_captacao_aps
-- TODO: colunas não documentadas quanto à origem (ex.: demais métricas de consumo
--       12M — MAT/MED, OPME, odontologia, exames, PGC, APS, terapias, TEA)
