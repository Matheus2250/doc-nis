-- =============================================================================
-- ITENS DE AUTORIZAÇÃO PARA SERVIÇOS ESPECÍFICOS (AWS AUTORIZACAO)
-- Lista itens de pedidos de autorização (TMS) para um conjunto fixo de itens
-- médicos, com dados do associado, prestador, tratamento e quantidades
-- solicitadas/liberadas.
-- Documentação: ..\aws_autorizacao.md
-- Arquivo original: queries\Query's\AWS Autorizacao.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * item_medico IN (19 códigos fixos) — hardcoded; revisar a cada demanda
--   * Sem filtro de data/contratado — adicionar dt_solicitacao por período
-- =============================================================================
-- Validado via EXPLAIN (correcoes aplicadas) em 2026-08-08.

SELECT DISTINCT
    Item.num_pedido,
    CAST(Item.num_seq_pedido AS INTEGER) AS num_seq_pedido,
    Item.data_inclusao,
    Item.dt_solicitacao,
    Item.dt_autorizacao,
    YEAR(CAST(Item.dt_solicitacao AS DATE)) AS Ano_solicitacao,   -- ? derivação de data — formato não documentado
    MONTH(CAST(Item.dt_solicitacao AS DATE)) AS Mes_solicitacao,  -- ? idem
    CONCAT(CAST(Aut.num_associado AS VARCHAR), '*') AS CIB,       -- regra: CIB = num_associado + '*'
    CONCAT(CAST(D021.nroinscricao AS VARCHAR), '-', CAST(D021.SeqCliente AS VARCHAR)) AS IDCliente,
    V1.cod_prestador,                -- ? origem do cod_prestador na saída (V1 x Aut) não explicitada no .md
    P.nmefantasia,
    P.nrocidade,
    P.cidade,
    P.uf,
    Aut.ind_carater,
    V1.nom_grupo_tratamento,
    V1.nom_situacao_pedido,
    V1.nom_situacao_seq,
    Item.item_medico,
    Item.nome_item,
    CAST(Item.qtd_solicitada AS INTEGER) AS qtd_solicitada,
    CAST(Item.qtd_liberada AS INTEGER) AS qtd_liberada,
    V1.nome_tratamento,
    V1.carater_atendimento,
    V1.anexo_opme,
    V1.anexo_quimio
FROM "bronze"."ts_autorizacao_item" Item
LEFT JOIN "bronze"."ts_autorizacao" Aut
    ON Item.Num_pedido = Aut.Num_pedido
LEFT JOIN "bronze"."geap_d021_carteira_cliente" D021
    ON CAST(Aut.Num_associado AS VARCHAR) = CAST(D021.NroCarteira AS VARCHAR)
LEFT JOIN "bronze"."geap_d030_cliente" D030
    ON D021.nroinscricao = D030.nroinscricao
   AND D021.SeqCliente = D030.SeqCliente
LEFT JOIN prata.ts_v1_autorizacao V1
    ON V1.num_pedido = Aut.num_pedido
-- join PS01 (geap_ps01_servico) removido: tabela nao tem coluna item_medico
-- (colunas reais: nroservico, nmeservico, nrotabservico...) e o join era morto
-- (nenhuma coluna usada) — nao altera o resultado.
LEFT JOIN "bronze"."geap_d024_contratado" P
    ON CAST(V1.cod_prestador AS INTEGER) = P.nrocontratado
WHERE Item.item_medico in ('30101271','30101972','31002218','31002390','30301220','30401054','30401070','30501342','30501369','30602033','30602114','30602327','30602351','31009050','30301165','30301181','30907136','30907144','30907152')
-- Sem filtro de data/contratado — hardcoded lista de 19 códigos
-- Para período: AND Item.dt_solicitacao >= DATE 'AAAA-MM-DD'
