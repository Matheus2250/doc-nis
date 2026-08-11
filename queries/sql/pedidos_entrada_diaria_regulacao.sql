-- =============================================================================
-- PEDIDOS DE ENTRADA DIÁRIA — Automático × Regulado (Painel de Regulação)
-- Lista os pedidos de autorização que entram por dia, discriminados por pedido
-- e sequência, classificados em "Automático" (Ação Automática) ou "Regulado"
-- (Regulação) via prata.ts_v1_autorizacao.atuacao_pedido.
-- Documentação: ..\pedidos_entrada_diaria_regulacao.md
--
-- NOVO — criado para a demanda de nova aba do painel de regulação (BI).
-- Solicitante: Lucas Vitorio (GRA).
-- Validado via EXPLAIN em 2026-08-07; valores de atuacao_pedido confirmados
-- por amostragem real (GROUP BY) na mesma data.
--
-- PARÂMETROS (ajustar por demanda):
--   * Janela de datas em WHERE data_soliticao_seq (bloco 2)
--   * Dia único em WHERE data_soliticao_seq = DATE '...' (bloco 1, detalhe)
-- =============================================================================

-- =============================================================================
-- BLOCO 1 — DETALHE (grão: pedido + sequência) — drill-down da aba do painel
-- =============================================================================
SELECT
    date(data_soliticao_seq)                          AS dia,
    num_pedido,
    num_seq_pedido,
    atuacao_pedido,
    CASE
        WHEN atuacao_pedido = 'Ação Automática' THEN 'Automático'
        WHEN atuacao_pedido = 'Regulação'       THEN 'Regulado'
        ELSE 'Não classificado'
    END                                                 AS classificacao,
    nom_situacao_pedido,
    nom_situacao_seq,
    nome_tratamento,
    nom_grupo_tratamento,
    carater_atendimento,
    nome_associado,
    cod_prestador,
    nome_prestador,
    uf
FROM prata.ts_v1_autorizacao
WHERE data_soliticao_seq = DATE '2026-08-07'          -- trocar pelo dia da demanda/parâmetro do painel
ORDER BY num_pedido, num_seq_pedido;

-- =============================================================================
-- BLOCO 2 — RESUMO DIÁRIO (grão: dia) — indicadores/cards da aba do painel
-- =============================================================================
SELECT
    date(data_soliticao_seq)                                                              AS dia,
    COUNT(DISTINCT num_pedido)                                                             AS qtd_pedidos,
    COUNT(*)                                                                                AS qtd_sequencias,
    COUNT(DISTINCT CASE WHEN atuacao_pedido = 'Ação Automática' THEN num_pedido END)        AS pedidos_automaticos,
    COUNT(CASE WHEN atuacao_pedido = 'Ação Automática' THEN 1 END)                          AS sequencias_automaticas,
    COUNT(DISTINCT CASE WHEN atuacao_pedido = 'Regulação' THEN num_pedido END)              AS pedidos_regulados,
    COUNT(CASE WHEN atuacao_pedido = 'Regulação' THEN 1 END)                                AS sequencias_reguladas,
    COUNT(DISTINCT CASE
            WHEN atuacao_pedido NOT IN ('Ação Automática', 'Regulação') OR atuacao_pedido IS NULL
            THEN num_pedido END)                                                            AS pedidos_nao_classificados
FROM prata.ts_v1_autorizacao
WHERE data_soliticao_seq >= DATE '2026-01-01'          -- início da janela do painel (ajustar)
  AND data_soliticao_seq <= current_date               -- protege contra datas corrompidas (ver §9 do .md)
GROUP BY 1
ORDER BY 1;
