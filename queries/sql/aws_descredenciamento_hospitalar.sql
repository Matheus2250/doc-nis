-- =============================================================================
-- FATURAMENTO CLASSIFICADO — DESCREDENCIAMENTO HOSPITALAR
-- Extrai o faturamento (classificação igual à de aws_faturamento) apenas dos
-- contratados hospitalares em descredenciamento, com detalhe de diárias, diárias
-- de UTI e faixa etária (pediátrico/adulto), na janela 202505–202604.
-- Documentação: ..\aws_descredenciamento_hospitalar.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Lista de 48 contratados hardcoded (valores exatos não documentados no .md)
--   * Listas de NroServico: ~200 diárias, ~85 UTI, 13 imuno (não transcritas)
-- =============================================================================

WITH INTERNACAO AS (
    SELECT
        autorizacao,
        CASE
            WHEN NroServico IN (98980599, 60000600) THEN 'Psiquiátrica' -- ? lista não documentada (difere da aws_faturamento)
            WHEN NroServico IN (60034416) THEN 'Domiciliar' -- ? lista não documentada
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado
    WHERE NroTpoGsp = 11
      AND NroServico NOT IN (97950017)
      AND anomes BETWEEN 202505 AND 202604
),

INTERNACAO_GSP AS (
    SELECT DISTINCT autorizacao, TpoInt
    FROM INTERNACAO
),

Imuno AS (
    SELECT autorizacao
    FROM prata.faturamento_consolidado
    WHERE nroservico IN (/* ? 13 códigos de imunobiológicos (mesmos da query base) não documentados */)
      AND anomes BETWEEN 202505 AND 202604
    GROUP BY autorizacao
),

Onco AS (
    SELECT
        F.autorizacao
    FROM prata.faturamento_consolidado F
    INNER JOIN "bronze"."geap_ps01_servico" PS01
        ON F.NroServico = PS01.NroServico
    WHERE PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) -- difere da base: via PS01
      AND F.anomes BETWEEN 202505 AND 202604
    GROUP BY F.autorizacao
)

SELECT
    F.*,
    TRANSLATE(F.tpointernacao_reg,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS tpointernacao,
    CASE
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg) = 'E' THEN 'Eletivo' -- ? valores codificados presumidos
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg) = 'U' THEN 'Urgência/Emergência' -- ? valores codificados presumidos
        ELSE ''
    END AS CaraterAtendimento,
    -- TODO: TpoEvento/TpoExame/TpoAssistencia — mesmos CASEs de aws_faturamento;
    -- não transcritos aqui (listas de NroServico não documentadas no .md)
    NULL AS TpoEvento,
    NULL AS TpoExame,
    NULL AS TpoAssistencia,
    IG.TpoInt,
    CASE
        WHEN F.NroServico IN (/* ? ~200 serviços de diária não documentados */) THEN 'Diárias'
        ELSE ''
    END AS Diarias,
    CASE
        WHEN F.NroServico IN (/* ? ~85 serviços de diária UTI não documentados */) THEN 'Diárias_UTI'
        ELSE ''
    END AS Diarias_UTI,
    CASE
        WHEN F.idade BETWEEN 0 AND 18 THEN 'Pediatrico'
        WHEN F.idade >= 19 THEN 'Adulto'
        ELSE 'Sem idade'
    END AS Ad_ped,
    COALESCE(F.acomodacao_fat, F.acomodacao_reg) AS Acomodacao
FROM prata.faturamento_consolidado F
LEFT JOIN INTERNACAO_GSP IG ON F.autorizacao = IG.autorizacao
LEFT JOIN Imuno IM ON F.autorizacao = IM.autorizacao
LEFT JOIN Onco OC ON F.autorizacao = OC.autorizacao
LEFT JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
WHERE F.anomes BETWEEN 202505 AND 202604
  AND F.nrocontratado IN (17105641, 17062543 /* ? demais 46 valores da lista de descredenciados não documentados */)
