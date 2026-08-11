-- =============================================================================
-- PEDIDOS DOS ÚLTIMOS 90 DIAS (Internação e SADT) com TIPO DE EVENTO
-- Lista pedidos de autorização da conveniada 518 nos últimos 90 dias, classificados
-- por tipo de evento (Oncologia, Imunobiologico, TEA, Internação, Tratamento Seriado,
-- PGC) pela lista de itens médicos; 1 pedido por beneficiário × tipo de evento.
-- Documentação: ..\aws_pedidos_ultimos_90_dias.md
-- Arquivo original: queries\Query's\AWS - pedidos ultimos 90 dias (int e sadt).txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS (hardcoded):
--   * B.nroconveniada IN (518)
--   * A.data_solicitacao >= date_add('day', -90, current_date) — janela dinâmica
--   * TpoEventoWith <> 'OUTROS' e rn = 1
--   * ~1.000 códigos de item_medico no CASE (as listas exatas NÃO constam no .md)
--
-- OBSERVAÇÃO:
--   * O CASE TpoEventoWith é usado 3× (SELECT, PARTITION e WHERE) no original;
--     aqui está representado apenas no SELECT — replicar nas demais ocorrências.
--   * Divergência documentada: no WHERE a lista TEA tem 11 códigos (sem 98410741).
-- =============================================================================

SELECT
    A.num_pedido,
    V1.nom_situacao_pedido,
    TRANSLATE(V1.nome_tratamento,             -- ts_autorizacao_item não possui NMETRATAMENTO — mapeado para ts_v1_autorizacao.nome_tratamento
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS NMETRATAMENTO,
    TRANSLATE(V1.carater_atendimento,         -- carater_atendimento só existe em prata.ts_v1_autorizacao
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS carater_atendimento,
    A.data_solicitacao,
    A.data_autorizacao,
    B.nroinscricao,                           -- ts_autorizacao não possui Nroinscricao — vem da relação de beneficiários
    B.seqcliente,
    concat(A.num_associado, '*') AS CIB,
    A.nome_associado,                         -- geap_relacao_de_beneficiarios_raw não possui nome_associado — vem de ts_autorizacao
    B.nroconveniada,
    B.sglconveniada,
    I.item_medico,
    TRANSLATE(I.nome_item,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS nome_item,
    A.data_provavel_internacao,
    A.data_internacao,
    A.data_alta,
    V1.cod_prestador,
    TRANSLATE(V1.nome_prestador,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS nome_prestador,
    A.ind_opme,
    V1.anexo_quimio,                          -- anexo_quimio só existe em prata.ts_v1_autorizacao
    A.Ind_carater,
    -- ? CASE TpoEventoWith com ~1.000 códigos de item_medico (lista exata não consta no .md);
    --   categorias: Oncologia (~980), Imunobiologico (6), TEA (12), Internacao Domiciliar (50),
    --   Internacao Hospitalar (~100), Tratamento Seriados - Domiciliar (21), PGC (~70), OUTROS (default)
    CASE
        WHEN I.item_medico IN ('20104391', '20104392', '20104393', '20104394', '20104395', '20204230') THEN 'Imunobiologico'
        WHEN I.item_medico IN ('50001213', '98410741') THEN 'TEA'  -- ? lista de 12 códigos TEA incompleta
        WHEN I.item_medico IN ('97000000', '98000000') THEN 'Internacao Domiciliar'  -- ? faixa 97xxxxxx/98xxxxxx
        WHEN I.item_medico IN ('60000000', '98000001') THEN 'Internacao Hospitalar'  -- ? faixa 60xxxxxx/98xxxxxx
        WHEN I.item_medico IN ('97000001', '97000002') THEN 'Tratamento Seriados - Domiciliar'  -- ? faixa 97xxxxxx
        WHEN I.item_medico IN ('97950001') THEN 'PGC'  -- ? lista de ~70 códigos PGC incompleta
        WHEN I.item_medico IN ('00000001') THEN 'Oncologia'  -- ? lista de ~980 códigos oncologia incompleta
        ELSE 'OUTROS'
    END AS TpoEventoWith,
    row_number() OVER (
        PARTITION BY A.nome_associado,  -- deduplicação por nome + evento (não por CPF)
            -- ? TpoEventoWith (CASE duplicado na PARTITION)
            CASE
                WHEN I.item_medico IN ('20104391', '20104392', '20104393', '20104394', '20104395', '20204230') THEN 'Imunobiologico'
                WHEN I.item_medico IN ('50001213', '98410741') THEN 'TEA'
                WHEN I.item_medico IN ('97000000', '98000000') THEN 'Internacao Domiciliar'
                WHEN I.item_medico IN ('60000000', '98000001') THEN 'Internacao Hospitalar'
                WHEN I.item_medico IN ('97000001', '97000002') THEN 'Tratamento Seriados - Domiciliar'
                WHEN I.item_medico IN ('97950001') THEN 'PGC'
                WHEN I.item_medico IN ('00000001') THEN 'Oncologia'
                ELSE 'OUTROS'
            END
        ORDER BY A.data_solicitacao DESC
    ) AS rn
FROM "bronze"."ts_autorizacao" A
LEFT JOIN "bronze"."ts_autorizacao_item" I
    ON A.num_pedido = I.num_pedido
-- LEFT JOIN "bronze"."ts_grupo_estatistico" E ON I.cod_grupo_estatistico = E.cod_grupo_estatistico  -- join morto — removido (nenhuma coluna usada)
LEFT JOIN "bronze"."geap_relacao_de_beneficiarios_raw" B
    ON CAST(B.nvcarteira AS VARCHAR) = A.num_associado
LEFT JOIN "prata"."ts_v1_autorizacao" V1
    ON A.num_pedido = V1.num_pedido
WHERE CASE
        WHEN I.item_medico IN ('20104391', '20104392', '20104393', '20104394', '20104395', '20204230') THEN 'Imunobiologico'
        WHEN I.item_medico IN ('50001213', '98410741') THEN 'TEA'  -- ? divergência documentada: no WHERE a lista TEA tem 11 códigos
        WHEN I.item_medico IN ('97000000', '98000000') THEN 'Internacao Domiciliar'
        WHEN I.item_medico IN ('60000000', '98000001') THEN 'Internacao Hospitalar'
        WHEN I.item_medico IN ('97000001', '97000002') THEN 'Tratamento Seriados - Domiciliar'
        WHEN I.item_medico IN ('97950001') THEN 'PGC'
        WHEN I.item_medico IN ('00000001') THEN 'Oncologia'
        ELSE 'OUTROS'
    END <> 'OUTROS'  -- hardcoded — exclui itens fora das listas
  AND A.data_solicitacao >= date_add('day', -90, current_date)  -- janela dinâmica de 90 dias
  AND B.nroconveniada IN (518)  -- hardcoded — conveniada 518
