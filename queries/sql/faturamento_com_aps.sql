-- =============================================================================
-- FATURAMENTO COM APS (IDOSOS ≥ 60 ANOS, COM TIPO DE EVENTO)
-- Detalha o faturamento linha a linha de beneficiários com 60+ anos desde 2024,
-- classificando cada evento (tipo de evento, internação, tipo de atendimento)
-- e identificando se o beneficiário é de APS (Sírio DF/SP ou Iron).
-- Documentação: ..\faturamento_com_aps.md
-- Arquivo original documentado: queries\Query's\Faturamento com APS.txt
-- Uso: perfil do uso assistencial de idosos APS × não-APS.
--
-- PARÂMETROS:
--   * F.NroTpoGsp <> 18 (hardcoded)
--   * DATE(F.DtaAtendimento) >= DATE '2024-01-01' (hardcoded)
--   * F.idade >= 60 (hardcoded)
--   * NroContratado IN (23029196, 21007853) — Sírio DF e SP (hardcoded)
--   * IE.competencia = (SELECT MAX(competencia) ...) — dinâmico
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
-- =============================================================================

WITH INTERNACAO_MAP AS (
    SELECT
        Autorizacao,
        IdCliente,
    CASE
        WHEN MAX(CASE WHEN CAST(NroServico AS VARCHAR) IN
            -- TODO: preencher lista de códigos (não documentada integralmente)
            ('50000543', '50000551') THEN 1 ELSE 0 END) = 1 THEN 'Domiciliar'
        ELSE 'Hospitalar'
    END AS TpoInt
    FROM prata.faturamento_consolidado
    WHERE (CAST(NroServico AS VARCHAR) IN ('6', '9598', '98', '9898') -- TODO: preencher lista de códigos de internação
           OR NroTpoGsp = 11)
      AND NroServico NOT IN (97950017)
    GROUP BY Autorizacao, IdCliente
),

APS_SIRIO AS (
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
)

SELECT
    F.CidadePrestador,
    F.UFPrestador,
    CONCAT(CAST(F.NroInscricao AS VARCHAR), '-', CAST(F.SeqCliente AS VARCHAR)) AS IDCliente,
    F.idade,
    F.faixaetaria,
    F.sglsexo,
    YEAR(F.DtaAtendimento) AS Ano,
    MONTH(F.DtaAtendimento) AS Mes,
    F.NroTpoGsp,
    F.NroGsp,
    F.Autorizacao,
    F.VlrCalculado,
    F.QtdPaga,
    IM.TpoInt,
    CASE
        WHEN F.NroTpoGsp IN (17, 19) OR PS49.NroGrpSIP = 85 THEN 'ODONTOLOGIA'
        ELSE 'ASSISTENCIAL'
    END AS TpoAtendimento,
    CASE
        -- TODO: preencher listas de serviços (urgência/eletiva/TEA/PGC) — não documentadas integralmente
        WHEN CAST(F.NroServico AS VARCHAR) IN ('lista_urgencia') AND IM.Autorizacao IS NULL THEN 'Consulta de Urgência'
        WHEN CAST(F.NroServico AS VARCHAR) IN ('lista_eletiva') AND IM.Autorizacao IS NULL THEN 'Consulta Eletiva'
        WHEN CAST(F.NroServico AS VARCHAR) IN ('lista_tea_estendida_50') AND IM.Autorizacao IS NULL THEN 'TEA'
        WHEN PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) AND IM.Autorizacao IS NULL THEN 'Oncologia'
        WHEN CAST(F.NroServico AS VARCHAR) NOT IN ('lista_tea_estendida_50')
             AND PS49.NroGrpSIP = 30 AND IM.Autorizacao IS NULL THEN 'Terapias Exceto TEA'
        WHEN CAST(F.NroServico AS VARCHAR) IN ('lista_pgc') AND IM.Autorizacao IS NULL THEN 'PGC'
        WHEN CAST(F.NroServico AS VARCHAR) IN ('98303503', '97930288', '97930261', '97930300', '97930296', '97930378') THEN 'APS'
        WHEN PS49.NroGrpSIP = 20 AND IM.Autorizacao IS NULL THEN 'Exames'
        WHEN IM.Autorizacao IS NOT NULL THEN 'Internação'
        WHEN PS49.NroGrpSIP = 85 THEN 'Odontologia'
        WHEN PS49.NroGrpSIP IN (81, 80, 82) OR PS49.NroGrpSIP IS NULL THEN 'MAT/MED'
        WHEN PS49.NroGrpSIP = 96 OR PS49.NroGrpSIP IS NULL THEN 'OPME' -- OR NULL inalcançável (grupos NULL já viraram MAT/MED)
        ELSE 'Outros'
    END AS TpoEvento,
    CASE
        WHEN APS.NroContratado = 23029196 THEN 'Sírio DF'
        WHEN APS.NroContratado = 21007853 THEN 'Sírio SP'
        WHEN IRON.cpf_aps IS NOT NULL THEN 'Iron'
        ELSE 'Não'
    END AS APS,
    CASE
        WHEN APS.usercpf IS NOT NULL AND IRON.cpf_aps IS NOT NULL THEN 'Conflito'
        ELSE NULL
    END AS APS_Conflito,
    APS.DtaInscricao AS DtaInscricaoSirio,
    IRON.usuario_dt_captacao_aps AS DtaInscricaoIron,
    IRON.enquadramento
FROM prata.faturamento_consolidado F
LEFT JOIN INTERNACAO_MAP IM
    ON F.Autorizacao = IM.Autorizacao
   AND F.IdCliente = IM.IdCliente
LEFT JOIN "bronze"."geap_PS01_SERVICO" PS01
    ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_PS50_SUB_GRUPO_SIP" PS50
    ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_PS49_GRUPO_SIP" PS49
    ON PS50.NroGrpSIP = PS49.NroGrpSIP
INNER JOIN "bronze"."geap_vw_beneficiario" VW
    ON F.NroInscricao = VW.NroInscricao
   AND F.SeqCliente = VW.SeqCliente
LEFT JOIN APS_SIRIO APS
    ON VW.NroCpfCliente = APS.usercpf
LEFT JOIN APS_IRON IRON
    ON CAST(VW.NroCpfCliente AS VARCHAR) = IRON.cpf_aps
WHERE F.NroTpoGsp <> 18
  AND DATE(F.DtaAtendimento) >= DATE '2024-01-01'
  AND F.idade >= 60
