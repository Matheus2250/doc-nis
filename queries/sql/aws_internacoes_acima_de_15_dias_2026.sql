-- =============================================================================
-- INTERNAÇÕES ACIMA DE 15 DIAS (2026, ativas e encerradas)
-- Lista internações com mais de 15 dias de permanência relacionadas a 2026:
-- bloco 1 — iniciadas em 2026; bloco 2 — iniciadas antes de 2026 ainda em curso
-- ou com alta em 2026. Com endereço completo do beneficiário e do titular.
-- Documentação: ..\aws_internacoes_acima_de_15_dias_2026.md
-- Arquivo original: queries\Query's\AWS - INTERNAÇÕES ACIMA DE 15 DIAS 2026.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS (hardcoded):
--   * Item.ind_situacao = 'A' e Item.num_seq_pedido = 1
--   * Trat.ind_internado = 'S' e Trat.cod_tipo_regime <> 3
--   * YM >= 202601 (bloco 1) / YM < 202601 + alta em 2026 ou NULL (bloco 2)
--   * Contas.ind_tipo_alta IN (22 códigos) — INNER JOIN
--   * DIAS_INTERNADO >= 15
--   * Comentados: NUM_PEDIDO = '8100776' e LEFT JOIN ts_v1_autorizacao
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
-- BLOCO 1 — internações iniciadas em 2026
SELECT
    Aut.NUM_PEDIDO,
    -- Aut.ua_proprietaria AS UA, -- removido: ts_autorizacao nao possui a coluna
    Aut.num_associado AS CIB,
    B.nmecliente AS BENEFICIARIO,            -- ? nome do beneficiário não documentado no .md
    B.idadeatual AS IDADE,
    B.nmeplano AS PLANO,
    B.tipobeneficiario AS TIPO_BENEFICIARIO,       -- ? colunas de beneficiário não documentadas no .md
    B.logradouro AS LOGRADOURO, B.numero AS NUMERO, B.bairro AS BAIRRO, B.complemento AS COMPLEMENTO, B.nmecidade AS CIDADE, B.ufresidencia AS UF,
    B.logradourotitular AS LOGRADOURO_TITULAR, B.numerotitular AS NUMERO_TITULAR, B.bairrotitular AS BAIRRO_TITULAR, B.complementotitular AS COMPLEMENTO_TITULAR,
    B.nmecidadetitular AS CIDADE_TITULAR, B.ufresidenciatitular AS UF_TITULAR,
    Trat.nome_tratamento AS TIPO_INTERNACAO,
    Aut.data_internacao AS DATA_INTERNACAO,
    COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta) AS DATA_ALTA,  -- 3 fontes de alta
    date_diff('day',
        CAST(Aut.data_internacao AS date),
        CAST(COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta, current_date) AS date)
    ) AS DIAS_INTERNADO  -- current_date entra no cálculo — internados ativos contam até hoje
FROM "bronze"."ts_autorizacao" Aut
LEFT JOIN "bronze"."ts_autorizacao_item" Item
    ON Aut.num_pedido = Item.Num_pedido
-- LEFT JOIN "bronze"."ts_autorizacao_situacao" Sit -- join morto removido
--     ON Aut.cod_situacao = Sit.Cod_situacao
LEFT JOIN "bronze"."ts_tipo_tratamento" Trat
    ON Aut.cod_tratamento = Trat.cod_tratamento
INNER JOIN "bronze"."ts_ctm_nr_contas" Contas
    ON Aut.Num_pedido = Contas.Num_pedido
   AND Contas.ind_tipo_alta IN (14, 41, 63, 64, 72, 12, 16, 42, 43, 65, 66, 74, 11, 32, 62, 67, 15, 19, 51, 61, 77, 81)
-- LEFT JOIN "prata"."faturamento_consolidado" F -- join morto removido
--     ON CAST(F.nrogsp AS DOUBLE) = (Contas.cod_ts_conta + 6000000000)
-- LEFT JOIN "bronze"."ts_tipo_alta" Alta -- join morto removido
--     ON Aut.cod_tipo_alta = Alta.cod_tipo_alta
LEFT JOIN "bronze"."geap_rt002_auditoria_internacao_direta" AltaApp
    ON CAST(AltaApp.nrogspsolicitacao AS varchar) = Aut.num_pedido
-- LEFT JOIN "bronze"."ts_tipo_alta" Alta2 -- join morto removido
--     ON AltaApp.nrotipomotivoaltamedica = Alta2.cod_tipo_alta
LEFT JOIN "prata"."beneficiario" B
    ON Aut.num_associado = B.num_associado
