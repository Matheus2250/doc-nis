-- =============================================================================
-- ESTUDO IRON 12M (IMPACTO DA CAPTAÇÃO APS)
-- Compara a utilização de saúde dos inscritos na APS IRON antes e depois da
-- captação — valores, quantidades e internações — numa janela de 720 dias.
-- Documentação: ..\aws_estudo_iron_12m.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Competência IRON fixa '202602' no CTE APS_FLAG (atualizar por demanda)
--   * Janela de 720 dias no SELECT (discrepância com o título "12M" — confirmar)
--   * Lista ~230 serviços de diárias não documentada (INTERNACAO_MAP)
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
WITH IRS_DEDUP AS (
    SELECT
        usuario_cod,
        usuario_cpf,
        usuario_dt_captacao_aps AS DtaCaptacao,
        usuario_estratificacao_atual,
        FIRST_VALUE(usuario_cod) OVER (
            PARTITION BY usuario_cpf
            ORDER BY usuario_dt_captacao_aps DESC, usuario_cod DESC
        ) AS primeiro -- ? técnica de dedup por CPF presumida a partir do .md
    FROM "bronze"."iron_resumo_saude"
),

APS_FLAG AS (
    SELECT DISTINCT
        CAST(IE.usuario_cpf AS VARCHAR) AS cpf_aps
    FROM "bronze"."iron_enquadramento" IE
    INNER JOIN "bronze"."iron_resumo_saude" IRS2
        ON IE.usuario_cod = IRS2.usuario_cod
    WHERE IE.competencia = '202602'
      AND IE.enquadramento IN ('A','B','C','D','E')
),

IRON_AGENDA AS (
    SELECT
        usuario_cod,
        COUNT(*) AS Iron_Consulta -- iron_agendamento nao possui coluna Completed -- ? agregação de consultas concluídas presumida
    FROM "bronze"."iron_agendamento"
    GROUP BY usuario_cod
),

INTERNACAO_MAP AS (
    SELECT
        Autorizacao,
        CASE
            WHEN COUNT(CASE WHEN NroServico IN (0) -- TODO: preencher lista de ~230 codigos de diarias (nao documentada no .md) THEN 1 END) > 0
                 THEN 'Domiciliar'
            ELSE 'Hospitalar'
        END AS TpoInt -- ? regra "qualquer serviço domiciliar na autorização" presumida
    FROM prata.faturamento_consolidado
    WHERE NroServico IN (0) -- TODO: preencher lista de ~230 codigos de diarias (nao documentada no .md)
       OR NroTpoGsp = 11
    GROUP BY Autorizacao
),

CAPTACAO_DIAS AS (SELECT DISTINCT usuario_cpf, DtaCaptacao, 730 AS dias_janela -- redundante conforme .md; nunca usado
    FROM IRS_DEDUP
),

BASE AS (
    SELECT
        F.*,
        IRS.usuario_cod,
        IRS.DtaCaptacao AS DtaCaptacao,
        IRS.usuario_estratificacao_atual,
        IA.Iron_Consulta,
        CASE
            WHEN IRS.DtaCaptacao IS NULL THEN 'SEM_CAPTACAO'
            WHEN F.DtaAtendimento BETWEEN date_add('day', -720, IRS.DtaCaptacao)
                                      AND IRS.DtaCaptacao THEN 'ANTES'
            WHEN F.DtaAtendimento > IRS.DtaCaptacao
                 AND F.DtaAtendimento <= date_add('day', 720, IRS.DtaCaptacao) THEN 'POS'
            ELSE 'FORA_JANELA'
        END AS PeriodoJanela,
        -- TODO: TpoEvento_Base — taxonomia idêntica à de aws_faturamento;
        -- CASE completo de NroServico/NroGrpSIP/NroSubGrpSip não transcrito aqui
        NULL AS TpoEvento_Base
    FROM prata.faturamento_consolidado F
    INNER JOIN "bronze"."geap_vw_beneficiario" vw
        ON F.nroinscricao = vw.nroinscricao
       AND F.SeqCliente = vw.SeqCliente
    INNER JOIN CAPTACAO_DIAS CD
        ON LPAD(CAST(vw.NroCpfCliente AS VARCHAR), 11, '0') = CD.usuario_cpf
    INNER JOIN IRS_DEDUP IRS
        ON LPAD(CAST(vw.NroCpfCliente AS VARCHAR), 11, '0') = IRS.usuario_cpf
    INNER JOIN APS_FLAG AF
        ON LPAD(CAST(vw.NroCpfCliente AS VARCHAR), 11, '0') = AF.cpf_aps
    LEFT JOIN IRON_AGENDA IA
        ON IRS.usuario_cod = IA.usuario_cod
    WHERE date_diff('day', vw.DtaInscricao, IRS.DtaCaptacao) >= 365
      AND F.DtaAtendimento BETWEEN DATE '2022-01-01' AND current_date
)

