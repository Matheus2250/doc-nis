-- =============================================================================
-- FATURAMENTO DE OPME — AUTORIZAÇÃO TMS × REMESSA (TMS/Inpart)
-- Cruza autorizações de OPME (TMS — ts_autorizacao*) com a remessa faturada
-- (ts_ctm_nr) e o prestador: situação da autorização, valores de contas lidas
-- e total autorizado por pedido/sequência/mês/remessa/fornecedor.
-- Arquivo original documentado: queries\Query's\FATURAMENTO_OPME.txt
-- Documentação: ..\faturamento_opme.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * Nenhum — sem filtro de período/contratado/pedido (aplicar externamente)
-- =============================================================================

-- CTE Autorizacao: agrega o valor total autorizado por
-- pedido + sequência + mês + remessa + fornecedor OPME
WITH Autorizacao AS (
    SELECT
        num_pedido,
        num_seq_pedido,
        mes_ano_ref,
        num_grd,
        cod_fornecedor_opme,
        SUM(val_total) AS valor_total_na_autorizacao
    FROM "bronze"."ts_autorizacao_item"
    WHERE mes_ano_ref IS NOT NULL
      AND num_grd IS NOT NULL
    GROUP BY
        num_pedido,
        num_seq_pedido,
        mes_ano_ref,
        num_grd,
        cod_fornecedor_opme
)

SELECT
    CONCAT(CAST(A.num_pedido AS VARCHAR), '-',
           CAST(A.num_seq_pedido AS VARCHAR)) AS SenhaConvenio,
    CASE S.ind_situacao
        WHEN 'A' THEN 'Autorizado'
        WHEN 'E' THEN 'Em Analise'
        WHEN 'C' THEN 'Cancelado'
        WHEN 'N' THEN 'Negado'
        -- demais (incl. NULL) -> NULL (sem ELSE)
    END AS Situacao,
    S.data_solicitacao,
    S.data_autorizacao,
    S.num_autorizacao,
    A.mes_ano_ref,
    A.num_grd,
    A.cod_fornecedor_opme,
    P.cod_prestador,
    P.nome_prestador,
    CAST(NR.valor_contas_lidas AS DECIMAL(12,2)) AS valor_contas_lidas,
    B.nome_situacao,
    CAST(A.valor_total_na_autorizacao AS DECIMAL(12,2)) AS valor_total_na_autorizacao
FROM Autorizacao A
INNER JOIN "bronze"."ts_ctm_nr" NR
    ON NR.num_grd = A.num_grd
INNER JOIN "bronze"."ts_prestador_servico" P
    ON P.cod_prestador_ts = NR.cod_prestador_ts
LEFT JOIN "bronze"."ts_autorizacao_sequencia" S
    ON S.num_pedido = A.num_pedido
   AND S.num_seq_pedido = A.num_seq_pedido
LEFT JOIN "bronze"."ts_situacao_remessa" B
    ON B.ind_situacao = NR.ind_situacao
-- Nota: nome_situacao NÃO passa por TRANSLATE (conforme documentação)
