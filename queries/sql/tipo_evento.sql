-- =============================================================================
-- TIPO DE EVENTO (FRAGMENTO — CASE TpoEvento)
-- Fragmento de classificação: a coluna derivada TpoEvento que classifica cada
-- linha do faturamento em categoria de evento (Internação, Consulta, TEA,
-- Oncologia, Terapias, PGC, APS, Exames, Odontologia, MAT/MED, OPME, Outros).
-- Documentação: ..\tipo_evento.md
-- Arquivo original documentado: queries\Query's\Tipo Evento.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- REPRESENTAÇÃO MÍNIMA: o .md contém apenas o CASE (sem FROM/WHERE); abaixo ele
-- é embutido num SELECT mínimo com os pré-requisitos de execução documentados
-- (joins PS01/PS50/PS49 + CTE IC de internações).
-- =============================================================================

WITH IC AS (
    -- CTE de guias de internação (pré-requisito documentado no .md;
    -- ex.: SELECT DISTINCT nrogsp ... WHERE NroTpoGsp = 11)
    SELECT DISTINCT nrogsp
    FROM prata.faturamento_consolidado
    WHERE NroTpoGsp = 11
)

SELECT
    F.*,
    -- CASE TpoEvento — avaliado por prioridade, 1ª condição verdadeira vence
    CASE
        WHEN IC.NroGsp IS NOT NULL THEN 'Internação'
        -- TODO: 15 códigos de consulta de urgência — lista não documentada no .md
        WHEN F.NroServico IN (/* TODO: 15 códigos */) THEN 'Consulta de Urgência'
        -- TODO: 51 códigos de consulta eletiva — lista não documentada no .md
        WHEN F.NroServico IN (/* TODO: 51 códigos */) THEN 'Consulta Eletiva'
        -- Serviços TEA (12 códigos — ver queries\tea_estado_x_cidade.md)
        WHEN F.NroServico IN (50001213, 98100378, 98100386, 98100408, 98100416,
                              98100777, 98307550, 40318656, 98303961, 50000837,
                              50000845, 98410741) THEN 'TEA'
        WHEN PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) THEN 'Oncologia'
        WHEN F.NroServico NOT IN (50001213, 98100378, 98100386, 98100408, 98100416,
                                  98100777, 98307550, 40318656, 98303961, 50000837,
                                  50000845, 98410741)
             AND PS49.NroGrpSIP = 30 THEN 'Terapias Exceto TEA'
        -- TODO: 35 códigos PGC — lista não documentada no .md
        WHEN F.nroservico IN (/* TODO: 35 códigos PGC */) THEN 'PGC'
        WHEN F.nroservico IN (98303503, 97930288, 97930261, 97930300, 97930296, 97930378) THEN 'APS'
        WHEN PS49.NroGrpSIP = 20 THEN 'Exames'
        WHEN PS49.NroGrpSIP = 85 THEN 'Odontologia'
        WHEN PS49.NroGrpSIP IN (81, 80, 82) OR PS49.NroGrpSIP IS NULL THEN 'MAT/MED'
        WHEN PS49.NroGrpSIP = 96 THEN 'OPME'
        ELSE 'Outros'
    END AS TpoEvento
FROM prata.faturamento_consolidado F
LEFT JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
LEFT JOIN IC ON IC.nrogsp = F.nrogsp
