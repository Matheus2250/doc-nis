-- =============================================================================
-- PEDIDOS POR TIPO DE TRATAMENTO (AUTORIZAÇÕES TMS)
-- Lista pedidos de autorização (TMS/TopSaúde) dos tratamentos 7 e 26, em 13
-- prestadores determinados, que ainda não têm data de internação.
-- Arquivo original documentado: queries\Query's\pedidos por tipo de tratamento.txt
-- Documentação: ..\pedidos_por_tipo_de_tratamento.md
--
-- PARÂMETROS:
--   * Período (hardcoded: (YEAR*100+MONTH da solicitação) >= 202501)
--   * Tipos de tratamento (hardcoded: COD_TRATAMENTO IN (7,26))
--   * 13 prestadores (hardcoded: C.cod_prestador IN (...) — string)
--   * Pedidos sem internação (Aut.data_internacao IS NULL)
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.

SELECT DISTINCT
    YEAR(seq.data_solicitacao) * 100 + MONTH(seq.data_solicitacao) AS AnoMes,
    seq.data_solicitacao,
    Aut.NUM_PEDIDO,
    seq.num_seq_pedido,
    c.cod_prestador,
    c.nome_prestador,
    Trat.nome_tratamento,
    CASE seq.ind_situacao
        WHEN 'A' THEN 'Autorizado'
        WHEN 'E' THEN 'Em Análise'
        WHEN 'N' THEN 'Negado'
        WHEN 'C' THEN 'Cancelado'
        ELSE 'Verificar'
    END AS Situacao,
    CASE
        WHEN Aut.hora_internacao IS NOT NULL
            -- ? formato da concatenação data + hora + ':00' não documentado literalmente
            THEN CAST(CAST(Aut.data_internacao AS VARCHAR) || ' ' || Aut.hora_internacao || ':00' AS TIMESTAMP)
        ELSE CAST(Aut.data_internacao AS DATE) -- ? sem hora, apenas a data
    END AS data_hora_internacao
FROM "bronze"."ts_autorizacao" Aut
LEFT JOIN "bronze"."ts_autorizacao_sequencia" Seq
    ON Aut.num_pedido = Seq.num_pedido
LEFT JOIN "bronze"."ts_prestador_servico" c
    ON Aut.cod_prestador_exec = c.cod_prestador_ts
LEFT JOIN "bronze"."ts_autorizacao_situacao" Sit
    ON Aut.cod_situacao = Sit.cod_situacao -- join morto (nunca selecionado nem filtrado)
LEFT JOIN "bronze"."ts_tipo_tratamento" Trat
    ON Aut.cod_tratamento = Trat.cod_tratamento
WHERE (YEAR(seq.data_solicitacao) * 100 + MONTH(seq.data_solicitacao)) >= 202501
  AND Trat.COD_TRATAMENTO IN (7, 26)
  AND c.cod_prestador IN ('17085225','17093260','17102057','17104769','17110742','17111749','17111757','17111765','17113636','17113644','17113695','17100429','17051703')
  AND Aut.data_internacao IS NULL
