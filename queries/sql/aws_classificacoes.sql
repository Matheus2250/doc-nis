-- =============================================================================
-- CLASSIFICAÇÕES DE EVENTOS (Internação, Imunoterapia, Oncologia, Diárias)
-- Classifica itens de faturamento_consolidado em tipo de evento (Internação,
-- Consultas, TEA, Terapias, Imunoterapia, Oncologia, PGC, APS, Exames,
-- Odontologia, MAT/MED, OPME), tipo de exame, tipo de assistência, caráter de
-- atendimento, tipo de internação (Psiquiátrica/Domiciliar/Hospitalar) e flag
-- de diárias — internação detectada por GSP/autorização, janela anomes fixa.
-- Documentação: ..\aws_classificacoes.md
-- Arquivo original: queries\Query's\AWS - Classificações.txt
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * Janela hardcoded: anomes BETWEEN 202501 AND 202603 (apenas nos CTEs)
--   * Listas de serviços hardcoded (imuno, diárias, consultas, TEA, PGC, APS)
--   * SELECT final SEM WHERE — varre faturamento_consolidado inteiro
-- =============================================================================

WITH

-- Itens de internação na janela (NroTpoGsp = 11, exceto serviço 97950017)
INTERNACAO AS (
    SELECT DISTINCT
        F.nrogsp,
        F.autorizacao,
        CASE
            WHEN F.NroServico IN (98980009, 98980050, 60034416, 95980105, 98980599,
                                  60000600, 98010603, 98980602, 60000538, 60000791) THEN 'Psiquiatrica'
            WHEN F.NroServico IN (98012053, 98012010, 98012029, 98012169, 98012126,
                                  98012134, 98012118, 98012142, 98012150, 98012002,
                                  50000543, 50000551) THEN 'Domiciliar'
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado F
    WHERE F.NroTpoGsp = 11
      AND F.NroServico NOT IN (97950017)
      AND F.anomes BETWEEN 202501 AND 202603
),

-- Desduplicação por GSP (autorizacao é coluna morta no resultado)
INTERNACAO_GSP AS (
    SELECT DISTINCT
        nrogsp,
        autorizacao,
        TpoInt
    FROM INTERNACAO
),

-- Autorizações com serviço de imunoterapia na janela
Imuno AS (
    SELECT
        F.autorizacao
    FROM prata.faturamento_consolidado F
    WHERE F.NroServico IN (20104391, 20204167, 20104421, 20204175, 20104510,
                           20204230, 20104464, 20204183, 20104545, 20204256,
                           20104588, 20104480, 20104383, 20204159)
      AND F.anomes BETWEEN 202501 AND 202603
    GROUP BY F.autorizacao
),

-- Autorizações com subgrupo SIP de oncologia na janela
Onco AS (
    SELECT
        F.autorizacao
    FROM prata.faturamento_consolidado F
    JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
    WHERE PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
      AND F.anomes BETWEEN 202501 AND 202603
    GROUP BY F.autorizacao
)