SELECT
    B.idcliente,
    CONCAT(CAST(B.nroinscricao AS VARCHAR), '-', CAST(B.SeqCliente AS VARCHAR)) AS Matricula,
    MAX(B.idade) AS IdadeAtual,
    MAX(B.SglSexo) AS SglSexo,
    MAX(B.ufbeneficiario) AS UFResidencia, -- ? coluna de UF do cadastro presumida
    MAX(B.FaixaEtaria) AS FaixaEtaria,
    YEAR(B.DtaAtendimento) * 100 + MONTH(B.DtaAtendimento) AS AnoMes, -- ? formato AAAA-MM presumido
    B.DtaCaptacao,
    COALESCE(IM.TpoInt, B.TpoEvento_Base) AS TpoEvento_Base,
    -- TODO: CodCid e TpoInternacao — origem não documentada no .md
    NULL AS CodCid,
    NULL AS TpoInternacao,
    B.PeriodoJanela,
    SUM(B.qtdpaga) AS QtdTotal,
    SUM(B.vlrcalculado) AS ValorTotal,
    SUM(CASE WHEN B.PeriodoJanela = 'ANTES' THEN B.vlrcalculado END) AS VlrAntesInscricao_Iron,
    SUM(CASE WHEN B.PeriodoJanela = 'POS' THEN B.vlrcalculado END) AS VlrPosInscricao_Iron,
    SUM(CASE WHEN B.PeriodoJanela = 'ANTES' THEN B.qtdpaga END) AS QtdAntesInscricao_Iron,
    SUM(CASE WHEN B.PeriodoJanela = 'POS' THEN B.qtdpaga END) AS QtdPosInscricao_Iron,
    COUNT(DISTINCT CASE
        WHEN B.PeriodoJanela = 'ANTES' AND IM.TpoInt IN ('Hospitalar', 'Domiciliar') THEN B.autorizacao
    END) AS QtdInternacoesAntesInscricao_Iron,
    COUNT(DISTINCT CASE
        WHEN B.PeriodoJanela = 'POS' AND IM.TpoInt IN ('Hospitalar', 'Domiciliar') THEN B.autorizacao
    END) AS QtdInternacoesPosInscricao_Iron,
    MAX(B.usuario_estratificacao_atual) AS usuario_estratificacao_atual,
    MAX(B.Iron_Consulta) AS Iron_Consulta,
    LEAST(720, date_diff('day', CAST(B.DtaCaptacao AS DATE), current_date)) AS TmpVinculacao,
    'SIM' AS APS_IRON
FROM BASE B
LEFT JOIN INTERNACAO_MAP IM ON B.autorizacao = IM.Autorizacao
GROUP BY
    B.idcliente,
    B.nroinscricao,
    B.SeqCliente,
    YEAR(B.DtaAtendimento) * 100 + MONTH(B.DtaAtendimento),
    B.DtaCaptacao,
    COALESCE(IM.TpoInt, B.TpoEvento_Base),
    B.PeriodoJanela
