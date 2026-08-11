-- =============================================================================
-- GUIAS HIPERDIA — PAINEL ATENÇÃO À SAÚDE (CAMADA PRATA)
-- Extrai os itens de guias do programa Hiperdia (hipertensão e diabetes) a
-- partir de prata.faturamento_consolidado, no formato de fato estrela (sk_*).
-- Arquivo documentado: ..\painel_atencao_a_saude_guias_hiperdia.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: Presto/Athena — fonte única: prata.faturamento_consolidado
-- OBSERVAÇÕES:
--   * Única query do lote com teto dinâmico CURRENT_DATE (resultado varia
--     diariamente; fixar a data para reproduzibilidade).
--   * O código 97060046 consta também na lista de Auxílio Financeiro.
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
    qtdinformada     AS qtdservico,       -- quantidade informada
    qtdpaga                               -- quantidade paga
FROM prata.faturamento_consolidado
WHERE nroservico IN (                     -- lista Hiperdia (11 códigos, documentada)
    97850012,
    97850322,
    97850330,
    97850446,
    97960179,
    97960187,
    98920006,
    98920014,
    98920022,
    98920030,
    97060046                               -- também pertence à lista de Auxílio Financeiro
)
  AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
  AND vlrcalculado > 0                     -- exclui itens sem valor calculado
