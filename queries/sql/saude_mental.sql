-- =============================================================================
-- BASE DE SAÚDE MENTAL — EVENTOS DE FATURAMENTO CLASSIFICADOS (CID F, TERAPIAS PSI, CBO)
-- Extrai do faturamento consolidado os eventos de saúde mental (CID F00–F99,
-- terapias do grupo SIP 30 com "PSI" na descrição e CBOs 251510/225133) e os
-- enriquece com classificação de tipo de evento, internação, diárias,
-- assistência e acomodação.
-- Documentação: ..\saude_mental.md
-- Arquivo original documentado: queries\Query's\Saúde Mental.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * anomes BETWEEN 202501 AND 202603 (CTEs INTERNACAO/Imuno/Onco) — hardcoded
--   * YEAR(dtaatendimento) IN (2024, 2025) — hardcoded no SELECT final
--   * Listas de serviços (consulta, TEA, PGC, internação, imuno, diárias) — hardcoded
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
WITH INTERNACAO AS (
    -- Guias de internação (NroTpoGsp = 11) com TpoInt classificado por NroServico
    SELECT
        autorizacao,
        nrogsp,
        CASE
            -- ?: só 4 dos 10 serviços psiquiátricos estão documentados no .md
            WHEN NroServico IN (98980009, 60034416, 60000538, 60000791) THEN 'Psiquiatrica'
            -- TODO: demais 6 serviços psiquiátricos (lista não documentada no .md)
            -- ?: só 3 dos 12 serviços domiciliares estão documentados no .md
            WHEN NroServico IN (98012053, 50000543, 50000551) THEN 'Domiciliar'
            -- TODO: demais 9 serviços domiciliares (lista não documentada no .md)
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado
    WHERE NroTpoGsp = 11
      AND NroServico NOT IN (97950017)
      AND anomes BETWEEN 202501 AND 202603
),

INTERNACAO_GSP AS (
    -- Deduplicação para o join por GSP
    SELECT DISTINCT autorizacao, nrogsp, TpoInt
    FROM INTERNACAO
),

-- Autorizações com serviços de imunoterapia (agrupadas)
Imuno AS (
    SELECT autorizacao
    FROM prata.faturamento_consolidado
    WHERE anomes BETWEEN 202501 AND 202603
      -- TODO: 14 códigos de imunoterapia (20xxxxxx) — lista não documentada no .md
      AND nroservico IN (0) -- TODO: preencher lista de codigos (nao documentada no .md)
    GROUP BY autorizacao
),

-- Autorizações com serviço de subgrupos SIP de oncologia
Onco AS (
    SELECT F.autorizacao
    FROM prata.faturamento_consolidado F
    INNER JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
    WHERE F.anomes BETWEEN 202501 AND 202603
      AND PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
    GROUP BY F.autorizacao
)

