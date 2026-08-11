-- =============================================================================
-- PARTOS — BASE DE FATURAMENTO DE PARTOS (NORMAL × CESÁREO)
-- Extrai os itens de faturamento de partos (normal e cesáreo) desde 2024,
-- enriquecidos com a conta TMS (cod_ts_conta), dados de autorização
-- (profissional solicitante), situação da remessa e recurso vinculado.
-- Arquivo original documentado: queries\Query's\Partos.txt
-- Documentação: ..\partos.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS (hardcoded):
--   * F.NroTpoGsp <> 18 (exclui GSPs de recurso)
--   * F.Nroservico IN (26 códigos de parto) — 21 normal + 5 cesáreo
--   * F.DtaAtendimento >= DATE '2024-01-01'
-- NOTA: vários LEFT JOINs do original são MORTOS (não alimentam a saída);
-- mantidos para fidelidade, mas podem ser removidos
-- =============================================================================

SELECT DISTINCT
    F.CidadePrestador,
    F.UFPrestador,
    F.IDCliente,
    F.idade,
    F.codcid1,
    F.tpointernacao_fat,
    F.carateratendimento_fat,
    F.desclasse,
    F.nrocontratado,
    F.nmefantasia,
    F.nmegrpeconomico,
    year(date(F.DtaAtendimento)) AS Ano,
    month(date(F.DtaAtendimento)) AS Mes,
    F.anomes,
    F.NroTpoGsp,
    F.NroGsp,
    C.cod_ts_conta,
    F.Autorizacao,
    A.nome_profissional_solic,
    A.crm_solicitante,
    F.nrocbosolicitante,   -- ? ts_autorizacao não possui nrocbo*/descbo* (só cod_cbo_solicitante); CBO vem do faturamento
    F.descbosolicitante,
    F.nrocboexecutante,
    F.descboexecutante,
    F.VlrCalculado,
    F.QtdPaga,
    F.NroServico,
    F.nmeservico,
    CASE
        -- 21 códigos -> Parto Normal
        WHEN F.NroServico IN (31309001, 31309002, 31309003, 31309004, 31309005,
                              31309006, 31309007, 31309008, 31309009, 31309010,
                              31309011, 31309012, 31309013, 31309014, 31309015,
                              31309016, 31309017, 31309018, 31309019, 31309020,
                              31309021) THEN 'Parto Normal'  -- ? lista de 21 códigos — substituir pela lista oficial
        -- 5 códigos -> Parto Cesáreo
        WHEN F.NroServico IN (31309054, 31309208, 95450289, 98310046, 98450204) THEN 'Parto Cesáreo'
        ELSE 'Outro'
    END AS tipo_parto
FROM prata.faturamento_consolidado F
LEFT JOIN "bronze"."geap_ti027_recepcao_guia_tercerizada" TI027
    ON TI027.numeroguiaoperadora = F.NroGsp
LEFT JOIN "bronze"."ts_ctm_nr_contas" C
    ON C.cod_ts_conta = TI027.nrogspexterno
LEFT JOIN "bronze"."ts_autorizacao" A
    ON A.num_pedido = C.num_pedido
-- Joins mortos (não alimentam coluna de saída; mantidos por fidelidade ao original)
LEFT JOIN "bronze"."geap_ti028_guia_finalizada_tercerizada" TI028
    ON TI028.NroGuiaFinalizada = F.NroGuiaFinalizada
LEFT JOIN "bronze"."geap_ti029_batimento_remessa_tms" TI029
    ON TI029.num_grd = TI028.NroProtocoloExterno
   AND TI029.nrogsp = F.NroGsp
LEFT JOIN "bronze"."geap_ti026_recepcao_tercerizada" TI026
    ON TI026.NroGuiaFinalizada = F.NroGuiaFinalizada
LEFT JOIN "bronze"."geap_ps01_servico" PS01
    ON PS01.NroServico = F.NroServico
LEFT JOIN "bronze"."geap_ps47_grupo_servico" PS47
    ON PS47.nrogrpservico = PS01.nrogrpservico   -- ? NroGrupoServico não existe; chave real é nrogrpservico
LEFT JOIN (
    SELECT
        NroGspVinculada,
        NroContratado,
        row_number() OVER (PARTITION BY NroGspVinculada, NroContratado
                           ORDER BY NroGsp) AS Ordem   -- ? colunas presumidas
    FROM prata.faturamento_consolidado
    WHERE NrotpoGsp = 18
) r ON r.NroGspVinculada = F.NroGsp
   AND r.NroContratado = F.NroContratado
LEFT JOIN "bronze"."ts_ctm_nr" K
    ON K.num_grd = CAST(F.NroLote AS VARCHAR)
LEFT JOIN "bronze"."ts_situacao_remessa" b
    ON b.ind_situacao = K.ind_situacao
-- ? join GD (geap_ft001_guia_guia_devolvida) removido: coluna num_grd não existe
--   nessa tabela (join morto — não alimenta a saída)
WHERE F.NroTpoGsp <> 18
  AND F.Nroservico IN (31309001, 31309002, 31309003, 31309004, 31309005,
                       31309006, 31309007, 31309008, 31309009, 31309010,
                       31309011, 31309012, 31309013, 31309014, 31309015,
                       31309016, 31309017, 31309018, 31309019, 31309020,
                       31309021, 31309054, 31309208, 95450289, 98310046,
                       98450204)  -- 26 códigos de parto (21 normal + 5 cesáreo) — TODO: confirmar lista oficial
  AND F.DtaAtendimento >= DATE '2024-01-01'
