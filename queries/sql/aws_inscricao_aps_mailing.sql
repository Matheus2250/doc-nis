-- =============================================================================
-- INSCRIÇÃO EM APS PARA MAILING (SÍRIO / IRON / AMPARO)
-- Gera o mailing de beneficiários ativos inscritos em APS, identificando o
-- programa, conflitos de inscrição e dados de contato.
-- Documentação: ..\aws_inscricao_aps_mailing.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Contratados AMPARO (21102864) e SÍRIO (23029196, 21007853) hardcoded
--   * Competência IRON: MAX(competencia) dinâmico
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
WITH APS_AMPARO AS (
    SELECT DISTINCT
        CAST(UserCpf AS VARCHAR) AS cpf -- ? nome da coluna de CPF presumido
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (21102864)
),

APS_SIRIO AS (
    SELECT DISTINCT
        CAST(UserCpf AS VARCHAR) AS cpf -- ? nome da coluna de CPF presumido
    FROM "bronze"."geap_pr491_atencao_primaria_saude"
    WHERE NroContratado IN (23029196, 21007853)
),

APS_IRON AS (
    SELECT DISTINCT
        IRS2.usuario_cpf AS cpf_aps,
        IRS2.usuario_dt_captacao_aps AS DtaInscricaoIron,
        IE.enquadramento
    FROM "bronze"."iron_enquadramento" IE
    INNER JOIN "bronze"."iron_resumo_saude" IRS2
        ON IE.usuario_cod = IRS2.usuario_cod
    WHERE IE.competencia = (SELECT MAX(competencia) FROM "bronze"."iron_enquadramento")
      AND IE.enquadramento IN ('A','B','C','D','E')
)

SELECT DISTINCT
    CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)) AS Matricula,
    VW.NroCpfCliente,
    VW.NmeCliente,
    NULL AS DtaInscricaoFisica, -- placeholder: CTE do SÍRIO não possui esse dado
    I.DtaInscricaoIron,
    VW.SglSexo,
    VW.idadeatual,
    VW.DtaNascimento,
    VW.UFProprietaria,
    LOWER(COALESCE(VW.email, VW.Email2)) AS Email,
    COALESCE(VW.NroCelular1, VW.NroCelular2, VW.NroResidencial1, VW.NroResidencial2) AS Celular,
    CASE
        WHEN S.cpf IS NOT NULL THEN 'SÍRIO'
        WHEN I.cpf_aps IS NOT NULL THEN 'IRON'
        WHEN A.cpf IS NOT NULL THEN 'AMPARO'
        ELSE 'NÃO'
    END AS APS,
    CASE
        WHEN S.cpf IS NOT NULL AND I.cpf_aps IS NOT NULL THEN 'ConflitoSirio'
        WHEN A.cpf IS NOT NULL AND I.cpf_aps IS NOT NULL THEN 'ConflitoAmparo'
        ELSE 'Não'
    END AS APS_CONFLITOS
FROM "bronze"."geap_vw_beneficiario" VW
LEFT JOIN APS_SIRIO S ON CAST(VW.NroCpfCliente AS VARCHAR) = S.cpf
LEFT JOIN APS_AMPARO A ON CAST(VW.NroCpfCliente AS VARCHAR) = A.cpf
LEFT JOIN APS_IRON I ON LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0') = I.cpf_aps
WHERE VW.Situacao = 'Ativo'
  AND CASE
      WHEN S.cpf IS NOT NULL THEN 'SÍRIO'
      WHEN I.cpf_aps IS NOT NULL THEN 'IRON'
      WHEN A.cpf IS NOT NULL THEN 'AMPARO'
      ELSE 'NÃO'
  END <> 'NÃO'
