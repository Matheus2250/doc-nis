-- =============================================================================
-- CLASSIFICAÇÃO DE TIPO DE EXAME (fragmento CASE)
-- Classifica cada linha de faturamento como Analises Clinicas, Imagem, Outros ou
-- Patologia, com base no grupo SIP (PS49.nrogrpsip) e no subgrupo (F.nmesubgrpsip).
-- Documentação: ..\aws_tipo_exames.md
-- Arquivo original: queries\Query's\AWS - Tipo Exames.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * NroGrpSIP = 20 (hardcoded) — grupo SIP "exames/diagnóstico"
--   * 4 listas de F.nmesubgrpsip hardcoded (14, 20, 2 e 11 valores)
--
-- OBSERVAÇÃO:
--   * O arquivo original é apenas um fragmento de SELECT (sem FROM/WHERE).
--   * O FROM abaixo é presumido pela convenção de aliases do acervo (F = fato de
--     faturamento, PS49 = geap_ps49_grupo_sip) — NÃO consta no arquivo original.
-- =============================================================================

SELECT
    -- TODO: demais colunas da query-mãe não documentadas no .md
    CASE
        WHEN PS49.nrogrpsip = 20
             AND F.nmesubgrpsip IN (
                 'Alergologia', 'Dermatologia', 'Eletrocardiograma', 'Fisiatria',
                 'Fonoaudiologia', 'Hemodinâmica', 'Holter', 'Oftalmologia',
                 'Otorrinolaringologia', 'Teste ergométrico', 'Tisiopneumologia',
                 'Urologia', 'Pacotes_Hemodinâmica', 'Pacotes_Oftalmologia',
                 'Pacotes_Urologia'
             ) THEN 'Analises Clinicas'
        WHEN PS49.NroGrpSIP = 20
             AND F.nmesubgrpsip IN (
                 'Angiografia', 'Densitometria Óssea', 'Ecocardiografia',
                 'Eletrencefalografia', 'Endoscopia das vias digestivas',
                 -- ? o .md cita "e variantes" — valores exatos não documentados
                 'Medicina nuclear', 'Pacotes_Endoscopia', 'Radiodiagnóstico',
                 'Ressonância magnética', 'Tomografia computadorizada',
                 'Ultrassonografia', 'Angiologia', 'Cardiologia', 'Cardiotografia',
                 'Mamografia', 'Pacotes_Ressonância', 'Pacotes_Tomografia',
                 'TRAUMATO-ORTOPEDIA'
             ) THEN 'Imagem'
        WHEN PS49.NroGrpSIP = 20
             AND F.nmesubgrpsip IN ('Diversos', 'Nutrição parenteral e enteral')
             THEN 'Outros'
        WHEN PS49.NroGrpSIP = 20
             AND F.nmesubgrpsip IN (
                 'Anatomopatologia e citopatologia', 'Genética',
                 'Ginecologia e obstetrícia', 'Pacotes_Patologia clínica',
                 'Patologia Clínica', 'Patologia Clínica - COVID',
                 'Aparelho digestivo', 'Hemoterapia', 'Ocupacionais',
                 'Pacotes_Cirurgia ginecológica e obstétrica',
                 'PACOTES-PROCEDIMENTOS DIAGNOSTICOS'
             ) THEN 'Patologia'
        ELSE ''
    END AS TpoExame
FROM "prata"."faturamento_consolidado" F  -- ? FROM presumido — não consta no arquivo original
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON F.nrogrpsip = PS49.nrogrpsip  -- dimensão de grupo SIP (1 linha por grupo)
-- TODO: WHERE da query-mãe não documentado no .md