WHERE Item.ind_situacao = 'A'
  AND Item.num_seq_pedido = 1
  AND Aut.data_internacao IS NOT NULL
  AND Trat.ind_internado = 'S'
  AND (YEAR(Aut.data_internacao) * 100 + MONTH(Aut.data_internacao)) >= 202601  -- hardcoded — início em 2026
  AND Trat.cod_tipo_regime <> 3
  AND date_diff('day',
        CAST(Aut.data_internacao AS date),
        CAST(COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta, current_date) AS date)
      ) >= 15  -- permanência mínima
-- AND Aut.NUM_PEDIDO = '8100776'
-- LEFT JOIN prata.ts_v1_autorizacao (desativado)

UNION ALL

-- BLOCO 2 — iniciadas antes de 2026, ainda em curso ou com alta em 2026
SELECT
    Aut.NUM_PEDIDO,
    -- Aut.ua_proprietaria AS UA, -- removido: ts_autorizacao nao possui a coluna
    Aut.num_associado AS CIB,
    B.nmecliente AS BENEFICIARIO,
    B.idadeatual AS IDADE,
    B.nmeplano AS PLANO,
    B.tipobeneficiario AS TIPO_BENEFICIARIO,
    B.logradouro AS LOGRADOURO, B.numero AS NUMERO, B.bairro AS BAIRRO, B.complemento AS COMPLEMENTO, B.nmecidade AS CIDADE, B.ufresidencia AS UF,
    B.logradourotitular AS LOGRADOURO_TITULAR, B.numerotitular AS NUMERO_TITULAR, B.bairrotitular AS BAIRRO_TITULAR, B.complementotitular AS COMPLEMENTO_TITULAR,
    B.nmecidadetitular AS CIDADE_TITULAR, B.ufresidenciatitular AS UF_TITULAR,
    Trat.nome_tratamento AS TIPO_INTERNACAO,
    Aut.data_internacao AS DATA_INTERNACAO,
    COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta) AS DATA_ALTA,  -- sem current_date na coluna de exibição
    date_diff('day',
        CAST(Aut.data_internacao AS date),
        CAST(COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta, current_date) AS date)
    ) AS DIAS_INTERNADO
FROM "bronze"."ts_autorizacao" Aut
LEFT JOIN "bronze"."ts_autorizacao_item" Item
    ON Aut.num_pedido = Item.Num_pedido
-- LEFT JOIN "bronze"."ts_autorizacao_situacao" Sit -- join morto removido
--     ON Aut.cod_situacao = Sit.Cod_situacao
LEFT JOIN "bronze"."ts_tipo_tratamento" Trat
    ON Aut.cod_tratamento = Trat.cod_tratamento
INNER JOIN "bronze"."ts_ctm_nr_contas" Contas
    ON Aut.Num_pedido = Contas.Num_pedido
   AND Contas.ind_tipo_alta IN (14, 41, 63, 64, 72, 12, 16, 42, 43, 65, 66, 74, 11, 32, 62, 67, 15, 19, 51, 61, 77, 81)
-- LEFT JOIN "prata"."faturamento_consolidado" F -- join morto removido
--     ON CAST(F.nrogsp AS DOUBLE) = (Contas.cod_ts_conta + 6000000000)
-- LEFT JOIN "bronze"."ts_tipo_alta" Alta -- join morto removido
--     ON Aut.cod_tipo_alta = Alta.cod_tipo_alta
LEFT JOIN "bronze"."geap_rt002_auditoria_internacao_direta" AltaApp
    ON CAST(AltaApp.nrogspsolicitacao AS varchar) = Aut.num_pedido
-- LEFT JOIN "bronze"."ts_tipo_alta" Alta2 -- join morto removido
--     ON AltaApp.nrotipomotivoaltamedica = Alta2.cod_tipo_alta
LEFT JOIN "prata"."beneficiario" B
    ON Aut.num_associado = B.num_associado
WHERE Item.ind_situacao = 'A'
  AND Item.num_seq_pedido = 1
  AND Aut.data_internacao IS NOT NULL
  AND Trat.ind_internado = 'S'
  AND (YEAR(Aut.data_internacao) * 100 + MONTH(Aut.data_internacao)) < 202601  -- hardcoded — início antes de 2026
  AND (COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta) >= DATE '2026-01-01'
       OR COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta) IS NULL)  -- alta em 2026 ou sem alta
  AND Trat.cod_tipo_regime <> 3
  AND date_diff('day',
        CAST(Aut.data_internacao AS date),
        CAST(COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta, current_date) AS date)
      ) >= 15  -- permanência mínima
-- AND Aut.NUM_PEDIDO = '8100776'
-- LEFT JOIN prata.ts_v1_autorizacao (desativado)
