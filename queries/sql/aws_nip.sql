-- =============================================================================
-- LISTA GERAL DE NIPs (Notificações de Intermediação Preliminar - ANS)
-- Base de leitura dos NIPs desde 2023: notificação + detalhamento + dicionários de
-- motivos (principal/complementar) e situação GEAP.
-- Documentação: ..\aws_nip.md
-- Arquivo original: queries\Query's\AWS - NIP.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * NIP001.DtaNotificacao >= date '2023-01-01' (hardcoded — recorte temporal)
-- =============================================================================

SELECT
    NIP001.NroGeapNip,
    NIP001.NroDemanda,
    NIP001.NroProtocolo,
    NIP001.DtaNotificacao,
    NIP007.DtaAtualizacao,                     -- ? coluna de atualização não documentada no .md
    NIP001.NaturezaNip,                        -- ? coluna de natureza não documentada no .md
    NIP007.NroInscricao,
    NIP007.SeqCliente,
    CONCAT(CAST(NIP007.NroInscricao AS VARCHAR), '-', CAST(NIP007.SeqCliente AS VARCHAR)) AS Matricula,  -- padrão inscricao-seq
    NIP007.SglUaBeneficiario,                  -- ? coluna de UA não documentada no .md
    NIP007.NroMtvPrincipal,
    NIP009.DesMtvPrincipal,
    NIP007.NroMtvComplementar,
    NIP011.DesMtvComplementar,
    NIP007.NroLotacaoResponsavel,
    NIP007.SglUaNip,
    NIP007.CodCidadeNip,
    NIP007.NroCarta,
    NIP007.StaLiminar,
    NIP007.DesAssuntoAns,
    NIP007.NroSituacaoGeap,
    NIP025.NmeSituacao
FROM "bronze"."geap_nip001_ans_registro_notificacao" NIP001
JOIN "bronze"."geap_nip007_ans_detalhamento_nip" NIP007
    ON NIP001.NroGeapNip = NIP007.NroGeapNip
LEFT JOIN "bronze"."geap_nip009_ans_motivo_principal_nip" NIP009
    ON NIP007.NroMtvPrincipal = NIP009.NroMtvPrincipal
LEFT JOIN "bronze"."geap_nip011_ans_motivo_complementar_nip" NIP011
    ON NIP007.NroMtvComplementar = NIP011.NroMtvComplementar
LEFT JOIN "bronze"."geap_nip025_ans_status_nip_geap" NIP025
    ON NIP007.NroSituacaoGeap = NIP025.NroSitucaoGeap  -- typo no schema — grafia exata do SQL
WHERE NIP001.DtaNotificacao >= date '2023-01-01'  -- hardcoded — recorte temporal
-- Sem filtro de situação/motivo (base de leitura) — filtrar externamente
-- ORDER BY NroGeapNip
