-- =============================================================================
-- PEDIDOS POR CRÍTICAS — DIA (AUTORIZAÇÕES COM GLOSA 319)
-- Lista pedidos de autorização com crítica (motivo de glosa 319) para um dia
-- específico, com itens, quantidades, situação da sequência, contratado, UF e
-- dados do beneficiário.
-- Arquivo original documentado: queries\Query's\Pedidos por Criticas  - Dia.txt
-- Documentação: ..\pedidos_por_criticas_dia.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS (hardcoded):
--   * cod_motivo_glosa = 319 (código da crítica)
--   * seq.data_solicitacao = DATE '2026-05-28' (dia da demanda)
-- =============================================================================

SELECT DISTINCT
    CONCAT(CAST(Aut.num_pedido AS VARCHAR), '-',
           CAST(Seq.num_seq_pedido AS VARCHAR)) AS Pedido_seq,
    D024.nrocontratado,
    TRANSLATE(D024.nmecontratado,
        'áàãâäÁÀÃÂÄéèêëÉÈÊËíìîïÍÌÎÏóòõôöÓÒÕÔÖúùûüÚÙÛÜçÇ',
        'aaaaaAAAAAeeeeEEEEiiiiIIIIoooooOOOOOuuuuUUUUcC') AS nmecontratado,
    CAST(Seq.data_solicitacao AS DATE) AS Dta_solicitacao,
    CAST(Seq.data_autorizacao AS DATE) AS Dta_autorizacao,
    D024.uf AS UF, -- UF não existe em ts_autorizacao_sequencia (schema real); fonte: geap_d024_contratado.uf
    CASE Seq.ind_situacao
        WHEN 'A' THEN 'Autorizado'
        WHEN 'E' THEN 'Em Análise'
        WHEN 'N' THEN 'negado'
        WHEN 'C' THEN 'Cancelado'
        ELSE 'Verificar'
    END AS Situacao,
    i.item_medico,
    TRANSLATE(i.nome_item,
        'áàãâäÁÀÃÂÄéèêëÉÈÊËíìîïÍÌÎÏóòõôöÓÒÕÔÖúùûüÚÙÛÜçÇ',
        'aaaaaAAAAAeeeeEEEEiiiiIIIIoooooOOOOOuuuuUUUUcC') AS NmeServico,   -- ? nome da coluna do item presumido
    CAST(i.qtd_solicitada AS INT) AS qtd_solicitada,
    CAST(i.qtd_liberada AS INT) AS qtd_liberada,
    i.num_seq_item,
    M.cod_motivo_glosa -- cod_motivo_glosa não existe em ts_autorizacao_item (schema real); fonte: ts_autorizacao_item_msg
FROM "bronze"."ts_autorizacao" Aut
INNER JOIN "bronze"."ts_autorizacao_item" i
    ON i.num_pedido = Aut.num_pedido
LEFT JOIN "bronze"."ts_prestador_servico" P
    ON P.cod_prestador_ts = Aut.cod_prestador_exec
LEFT JOIN "bronze"."geap_d024_contratado" D024
    ON D024.nrocontratado = CAST(P.cod_prestador AS BIGINT)   -- d024 não tem cod_prestador; ponte via ts_prestador_servico (cod_prestador = nrocontratado)
LEFT JOIN "bronze"."ts_autorizacao_sequencia" Seq
    ON Seq.num_pedido = Aut.num_pedido
   AND Seq.num_seq_pedido = i.num_seq_pedido
-- Joins mortos (não alimentam coluna de saída; mantidos por fidelidade ao original)
LEFT JOIN "bronze"."ts_tipo_tratamento" Trat
    ON Trat.cod_tratamento = Aut.cod_tratamento
LEFT JOIN "bronze"."ts_autorizacao_item_msg" M
    ON M.num_pedido = Aut.num_pedido
   AND M.num_seq_pedido = i.num_seq_pedido
   AND M.num_seq_item = i.num_seq_item
LEFT JOIN prata.beneficiario B
    ON B.num_associado = Aut.num_associado
WHERE M.cod_motivo_glosa = 319
  AND Seq.data_solicitacao = DATE '2026-05-28'
