-- =============================================================================
-- FATURAMENTO DE LABORATÓRIOS (2024+, classe 21) com GRUPO ECONÔMICO
-- Análise do faturamento de laboratórios (contratados da classe 21) desde 2024,
-- por GSP/item, com valores informado/calculado/glosa, classificação SIP e grupo
-- econômico do laboratório (via raiz de CNPJ).
-- Documentação: ..\aws_laboratorios.md
-- Arquivo original: queries\Query's\AWS - Laboratórios.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS (hardcoded):
--   * YEAR(NIS.DtaAtendimento) >= 2024 (não-sargável)
--   * D045.NroClasse = 21
--   * Comentados: PR166.GrupoEconomicoId IN ('6','10','12'), NroRegInternacao IS NOT NULL,
--     CASE FT002 (caráter) e GS11.tTxt (exigem joins que não existem no FROM)
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
SELECT DISTINCT
    NIS.NroGsp,
    NIS.NroFolha,
    NIS.NroItem,
    NIS.DtaAtendimento,
    NIS.NroServico,
    NIS.NroTpoGsp,
    PS01.NmeServico,
    PS49.NmeGrpSIP,
    PS50.NmeSubGrpSIP,
    NIS.QtdPaga,
    NIS.VlrTotalInformadoPrestador,
    NIS.VlrCalculado,
    (NIS.VlrTotalInformadoPrestador - NIS.VlrCalculado) AS VALORGLOSA,  -- glosa = informado − calculado
    NIS.IDCliente,
    VIW001.Uf AS UFBeneficiario,
    YEAR(NIS.DtaAtendimento) AS ANOATEND,
    MONTH(NIS.DtaAtendimento) AS MESATEND,
    NIS.NroContratado,
    -- D024.NmeUa, -- removido: coluna nao existe em geap_d024_contratado           -- ? coluna de UF do contratado não documentada no .md
    D024.Cidade,          -- ? coluna de cidade não documentada no .md
    D024.IdMF,            -- ? coluna IdMF não documentada no .md
    D024.NmeFantasia,
    D045.DesClasse,
    PR165.NmeGrpEconomico AS Grupo_Laboratorio
FROM "prata"."faturamento_consolidado" NIS
INNER JOIN "bronze"."geap_viw001_cliente_informacao_geral" VIW001
    ON NIS.NroInscricao = VIW001.NroInscricao
   AND NIS.SeqCliente = VIW001.SeqCliente
LEFT JOIN "bronze"."geap_ps01_servico" PS01
    ON NIS.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50
    ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49
    ON PS50.NroGrpSIP = PS49.NroGrpSIP
LEFT JOIN "bronze"."geap_d024_contratado" D024
    ON NIS.NroContratado = D024.NroContratado
LEFT JOIN "bronze"."geap_d045_classe_contratado" D045
    ON D024.NroClasse = D045.NroClasse
LEFT JOIN "bronze"."geap_pr166_grupo_economico_raiz_cnpj" PR166
    ON D024.CodCgcCpf = PR166.NroRaizCnpj
LEFT JOIN "bronze"."geap_pr165_grupo_economico" PR165
    ON PR166.GrupoEconomicoId = PR165.GrupoEconomicoId
WHERE YEAR(NIS.DtaAtendimento) >= 2024  -- hardcoded — recorte temporal (não-sargável)
  AND D045.NroClasse = 21                -- hardcoded — classe de laboratório
-- AND PR166.GrupoEconomicoId IN ('6', '10', '12')
-- AND NroRegInternacao IS NOT NULL
-- CASE FT002.CodCrtAtendimento ... e GS11.tTxt exigem joins FT002/GS11 que não estão no FROM
