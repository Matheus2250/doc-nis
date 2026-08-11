-- =============================================================================
-- GUIAS TRATAMENTO SERIADO — PAINEL ATENÇÃO À SAÚDE (CAMADA PRATA)
-- Extrai os itens de guias do programa Tratamento Seriado a partir de
-- prata.faturamento_consolidado, no formato de fato estrela (sk_*). Mesma lista
-- de 16 serviços do FATO_TRATAMENTO_SERIADO T-SQL.
-- Arquivo documentado: ..\painel_atencao_a_saude_guias_tratamento_seriado.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: Presto/Athena — fonte única: prata.faturamento_consolidado
-- OBSERVAÇÕES:
--   * Uma linha por item de GSP; sessões do mesmo serviço na mesma guia geram
--     linhas separadas (somar qtdservico sem DISTINCT nrogsp duplica).
--   * Lista deve permanecer sincronizada com a do FATO_TRATAMENTO_SERIADO (T-SQL).
-- =============================================================================

SELECT
    nroua            AS sk_localizacao,   -- chave da dimensão localização
    ua,                                  -- sigla/UF da Unidade de Atendimento
    nroinscricao,
    seqcliente,
    idcliente        AS sk_beneficiario,  -- "nroinscricao-seqcliente"
    nrocontratado    AS sk_prestador,
    nroservico       AS sk_servico,
    dtaquitada,
    nrogsp,
    dtaatendimento,
    vlrcalculado,
    qtdinformada     AS qtdservico,       -- quantidade informada (sessões)
    qtdpaga                               -- quantidade paga
FROM prata.faturamento_consolidado
WHERE nroservico IN (
    -- TODO: preencher os 16 códigos de tratamento seriado (faixas
    --        9787xxxx/9792xxxx/9793xxxx; faixa 97870803 ... 97930180) —
    --        lista idêntica à do FATO_TRATAMENTO_SERIADO
    --        (painel_atencao_a_saude_fato_tratamento_seriado.sql)
    97870803,
    -- ? demais códigos não documentados individualmente no .md
    97930180
)
  AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
  AND vlrcalculado > 0                     -- exclui itens sem valor calculado
