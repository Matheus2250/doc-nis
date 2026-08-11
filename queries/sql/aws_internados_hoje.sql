-- =============================================================================
-- INTERNADOS HOJE (ALTA APP + DIÁRIAS)
-- Lista beneficiários internados hoje (internação ativa, sem alta), cruzando a
-- autorização da TMS com três fontes de alta (contas, app e limite de diárias).
-- Documentação: ..\aws_internados_hoje.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Filtro decisivo "internado hoje" está COMENTADO: ativar
--     COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta,
--     AA.data_limite_diarias) IS NULL
--   * Limite de data (AnoMes >= 202501) comentado
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
SELECT DISTINCT
    Aut.Num_pedido AS NUM_PEDIDO,
    Trat.nome_tratamento,
    Aut.data_provavel_internacao,
    -- data_hora_internacao: concatena data + hora quando a hora existe; senão só a data
    CAST(
        CONCAT(date_format(Aut.data_internacao, '%Y-%m-%d'), ' ',
               COALESCE(CONCAT(Aut.hora_internacao, ':00'), '00:00:00'))
        AS TIMESTAMP) AS data_hora_internacao, -- ? formato da concatenação presumido
    COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta,
             AA.data_limite_diarias) AS DtaAlta,
    AA.data_limite_diarias,
    CASE
        WHEN Alta.nome_alta IS NULL AND Aut.data_alta IS NOT NULL THEN 'Alta no Sistema'
        ELSE Alta.nome_alta
    END AS Nome_alta,
    Aut.num_associado,
    Aut.nome_associado,
    Aut.nom_solicitante,
    Prata.Uf,
    Prata.cod_prestador,
    YEAR(Aut.data_internacao) * 100 + MONTH(Aut.data_internacao) AS AnoMes,
    Aut.ind_carater,
    Aut.Ind_sexo
FROM "bronze"."ts_autorizacao" Aut
LEFT JOIN "bronze"."ts_autorizacao_item" Item
    ON Aut.Num_pedido = Item.Num_pedido
-- LEFT JOIN "bronze"."ts_autorizacao_situacao" Sit -- join morto removido: tabela nao possui coluna num_pedido
--     ON Aut.Num_pedido = Sit.Num_pedido
LEFT JOIN "bronze"."ts_tipo_tratamento" Trat
    ON Aut.cod_tratamento = Trat.cod_tratamento
LEFT JOIN prata.ts_v1_autorizacao Prata
    ON Item.Num_pedido = Prata.Num_pedido
LEFT JOIN "bronze"."ts_ctm_nr_contas" Contas
    ON Aut.Num_pedido = Contas.Num_pedido
   AND Contas.ind_tipo_alta IN (14,41,63,64,72,12,16,42,43,65,66,74,11,32,62,67,15,19,51,61,77,81)
LEFT JOIN "bronze"."ts_tipo_alta" Alta
    ON Contas.ind_tipo_alta = Alta.cod_tipo_alta -- ? chave presumida
LEFT JOIN "bronze"."geap_rt002_auditoria_internacao_direta" AltaApp
    ON Aut.Num_pedido = CAST(AltaApp.nrogspsolicitacao AS VARCHAR)
LEFT JOIN "bronze"."ts_autorizacao" AA
    ON Aut.Num_pedido = AA.num_pedido
WHERE Item.ind_situacao = 'A'
  AND Item.num_seq_pedido = 1
  AND Aut.data_internacao IS NOT NULL
  AND Trat.ind_internado = 'S'
  AND Trat.cod_tipo_regime <> 3
  AND Trat.nome_tratamento <> 'INTERNAÇÃO - PSIQUIÁTRICA'
  AND Trat.nome_tratamento <> 'HOSPITAL DIA - PSIQUIÁTRICA'
  -- ? limite de diárias: se faltam mais de 30 dias para vencer, retorna NULL
  AND AA.data_limite_diarias = CASE
      WHEN date_add('day', 30, AA.data_limite_diarias) >= current_date THEN NULL
      ELSE AA.data_limite_diarias
  END -- ? aplicação da regra no WHERE presumida (pode ser via CASE no SELECT)
-- AND Trat.cod_tipo_regime = 1 -- ~73.657 linhas (comentário do autor)
-- AND (YEAR(data_internacao)*100 + MONTH(data_internacao)) >= 202501
-- Filtro decisivo "internado hoje" — ATIVAR para o propósito da query:
-- AND COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta,
--              AA.data_limite_diarias) IS NULL