SELECT
    F.*,
    -- CaraterAtendimento: normaliza COALESCE(carateratendimento_fat, carateratendimento_reg)
    CASE
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg)
             IN ('ATENDIMENTO ELETIVO', 'Eletivo') THEN 'Eletivo'
        WHEN COALESCE(F.carateratendimento_fat, F.carateratendimento_reg)
             IN ('ATENDIMENTO EM URGENCIA/EMERGENCIA', 'Urgência / Emergência') THEN 'Urgência/Emergência'
        ELSE ''
    END AS CaraterAtendimento,
    -- Sem ELSE -> NULL quando não aplicar
    CASE
        WHEN regexp_like(F.CodCid1, '^F[0-9]{2}')
             OR (PS49.NroGrpSIP = 30
                 AND F.NroServico NOT IN (50001213, 98100378, 98100386, 98100408, 98100416,
                                          98100777, 98307550, 40318656, 98303961, 50000837,
                                          50000845, 98410741)
                 AND PS01.nmeservico LIKE '%PSI%')
             OR F.nrocboexecutante IN (251510, 225133)
            THEN 'SAÚDE MENTAL'
    END AS saude_mental,
    -- TpoEvento: avaliado por prioridade (1ª condição verdadeira vence)
    CASE
        WHEN IG.autorizacao IS NOT NULL THEN 'Internação'
        -- TODO: 15 códigos de consulta de urgência — lista não documentada no .md
        WHEN F.NroServico IN (0) -- TODO: preencher lista de codigos (nao documentada no .md) THEN 'Consulta de Urgência'
        -- TODO: 51 códigos de consulta eletiva — lista não documentada no .md
        WHEN F.NroServico IN (0) -- TODO: preencher lista de codigos (nao documentada no .md) THEN 'Consulta Eletiva'
        -- Serviços TEA (12 códigos — ver queries\tea_estado_x_cidade.md)
        WHEN F.NroServico IN (50001213, 98100378, 98100386, 98100408, 98100416,
                              98100777, 98307550, 40318656, 98303961, 50000837,
                              50000845, 98410741) THEN 'Terapias (TEA)'
        WHEN IM.autorizacao IS NOT NULL THEN 'Imunoterapia'
        WHEN OC.autorizacao IS NOT NULL THEN 'Oncologia'
        WHEN F.NroServico NOT IN (50001213, 98100378, 98100386, 98100408, 98100416,
                                  98100777, 98307550, 40318656, 98303961, 50000837,
                                  50000845, 98410741)
             AND PS49.NroGrpSIP = 30 THEN 'Terapias (exceto TEA)'
        -- TODO: 35 códigos PGC (97960209 repetido) — lista não documentada no .md
        WHEN F.NroServico IN (0) -- TODO: preencher lista de codigos (nao documentada no .md) THEN 'PGC'
        WHEN PS49.NroGrpSIP = 20 THEN 'Exames'
        WHEN PS49.NroGrpSIP = 85 THEN 'Odontologia'
        WHEN PS49.NroGrpSIP IN (81, 80, 82) OR PS49.NroGrpSIP IS NULL THEN 'MAT/MED'
        WHEN PS49.NroGrpSIP = 96 THEN 'OPME'
        ELSE 'Outros'
    END AS TpoEvento,
    -- TpoExame: só quando NroGrpSIP = 20; subdivide por nmesubgrpsip
    CASE
        WHEN PS49.NroGrpSIP = 20 THEN
            CASE
                -- ?: valores de nmesubgrpsip por categoria não documentados no .md
                WHEN PS50.nmesubgrpsip IN ('') -- TODO: preencher lista de subgrupos (nao documentada no .md) THEN 'Analises Clinicas'
                WHEN PS50.nmesubgrpsip IN ('') -- TODO: preencher lista de subgrupos (nao documentada no .md) THEN 'Imagem'
                WHEN PS50.nmesubgrpsip IN ('') -- TODO: preencher lista de subgrupos (nao documentada no .md) THEN 'Patologia'
                ELSE 'Outros'
            END
        ELSE ''
    END AS TpoExame,
    CASE
        WHEN F.NroTpoGsp IN (17, 19) OR PS49.NroGrpSIP = 85 THEN 'ODONTOLOGIA'
        ELSE 'MEDICO-HOSPITALAR'
    END AS TpoAssistencia,
    IG.TpoInt,
    CASE
        -- TODO: ~300 serviços de diária (6000xxxx, 9898xxxx, 9801xxxx...) — lista não documentada no .md
        WHEN F.NroServico IN (0) -- TODO: preencher lista de codigos (nao documentada no .md) THEN 'Diárias'
        ELSE ''
    END AS Diarias,
    COALESCE(F.acomodacao_fat, F.acomodacao_reg) AS Acomodacao
FROM prata.faturamento_consolidado F
LEFT JOIN INTERNACAO_GSP IG ON F.nrogsp = IG.nrogsp
LEFT JOIN Imuno IM ON F.autorizacao = IM.autorizacao
LEFT JOIN Onco OC ON F.autorizacao = OC.autorizacao
LEFT JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
WHERE YEAR(F.dtaatendimento) IN (2024, 2025)
  AND (
      regexp_like(F.CodCid1, '^F[0-9]{2}')
      OR (PS49.NroGrpSIP = 30
          AND F.NroServico NOT IN (50001213, 98100378, 98100386, 98100408, 98100416,
                                   98100777, 98307550, 40318656, 98303961, 50000837,
                                   50000845, 98410741)
          AND PS01.nmeservico LIKE '%PSI%')
      OR F.nrocboexecutante IN (251510, 225133)
  )
