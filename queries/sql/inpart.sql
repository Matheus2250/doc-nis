-- =============================================================================
-- INPART — COTAÇÕES, PEDIDOS E HISTÓRICOS DE OPME (BASE ANALÍTICA)
-- Extrai a base analítica da plataforma Inpart (OPME): cotação, hospital,
-- pedido e histórico da cotação — por beneficiário, senha de convênio e mês,
-- com status agrupado e modalidade normalizada.
-- Arquivo original documentado: queries\Query's\Inpart.txt
-- Documentação: ..\inpart.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
-- ATENÇÃO: as tabelas brutas inpart_* não existem no bronze; o domínio é
-- espelhado pelas views inpart_vw_geap_* (ver bronze\inpart\README.md) —
-- substituídas nesta reconstrução.
--
-- PARÂMETROS:
--   * Nenhum — filtro por beneficiário comentado (WHERE c.senhaconvenio = '...')
--   * Sem filtro de data: varre as views inpart_* inteiras
-- =============================================================================

SELECT DISTINCT
    c.chavecotacao            AS c_chavecotacao,
    c.numerocotacao           AS c_numerocotacao,
    c.idcliente               AS c_idhospital,
    h.nome                    AS h_nomehospital,
    h.uf                      AS h_ufhospital,
    c.codigoassociado         AS c_codbenef,
    c.paciente                AS c_nomebenef,
    c.senhaconvenio           AS c_senhaconvenio,
    c.datacirurgia            AS c_datacirurgia,
    format_datetime(from_iso8601_timestamp(c.datacotacao), 'yyyy-MM-dd HH:mm:ss') AS c_datacotacao,
    format_datetime(from_iso8601_timestamp(c.datacotacao), 'yyyyMM') AS AnoMes,
    c.status                  AS c_status,
    CASE
        WHEN TRIM(c.status) IN ('Pendente de Documentação', 'Edição', 'Aberta') THEN 'A iniciar'
        WHEN TRIM(c.status) IN ('Sem Continuidade', 'Cancelada', 'Descontinuada') THEN 'Cancelada'
        WHEN TRIM(c.status) IN ('Análise de Compras', 'Consenso TRUE', 'Em Análise Técnica Buco',
                                'Em Análise Técnica OPME', 'Consenso GRA') THEN 'Em Análise'
        WHEN TRIM(c.status) IN ('Cotação Finalizada', 'Encerrada') THEN 'Encerrada'
        ELSE TRIM(c.status)
    END AS c_status_agrupado,
    c.modalidadecotacao       AS c_modalidadecotacao,
    COALESCE(NULLIF(TRIM(c.modalidadecotacao), ''), 'Pendente') AS c_modalidadecotacaoa,
    c.submodalidadecotacao    AS c_submodalidadecotacao,
    COALESCE(NULLIF(TRIM(c.submodalidadecotacao), ''), 'Pendente') AS c_submodalidadecotacaoa,
    c.procedimentos           AS c_procedimentos,
    c.cid_10                  AS c_cid_10,
    c.tipocirurgia            AS c_tipocirurgia,
    c.equipe                  AS c_equipe,
    c.tipo                    AS c_tipo,
    c.liminar                 AS c_liminar,
    c.nip                     AS c_nip,
    c.geapresolve             AS c_geapresolve,
    c.buco                    AS c_buco,
    c.pacienteinternado       AS c_pacienteinternado,
    p.chavepedido             AS p_chavepedido,
    p.status                  AS p_status,
    p.datastatus              AS p_datastatus,
    p.datapedidogerado        AS p_datapedidogerado,
    p.qtditens                AS p_qtditens,
    p.poscirurgico            AS p_poscirurgico,
    p.classificacaopedido     AS p_classificacaopedido,
    hc.idcotacao              AS hc_idcotacao,
    hc.idusuario              AS hc_idusuario,
    hc.nmusuario              AS hc_nmusuario,
    hc.dtcotacao              AS hc_dtcotacao,
    hc.dthist                 AS hc_dthist,
    hc.acao                   AS hc_acao,
    hc.status                 AS hc_status,
    NULL AS hc_distribuidor,      -- TODO: não exposto na view inpart_vw_geap_cotacao_historico;
                                  -- distribuidor da ação não documentado na view
    hc.fabricante             AS hc_fabricante,
    NULL AS hc_vlpreconegociado  -- TODO: não exposto na view; valor negociado por item em
                                 -- inpart_vw_geap_cotacao_item.valornegociado (não por ação)
FROM "bronze"."inpart_vw_geap_cotacao" c
LEFT JOIN "bronze"."inpart_vw_geap_pedido" p
    ON p.chavecotacao = c.chavecotacao
LEFT JOIN "bronze"."inpart_vw_geap_cotacao_historico" hc
    ON CONCAT(CAST(hc.idcotacao AS VARCHAR), '-',
              CAST(hc.idcliente AS VARCHAR), '-',
              CAST(hc.idseguradora AS VARCHAR)) = c.chavecotacao
LEFT JOIN "bronze"."inpart_vw_geap_hospital" h
    ON h.idcliente = c.idcliente
-- join inpart_histpedidodistr removido (join morto, colunas comentadas no original — ver .md §5/§9.1)
-- WHERE c.senhaconvenio = '7948574-1'    -- descomentar para demanda pontual
ORDER BY hc_nmusuario
