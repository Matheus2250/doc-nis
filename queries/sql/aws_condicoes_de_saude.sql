-- =============================================================================
-- CONDIÇÕES DE SAÚDE POR MATRÍCULA (Iron Resumo Saúde)
-- Consolida, por matrícula (beneficiário), 22 flags de condições crônicas de
-- saúde declaradas na plataforma Iron (resumo de saúde), com total de condições
-- por beneficiário — população de beneficiários ativos com primeiro inquérito
-- finalizado. União beneficiário ↔ resumo de saúde feita pelo CPF.
-- Documentação: ..\aws_condicoes_de_saude.md
-- Arquivo original: queries\Query's\AWS - Condições de Saúde.txt
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * VW.Situacao = 'Ativo' e usuario_primeiro_inq_finalizado = TRUE (hardcoded)
--   * 22 condições fixas (flags resumosaude_* = true)
--   * Sem filtros de data, contratado ou plano
--
-- ? Sufixos exatos das colunas resumosaude_* não documentados no .md;
--   assumidos a partir dos nomes das colunas de saída (validar na origem Iron).
-- =============================================================================

SELECT
    Matricula,
    SUM(Diabetes) AS Diabetes,
    SUM(Hipertensao) AS Hipertensao,
    SUM(Cardiopatia) AS Cardiopatia,
    SUM(Doenca_Respiratoria) AS Doenca_Respiratoria,
    SUM(Asma_Bronquite) AS Asma_Bronquite,
    SUM(Renal) AS Renal,
    SUM(Renal_Cronico) AS Renal_Cronico,
    SUM(Renal_Cronico_Dialise) AS Renal_Cronico_Dialise,
    SUM(Doenca_Osteomuscular) AS Doenca_Osteomuscular,
    SUM(Dislipidemia) AS Dislipidemia,
    SUM(Cancer) AS Cancer,
    SUM(Saude_Mental) AS Saude_Mental,
    SUM(Hipotireoidismo) AS Hipotireoidismo,
    SUM(Anemia_Falciforme) AS Anemia_Falciforme,
    SUM(Insuficiencia_Hepatica) AS Insuficiencia_Hepatica,
    SUM(HIV_AIDS) AS HIV_AIDS,
    SUM(Transplante) AS Transplante,
    SUM(Imunossuprimido) AS Imunossuprimido,
    SUM(Artrite) AS Artrite,
    SUM(Osteoporose) AS Osteoporose,
    SUM(Doenca_Cerebrovascular) AS Doenca_Cerebrovascular,
    SUM(Doenca_Sistema_Endocrino) AS Doenca_Sistema_Endocrino,
    -- Total_Condicoes = soma das 22 flags (0 a 22)
    SUM(Diabetes) + SUM(Hipertensao) + SUM(Cardiopatia) + SUM(Doenca_Respiratoria)
    + SUM(Asma_Bronquite) + SUM(Renal) + SUM(Renal_Cronico) + SUM(Renal_Cronico_Dialise)
    + SUM(Doenca_Osteomuscular) + SUM(Dislipidemia) + SUM(Cancer) + SUM(Saude_Mental)
    + SUM(Hipotireoidismo) + SUM(Anemia_Falciforme) + SUM(Insuficiencia_Hepatica)
    + SUM(HIV_AIDS) + SUM(Transplante) + SUM(Imunossuprimido) + SUM(Artrite)
    + SUM(Osteoporose) + SUM(Doenca_Cerebrovascular) + SUM(Doenca_Sistema_Endocrino)
        AS Total_Condicoes
