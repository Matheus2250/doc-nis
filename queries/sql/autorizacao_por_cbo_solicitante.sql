-- =============================================================================
-- AUTORIZAÇÃO POR CBO DO SOLICITANTE (ESPECIALIDADE)
-- Lista autorizações TMS de consulta eletiva e consulta SP/SADT com a
-- especialidade do solicitante derivada do CBO, dados do pedido/item e do
-- prestador (contratado).
-- Documentação: ..\autorizacao_por_cbo_solicitante.md
-- Arquivo original documentado: queries\Query's\Autorização por CBO Solicitante.txt
-- Uso: levantar autorizações de consulta por especialidade/prestador e gap
--      solicitado × liberado.
--
-- PARÂMETROS:
--   * nome_tratamento IN ('CONSULTA ELETIVA', 'CONSULTA SP/SADT') (hardcoded)
--   * Join com prata.beneficiario comentado (desativado)
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

SELECT
    A.num_pedido,
    A.data_solicitacao,
    A.data_autorizacao,
    V1.nom_situacao_pedido,
    CONCAT('*', A.num_associado) AS CIB,
    A.nome_associado,
    V1.nome_tratamento, -- coluna real está em ts_v1_autorizacao
    V1.carater_atendimento, -- ts_autorizacao não tem carater_atendimento; coluna real está em ts_v1_autorizacao
    A.Ind_carater,
    V1.anexo_quimio, -- ts_autorizacao não tem anexo_quimio; coluna real está em ts_v1_autorizacao
    A.cod_cbo_solicitante, -- varchar no schema real
    CASE A.cod_cbo_solicitante
        WHEN '225270' THEN 'Ortopediasta'
        WHEN '225165' THEN 'Gastroenterologista'
        WHEN '225280' THEN 'Coloproctologista'
        WHEN '225250' THEN 'Ginegologista'
        WHEN '225255' THEN 'Mastologista'
        WHEN '225210' THEN 'Cirurgião Cardiovascular'
        WHEN '225215' THEN 'Cirurgião Cabeça e Pescoço'
        WHEN '225225' THEN 'Cirurgião Geral'
        WHEN '225230' THEN 'Cirurgião Pediátrico'
        WHEN '225235' THEN 'Cirurgião Plástico'
        WHEN '225240' THEN 'Cirurgião Torárico'
        WHEN '225203' THEN 'Cirurgião Vascular'
        WHEN '225115' THEN 'Angiologista'
        WHEN '225260' THEN 'Neurocirurgião'
        WHEN '225285' THEN 'Urologista'
        WHEN '225275' THEN 'Otorrinolaringologista'
        WHEN '225125' THEN 'Clínico'
        WHEN '225130' THEN 'Médico da Família'
        WHEN '225120' THEN 'Cardiologista'
        WHEN '225135' THEN 'Dermatologista'
        WHEN '225109' THEN 'Nefrologista'
        WHEN '225112' THEN 'Neurologista'
        WHEN '225265' THEN 'Oftalmologista'
        WHEN '225124' THEN 'Pediatra'
        WHEN '225133' THEN 'Psiquiatra'
        WHEN '223868' THEN 'Bucomaxilo'
        ELSE 'Outros'
    END AS Especialidade,
    I.num_seq_pedido,
    I.item_medico,
    I.nome_item,
    I.cod_especialidade,
    CAST(I.qtd_solicitada AS INTEGER) AS qtd_solicitada,
    CAST(I.qtd_liberada AS INTEGER) AS qtd_liberada,
    A.data_provavel_internacao,
    A.data_internacao,
    P.nrocontratado,
    P.nmefantasia,
    P.nrocidade,
    P.cidade,
    P.uf AS ufprestador
    -- Colunas comentadas no original (dependem do join com beneficiário, desativado):
    -- , B.nroinscricao, B.seqcliente, B.dtanascimento
    -- , DATE_DIFF('YEAR', B.dtanascimento, CURRENT_DATE) AS IdadeDiaAtendimento
    -- , B.nroconveniada, B.sglconveniada
FROM "bronze"."ts_autorizacao" A
LEFT JOIN prata.ts_v1_autorizacao V1
    ON A.num_pedido = V1.num_pedido
LEFT JOIN "bronze"."ts_autorizacao_item" I
    ON A.num_pedido = I.num_pedido
LEFT JOIN "bronze"."ts_grupo_estatistico" E -- join morto (nenhuma coluna usada)
    ON I.cod_grupo_estatistico = E.cod_grupo_estatistico
LEFT JOIN "bronze"."geap_d024_contratado" P
    ON CAST(V1.cod_prestador AS INTEGER) = P.nrocontratado
-- LEFT JOIN prata.beneficiario B
--     ON CAST(B.nrocarteira AS VARCHAR) = V1.num_associado
WHERE V1.nome_tratamento IN ('CONSULTA ELETIVA', 'CONSULTA SP/SADT')