SELECT
    F.*,
    -- Caráter de atendimento (coalesce fat/reg)
    CASE
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg)
             IN ('ATENDIMENTO ELETIVO', 'Eletivo') THEN 'Eletivo'
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg)
             IN ('ATENDIMENTO EM URGENCIA/EMERGENCIA', 'Urgência / Emergência') THEN 'Urgência/Emergência'
        ELSE ''
    END AS CaraterAtendimento,
    -- TpoEvento: CASE em ordem — a 1ª condição verdadeira vence (internação 1ª)
    CASE
        WHEN IG.autorizacao IS NOT NULL THEN 'Internação'
        WHEN F.NroServico IN (/* lista de urgência */) THEN 'Consulta de Urgência' -- ? lista não documentada no .md
        WHEN F.NroServico IN (/* lista de eletiva */) THEN 'Consulta Eletiva' -- ? lista não documentada no .md
        WHEN F.NroServico IN (/* lista TEA, inclui 98410741 */) THEN 'Terapias (TEA)' -- ? lista não documentada no .md
        WHEN IM.autorizacao IS NOT NULL THEN 'Imunoterapia'
        WHEN OC.autorizacao IS NOT NULL THEN 'Oncologia'
        WHEN F.NroServico NOT IN (/* lista TEA */) -- ? mesma lista TEA
             AND PS49.NroGrpSIP = 30 THEN 'Terapias (exceto TEA)'
        WHEN F.NroServico IN (/* lista PGC */) THEN 'PGC' -- ? lista não documentada no .md
        WHEN F.NroServico IN (98303503, 97930288, 97930261, 97930300, 97930296,
                              97930378) THEN 'APS'
        WHEN PS49.NroGrpSIP = 20 THEN 'Exames'
        WHEN PS49.NroGrpSIP = 85 THEN 'Odontologia'
        -- OR NULL: serviço sem grupo SIP cai em MAT/MED (vence antes do OPME)
        WHEN PS49.NroGrpSIP IN (81, 80, 82) OR PS49.NroGrpSIP IS NULL THEN 'MAT/MED'
        WHEN PS49.NroGrpSIP = 96 THEN 'OPME'
        ELSE 'Outros'
    END AS TpoEvento,
    -- TpoExame: só quando o grupo SIP é Exames (20); lista por NomeSubGrpSIP
    CASE
        WHEN PS49.NroGrpSIP = 20 THEN
            CASE
                WHEN PS50.NmeSubGrpSIP IN ('Alergologia', 'Dermatologia', 'Holter',
                                           'Oftalmologia', /* ... */) THEN 'Analises Clinicas' -- ? lista de nomes não documentada no .md
                WHEN PS50.NmeSubGrpSIP IN ('Ressonância', 'Tomografia', 'Ultrassonografia',
                                           'Mamografia', 'Hemodinâmica', /* ... */) THEN 'Imagem' -- ? lista de nomes não documentada no .md
                WHEN PS50.NmeSubGrpSIP IN ('Diversos', 'Nutrição parenteral e enteral') THEN 'Outros'
                WHEN PS50.NmeSubGrpSIP IN ('Patologia Clínica', 'Anatomopatologia',
                                           'Genética', 'Hemoterapia', /* ... */) THEN 'Patologia' -- ? lista de nomes não documentada no .md
                ELSE ''
            END
        ELSE ''
    END AS TpoExame,
    -- Tipo de assistência: ODONTOLOGIA / MEDICO-HOSPITALAR
    CASE
        WHEN F.NroTpoGsp IN (17, 19) OR PS49.NroGrpSIP = 85 THEN 'ODONTOLOGIA'
        ELSE 'MEDICO-HOSPITALAR'
    END AS TpoAssistencia,
    -- Tipo de internação: Psiquiatrica/Domiciliar/Hospitalar (NULL se não internação)
    IG.TpoInt,
    -- Flag de diárias: independente do CTE de internação
    CASE
        WHEN F.NroServico IN (/* ~230 códigos de diária: séries 60000xxx/60034xxx/
                                   60036xxx, 95980xxx/9599xxxx, 980xxxxx, 983xxxxx,
                                   9898xxxx + códigos domiciliares/psiquiátricos */) THEN 'Diárias' -- ? lista não documentada no .md
        ELSE ''
    END AS Diarias,
    COALESCE(F.acomodacao_fat, F.acomodacao_reg) AS Acomodacao
FROM prata.faturamento_consolidado F
-- Internação por GSP | Imunoterapia e Oncologia por autorização
LEFT JOIN INTERNACAO_GSP IG ON F.nrogsp = IG.nrogsp
LEFT JOIN Imuno IM ON F.autorizacao = IM.autorizacao
LEFT JOIN Onco OC ON F.autorizacao = OC.autorizacao
-- Cadeia SIP: serviço → subgrupo → grupo
LEFT JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
-- Sem WHERE: os filtros de período existem apenas nos CTEs