FROM (
    SELECT
        CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR)) AS Matricula,
        -- Flag = 1 se ao menos um registro do usuário tiver a condição true
        MAX(CASE WHEN IRS.resumosaude_diabetes = true THEN 1 ELSE 0 END) AS Diabetes, -- ?
        MAX(CASE WHEN IRS.resumosaude_hipertensao = true THEN 1 ELSE 0 END) AS Hipertensao, -- ?
        MAX(CASE WHEN IRS.resumosaude_cardiopatia = true THEN 1 ELSE 0 END) AS Cardiopatia, -- ?
        MAX(CASE WHEN IRS.resumosaude_doenca_respiratoria = true THEN 1 ELSE 0 END) AS Doenca_Respiratoria, -- ?
        MAX(CASE WHEN IRS.resumosaude_asma_bronquite = true THEN 1 ELSE 0 END) AS Asma_Bronquite, -- ?
        MAX(CASE WHEN IRS.resumosaude_renal = true THEN 1 ELSE 0 END) AS Renal, -- ?
        MAX(CASE WHEN IRS.resumosaude_renal_cronico = true THEN 1 ELSE 0 END) AS Renal_Cronico, -- ?
        MAX(CASE WHEN IRS.resumosaude_renal_cronico_dialise = true THEN 1 ELSE 0 END) AS Renal_Cronico_Dialise, -- ?
        MAX(CASE WHEN IRS.resumosaude_doenca_osteomuscular = true THEN 1 ELSE 0 END) AS Doenca_Osteomuscular, -- ?
        MAX(CASE WHEN IRS.resumosaude_dislipidemia = true THEN 1 ELSE 0 END) AS Dislipidemia, -- ?
        MAX(CASE WHEN IRS.resumosaude_cancer = true THEN 1 ELSE 0 END) AS Cancer, -- ?
        MAX(CASE WHEN IRS.resumosaude_saude_mental = true THEN 1 ELSE 0 END) AS Saude_Mental, -- ?
        MAX(CASE WHEN IRS.resumosaude_hipotireoidismo = true THEN 1 ELSE 0 END) AS Hipotireoidismo, -- ?
        MAX(CASE WHEN IRS.resumosaude_anemia_falciforme = true THEN 1 ELSE 0 END) AS Anemia_Falciforme, -- ?
        MAX(CASE WHEN IRS.resumosaude_insuficiencia_hepatica = true THEN 1 ELSE 0 END) AS Insuficiencia_Hepatica, -- ?
        MAX(CASE WHEN IRS.resumosaude_hiv_aids = true THEN 1 ELSE 0 END) AS HIV_AIDS, -- ?
        MAX(CASE WHEN IRS.resumosaude_transplante = true THEN 1 ELSE 0 END) AS Transplante, -- ?
        MAX(CASE WHEN IRS.resumosaude_imunossuprimido = true THEN 1 ELSE 0 END) AS Imunossuprimido, -- ?
        MAX(CASE WHEN IRS.resumosaude_artrite = true THEN 1 ELSE 0 END) AS Artrite, -- ?
        MAX(CASE WHEN IRS.resumosaude_osteoporose = true THEN 1 ELSE 0 END) AS Osteoporose, -- ?
        MAX(CASE WHEN IRS.resumosaude_doenca_cerebrovascular = true THEN 1 ELSE 0 END) AS Doenca_Cerebrovascular, -- ?
        MAX(CASE WHEN IRS.resumosaude_doenca_sistema_endocrino = true THEN 1 ELSE 0 END) AS Doenca_Sistema_Endocrino -- ?
    FROM "bronze"."iron_resumo_saude" IRS
    -- CPF normalizado com zeros à esquerda (11 dígitos)
    LEFT JOIN "bronze"."geap_vw_beneficiario" VW
        ON CAST(IRS.usuario_cpf AS VARCHAR) = LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0')
    WHERE VW.Situacao = 'Ativo'
      AND IRS.usuario_primeiro_inq_finalizado = TRUE
    GROUP BY CONCAT(CAST(VW.NroInscricao AS VARCHAR), '-', CAST(VW.SeqCliente AS VARCHAR))
) Sub
-- SUM externo redundante: Sub já entrega 1 linha por matrícula (identidade)
GROUP BY Matricula
ORDER BY Matricula
