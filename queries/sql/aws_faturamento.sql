-- =============================================================================
-- FATURAMENTO CLASSIFICADO (TpoEvento / TpoExame / Caráter)
-- Extrai faturamento_consolidado com classificação padronizada de cada item:
-- tipo de evento, tipo de exame, caráter, tipo de assistência e acomodação.
-- Documentação: ..\aws_faturamento.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Janelas: CTEs 202401–202601; WHERE final 202401–202612 (divergência original)
--   * Listas de NroServico/NroSubGrpSip hardcoded (contagens do .md; valores
--     exatos não documentados — revisar cadastro de serviços)
-- =============================================================================

WITH INTERNACAO AS (
    SELECT
        autorizacao,
        CASE
            WHEN NroServico IN (60000538, 60000600) THEN 'Psiquiátrica' -- ? lista ~18 serviços não documentada; 1º WHEN original sem parêntese (bug no arquivo)
            WHEN NroServico IN (60034416) THEN 'Domiciliar' -- ? lista ~12 serviços não documentada
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado
    WHERE NroTpoGsp = 11
      AND NroServico NOT IN (97950017)
      AND anomes BETWEEN 202401 AND 202601
),

INTERNACAO_GSP AS (
    SELECT DISTINCT autorizacao, TpoInt
    FROM INTERNACAO
),

Imuno AS (
    SELECT autorizacao
    FROM prata.faturamento_consolidado
    WHERE nroservico IN (/* ? 13 códigos de imunobiológicos não documentados no .md */)
      AND anomes BETWEEN 202401 AND 202601
    GROUP BY autorizacao
),

Onco AS (
    SELECT autorizacao
    FROM prata.faturamento_consolidado
    WHERE NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
      AND anomes BETWEEN 202401 AND 202601
    GROUP BY autorizacao
),

Hemoterapia AS (
    SELECT autorizacao
    FROM prata.faturamento_consolidado
    WHERE NroSubGrpSip IN (3015, 301595)
      AND anomes BETWEEN 202401 AND 202601
    GROUP BY autorizacao
)

SELECT
    F.*,
    IG.TpoInt,
    CASE
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg) = 'E' THEN 'Eletivo' -- ? valores codificados presumidos
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg) = 'U' THEN 'Urgência/Emergência' -- ? valores codificados presumidos
        ELSE ''
    END AS CaraterAtendimento,
    CASE
        WHEN IG.TpoInt IS NOT NULL THEN 'Internação'
        WHEN F.NroServico IN (/* ? ~15 serviços de consulta de urgência não documentados */) THEN 'Consulta de Urgência'
        WHEN F.NroServico IN (/* ? ~51 serviços de consulta eletiva não documentados */) THEN 'Consulta Eletiva'
        WHEN F.NroServico IN (/* ? ~12 serviços de terapias (TEA) não documentados */) THEN 'Terapias (TEA)'
        WHEN IM.autorizacao IS NOT NULL THEN 'Imunobiológicos'
        WHEN OC.autorizacao IS NOT NULL THEN 'Oncologia'
        WHEN HE.autorizacao IS NOT NULL THEN 'Hemoterapia'
        WHEN PS49.NroGrpSIP = 30
             AND F.NroServico NOT IN (/* ? lista TEA — sincronizar com ramo acima */) THEN 'Terapias (exceto TEA)'
        WHEN F.NroServico IN (/* ? ~35 serviços de PGC não documentados */) THEN 'PGC'
        WHEN F.NroServico IN (/* ? 6 serviços de APS não documentados */) THEN 'APS'
        WHEN PS49.NroGrpSIP = 20 THEN 'Exames'
        WHEN F.NroServico IN (/* ? 85 serviços de odontologia não documentados */) THEN 'Odontologia'
        WHEN PS49.NroGrpSIP IN (81, 80, 82) OR PS49.NroGrpSIP IS NULL THEN 'MAT/MED'
        WHEN PS49.NroGrpSIP = 96 THEN 'OPME'
        ELSE 'Outros'
    END AS TpoEvento,
    CASE
        WHEN PS49.NroGrpSIP = 20 THEN
            CASE
                WHEN PS50.nmesubgrpsip LIKE '%LABORATORIO%' THEN 'Analises Clinicas' -- ? regra de subdivisão por nome presumida
                WHEN PS50.nmesubgrpsip LIKE '%IMAGEM%' THEN 'Imagem' -- ? regra de subdivisão por nome presumida
                WHEN PS50.nmesubgrpsip LIKE '%PATOLOGIA%' THEN 'Patologia' -- ? regra de subdivisão por nome presumida
                ELSE 'Outros'
            END
        ELSE ''
    END AS TpoExame,
    CASE
        WHEN F.NroTpoGsp IN (17, 19) OR PS49.NroGrpSIP = 85 THEN 'ODONTOLOGIA'
        ELSE 'MEDICO-HOSPITALAR'
    END AS TpoAssistencia,
    COALESCE(F.acomodacao_fat, F.acomodacao_reg) AS Acomodacao
FROM prata.faturamento_consolidado F
LEFT JOIN INTERNACAO_GSP IG ON F.autorizacao = IG.autorizacao
LEFT JOIN Imuno IM ON F.autorizacao = IM.autorizacao
LEFT JOIN Onco OC ON F.autorizacao = OC.autorizacao
LEFT JOIN Hemoterapia HE ON F.autorizacao = HE.autorizacao
LEFT JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
WHERE F.anomes BETWEEN 202401 AND 202612
