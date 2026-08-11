-- =============================================================================
-- GUIAS DE AUXÍLIO FINANCEIRO — PAINEL ATENÇÃO À SAÚDE (CAMADA PRATA)
-- Extrai os itens de guias do programa Auxílio Financeiro a partir de
-- prata.faturamento_consolidado, no formato de fato estrela (sk_*).
-- Arquivo documentado: ..\painel_atencao_a_saude_guias_auxilio_financeiro.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: Presto/Athena — fonte única: prata.faturamento_consolidado
-- OBSERVAÇÕES:
--   * Uma linha por item de GSP (sem agregação).
--   * O código 97060046 pertence também à lista de Hiperdia (sobreposição).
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
    -- TODO: preencher os 65 códigos de Auxílio Financeiro (faixas
    --        97xxxxxx/90xxxxxx/901xxxxx/902xxxxx/903xxxxx; ex.: 97060046,
    --        97030201, ..., 97960098) — conferir paridade com o painel legado
    --        (DWGEAP.GEPROM.FATO_AUXILIO_FINANCEIRO)
    97060046,
    97030201,
    -- ? demais códigos não documentados individualmente no .md
    97960098
)
  AND DATE(dtaatendimento) >= DATE '2021-01-01'   -- hardcoded: janela do painel (sem teto)
  AND vlrcalculado > 0                            -- exclui itens sem valor calculado
