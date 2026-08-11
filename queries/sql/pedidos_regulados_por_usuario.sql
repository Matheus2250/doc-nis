-- =============================================================================
-- PEDIDOS REGULADOS POR USUÁRIO
-- Itens de pedidos de autorização (regulação TMS) em que um usuário foi o
-- último a alterar, com situação do pedido/item, dados do beneficiário, datas
-- do fluxo e valor negociado — auditoria de produtividade por regulador.
-- Arquivo original documentado: queries\Query's\Pedidos regulados por usuário.txt
-- Documentação: ..\pedidos_regulados_por_usuario.md
--
-- PARÂMETROS:
--   * Usuário (hardcoded: 'G.STELA.CARVALHO') — comparação com UPPER
--   * Período (hardcoded: YEAR(data_inclusao) >= 2025)
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.

SELECT DISTINCT
    Sit.nom_situacao AS SitPedido,
    CASE Aut_Item.ind_situacao
        WHEN 'A' THEN 'Autorizado'
        WHEN 'C' THEN 'Cancelado'
        WHEN 'N' THEN 'Negado'
        WHEN 'E' THEN 'Em Análise'
        ELSE 'Verificar'
    END AS Sit_Item,
    Aut.Nro_Pedido,
    Aut_Item.num_seq_pedido AS SeqPedido,
    Aut_Item.num_seq_item AS SeqItem,
    Aut_Item.qtd_solicitada,
    Aut_Item.qtd_liberada AS Qtd_Liberada, -- qtd_liberada não existe em ts_autorizacao_liberacao (schema real); fonte: ts_autorizacao_item
    Aut_Item.item_medico AS NroServico, -- NroServico não existe em ts_autorizacao_item (schema real); fonte: item_medico (código do serviço)
    UPPER(Aut_Item.nome_item) AS NmeServico, -- NmeServico não existe em ts_autorizacao_item (schema real); fonte: nome_item
    Aut_Item.num_autorizacao AS Nro_Autorizacao, -- num_autorizacao não existe em ts_autorizacao (schema real); fonte: ts_autorizacao_item
    UPPER(COALESCE(Aut_Item.usuario_altera, Item_2.usuario_altera)) AS Nme_Usuario,
    TSV1.uf AS UF, -- UF não existe em ts_autorizacao_grupo_ocorrencia (schema real); fonte: prata.ts_v1_autorizacao
    Aut.Nme_Solicitante,
    Aut.nme_associado,
    Aut.Nro_Associado,
    Aut.Ind_sexo,
    Aut.Dta_Nascimento,
    Aut.Dta_Solicitacao,
    Aut.Dta_autorizacao,
    Aut_Lib.dt_liberacao,
    Aut.data_internacao AS Dta_internacao, -- Dta_internacao não existe em ts_autorizacao_item (schema real); fonte: ts_autorizacao.data_internacao
    Aut_Item.data_realizacao AS Dta_Realizacao,
    Aut_Item.val_item_neg AS Vlr_Negociado -- Vlr_Negociado não existe em ts_autorizacao_item (schema real); fonte: val_item_neg
FROM "bronze"."ts_autorizacao" Aut
INNER JOIN "bronze"."ts_autorizacao_item" Aut_Item
    ON Aut.num_pedido = Aut_Item.num_pedido
-- LEFT JOIN "bronze"."ts_autorizacao_grupo_ocorrencia" c
--     ON c.num_pedido = Aut.num_pedido -- join morto: sem coluna UF no schema real (documentado no .md como fonte provável)
LEFT JOIN "bronze"."ts_autorizacao_situacao" Sit
    ON Aut.cod_situacao = Sit.cod_situacao
LEFT JOIN "prata"."ts_v1_autorizacao" TSV1
    ON TSV1.num_pedido = Aut.num_pedido
   AND TSV1.num_seq_pedido = Aut_Item.num_seq_pedido
LEFT JOIN (
    SELECT
        num_pedido,
        num_seq_pedido,
        MAX(dt_liberacao) AS dt_liberacao
    FROM "bronze"."ts_autorizacao_liberacao"
    -- WHERE num_pedido = '6829625' -- filtro comentado no original
    GROUP BY num_pedido, num_seq_pedido
) Aut_Lib
    ON Aut_Lib.num_pedido = Aut.num_pedido
   AND Aut_Lib.num_seq_pedido = Aut_Item.num_seq_pedido
LEFT JOIN (
    SELECT num_pedido, usuario_altera
    FROM "bronze"."ts_autorizacao_item"
    WHERE num_seq_item = 1 AND num_seq_pedido = 1
) Item_2
    ON Item_2.num_pedido = Aut_Item.num_pedido
WHERE UPPER(COALESCE(Aut_Item.usuario_altera, Item_2.usuario_altera)) = 'G.STELA.CARVALHO'
  AND YEAR(CAST(Aut_Item.data_inclusao AS DATE)) >= 2025
