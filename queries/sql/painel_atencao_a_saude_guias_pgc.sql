-- =============================================================================
-- GUIAS PGC — PROGRAMA DE GERENCIAMENTO DE CRÔNICOS (PAINEL ATENÇÃO À SAÚDE — PRATA)
-- Extrai os itens de guias do programa PGC a partir de prata.faturamento_consolidado,
-- no formato de fato estrela (sk_*). Mesma lista de 34 serviços do FATO_PGC T-SQL.
-- Arquivo documentado: ..\painel_atencao_a_saude_guias_pgc.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: Presto/Athena — fonte única: prata.faturamento_consolidado
-- OBSERVAÇÕES:
--   * Uma linha por item de GSP (sem agregação).
--   * Lista deve permanecer sincronizada com a do FATO_PGC (T-SQL) — as janelas
--     de data diferem (2017 vs 2021).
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
WHERE nroservico IN (
    -- TODO: preencher os 34 códigos PGC (faixas 978xxxxx/979xxxxx, incl.
    --        97860115/97880060; faixa 97890014 ... 97960209) — lista idêntica
    --        à do FATO_PGC (painel_atencao_a_saude_fato_pgc.sql)
    97890014,
    -- ? demais códigos não documentados individualmente no .md
    97960209
)
  AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
  AND vlrcalculado > 0                     -- exclui itens sem valor calculado
