-- =============================================================================
-- GUIAS DE INTERNAÇÃO DOMICILIAR — GUIAS ID (PAINEL ATENÇÃO À SAÚDE — PRATA)
-- Extrai os itens de guias de internação domiciliar a partir de
-- prata.faturamento_consolidado (filtro por tipo e regime de internação), no
-- formato de fato estrela (sk_*), com atributos de autorização/internação.
-- Arquivo documentado: ..\painel_atencao_a_saude_guias_id.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: Presto/Athena — fonte única: prata.faturamento_consolidado
-- OBSERVAÇÕES:
--   * Recorte por atributo da GSP (_reg), NÃO por lista de procedimento.
--   * SEM filtro vlrcalculado > 0: itens com valor zero entram no resultado.
--   * No original, dtabasecalculo e nrotpogsp apareciam DUPLICADAS no SELECT
--     (inofensivo); mantidas uma única vez aqui.
-- =============================================================================

SELECT
    anomes                 AS anomesatendimento,   -- ano-mês do atendimento (AAAAMM)
    nrogsp,
    autorizacao            AS nroautorizacao,
    nrocontratado          AS sk_prestador,
    nroua                  AS sk_localizacao,
    nrotpogsp,                                   -- tipo da GSP
    nrocartao,
    nroinscricao,
    seqcliente,
    idcliente              AS sk_beneficiario,    -- "nroinscricao-seqcliente"
    dtabasecalculo,                              -- data base do cálculo
    dtaquitada,
    dtaatendimento,
    nroservico             AS sk_servico,
    qtdinformada           AS qtdservico,         -- quantidade informada
    qtdpaga,                                     -- quantidade paga
    vlrcalculado,
    vlrparticipacao,
    nrosenhaautorizacaomae,                      -- senha da autorização mãe (hierarquia)
    nroregimeinternacao_reg,                     -- regime (3 = domiciliar)
    nrotpointernacao_reg                         -- tipo (1 = internação)
FROM prata.faturamento_consolidado
WHERE nrotpointernacao_reg = 1     -- ? Internação (comentário no arquivo original)
  AND nroregimeinternacao_reg = 3  -- ? Regime domiciliar
  AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
-- ? SEM filtro vlrcalculado > 0 — itens sem valor são mantidos de propósito
