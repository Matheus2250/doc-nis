-- =============================================================================
-- FATURAMENTO CONSOLIDADO — BASE (SISGEAP item a item, multi-origem)
-- Monta a base de faturamento item a item (nível guia x folha x item) a partir
-- das tabelas brutas do SISGEAP (FT001/FT002/FT003 e D101/D103), cobrindo guias
-- quitadas, em faturamento, OK e integração GEAP.
-- Arquivo original documentado: queries\Query's\Faturamento Consolidado - Base.txt
-- Documentação: ..\faturamento_consolidado_base.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS:
--   * Nenhum — filtros hardcoded (ver WHERE de cada ramificação)
--   * ATENÇÃO: a query original retorna apenas 100 linhas (limit 100)
-- =============================================================================

-- CTE REGULACAO: autorização, guia mãe/filha, dados de internação autorizada
WITH REGULACAO AS (
    SELECT DISTINCT
        NroSenhaAutorizacao,
        NroSenhaAutorizacaoMae,
        -- TODO: demais colunas da regulação não documentadas (CID, internação,
        -- acomodação autorizada, etc.) — preencher conforme necessidade
        CASE
            WHEN NroSenhaAutorizacaoMae IS NULL THEN 'Mae'
            ELSE 'Filha'
        END AS TpoGsp
    FROM "bronze"."geap_rt001_solicitacao_autorizacao_regulacao_tiss"
    UNION ALL
    SELECT DISTINCT
        NroSenhaAutorizacao,
        NroSenhaAutorizacaoMae,
        CASE
            WHEN NroSenhaAutorizacaoMae IS NULL THEN 'Mae'
            ELSE 'Filha'
        END AS TpoGsp
    FROM "bronze"."geap_rt001_solicitacao_autorizacao_geapintegracao"
    -- ? na 2ª ramificação a coluna é NroTpoAcomodacao (não NroTpoAcomodacaoAutorizada)
),

-- CTE ORIGENS: 6 origens (FT001/FT002/FT003 e D101/D103), sem a integração
ORIGENS AS (
    -- 1) GUIA_QUITADA (FT001/FT002/FT003)
    SELECT
        FT003.NroGsp,
        FT003.NroFolha,       -- ? nome da coluna não documentado explicitamente
        FT003.NroItem,
        NULL AS NroItemExterno,   -- ? só a integração preenche NroItemExterno
        FT001.NroProtocolo,
        FT001.DtaEntrada,     -- ? origem (FT001) presumida
        FT003.DtaBaseCalculo, -- ? origem presumida
        FT003.DtaAtendimento,
        YEAR(FT003.DtaAtendimento) * 100 + MONTH(FT003.DtaAtendimento) AS AnoMes,
        FT003.NroServico,
        FT003.NroTpoItem,     -- ? adicionada p/ corrigir o UNION ALL (ver .md §9.2)
        CAST(FT003.QtdServico AS INT) AS QtdPaga,
        FT003.VlrTotalInformado AS VlrTotalInformadoPrestador,  -- ? GUIA_QUITADA usa VlrTotalInformado (sem sufixo Prestador)
        FT003.VlrCalculado,
        FT003.VlrTotalInformado - FT003.VlrCalculado AS VlrGlosa,
        FT003.VlrParticipacao,
        FT001.NroInscricao,
        FT001.SeqCliente,
        CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-',
               CAST(FT001.SeqCliente AS VARCHAR)) AS IDCliente,
        FT002.CodCid1,
        FT002.CodCid2,
        'GUIA_QUITADA' AS Tabela,
        FT001.NroContratado,
        FT001.NroAutorizacao,
        FT002.CodCrtAtendimento AS CaraterAtendimento_Fat  -- ? caráter (varchar) p/ o CASE do SELECT final
    FROM "bronze"."geap_ft001_guia_guia_quitada" FT001
    INNER JOIN "bronze"."geap_ft002_guia_detalhe_guia_quitada" FT002
        ON FT002.NroGsp = FT001.NroGsp
    INNER JOIN "bronze"."geap_ft003_item_guia_quitada" FT003
        ON FT003.NroGsp = FT001.NroGsp
    WHERE YEAR(FT003.DtaAtendimento) >= 2020

    UNION ALL

    -- 2) FATURAMENTO (FT001/FT002/FT003)
    SELECT
        FT003.NroGsp,
        FT003.NroFolha,
        FT003.NroItem,
        NULL AS NroItemExterno,
        FT001.NroProtocolo,
        FT001.DtaEntrada,
        FT003.DtaBaseCalculo,
        FT003.DtaAtendimento,
        YEAR(FT003.DtaAtendimento) * 100 + MONTH(FT003.DtaAtendimento) AS AnoMes,
        FT003.NroServico,
        FT003.NroTpoItem,
        CAST(FT003.QtdServico AS INT) AS QtdPaga,
        FT003.VlrTotalInformadoPrestador,
        FT003.VlrCalculado,
        FT003.VlrTotalInformadoPrestador - FT003.VlrCalculado AS VlrGlosa,
        FT003.VlrParticipacao,
        FT001.NroInscricao,
        FT001.SeqCliente,
        CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-',
               CAST(FT001.SeqCliente AS VARCHAR)) AS IDCliente,
        FT002.CodCid1,
        FT002.CodCid2,
        'FATURAMENTO' AS Tabela,
        FT001.NroContratado,
        FT001.NroAutorizacao,
        FT002.CodCrtAtendimento AS CaraterAtendimento_Fat
    FROM "bronze"."geap_ft001_guia_faturamento" FT001
    INNER JOIN "bronze"."geap_ft002_guia_detalhe_faturamento" FT002
        ON FT002.NroGsp = FT001.NroGsp
    INNER JOIN "bronze"."geap_ft003_item_faturamento" FT003
        ON FT003.NroGsp = FT001.NroGsp
    WHERE YEAR(FT003.DtaAtendimento) >= 2020

    UNION ALL

    -- 3) FATURAMENTO_OK (FT001/FT002/FT003)
    SELECT
        FT003.NroGsp,
        FT003.NroFolha,
        FT003.NroItem,
        NULL AS NroItemExterno,
        FT001.NroProtocolo,
        FT001.DtaEntrada,
        FT003.DtaBaseCalculo,
        FT003.DtaAtendimento,
        YEAR(FT003.DtaAtendimento) * 100 + MONTH(FT003.DtaAtendimento) AS AnoMes,
        FT003.NroServico,
        FT003.NroTpoItem,
        CAST(FT003.QtdServico AS INT) AS QtdPaga,
        FT003.VlrTotalInformadoPrestador,
        FT003.VlrCalculado,
        FT003.VlrTotalInformadoPrestador - FT003.VlrCalculado AS VlrGlosa,
        FT003.VlrParticipacao,
        FT001.NroInscricao,
        FT001.SeqCliente,
        CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-',
               CAST(FT001.SeqCliente AS VARCHAR)) AS IDCliente,
        FT002.CodCid1,
        FT002.CodCid2,
        'FATURAMENTO_OK' AS Tabela,
        FT001.NroContratado,
        FT001.NroAutorizacao,
        FT002.CodCrtAtendimento AS CaraterAtendimento_Fat
    FROM "bronze"."geap_ft001_guia_faturamento_ok" FT001
    INNER JOIN "bronze"."geap_ft002_guia_detalhe_faturamento_ok" FT002
        ON FT002.NroGsp = FT001.NroGsp
    INNER JOIN "bronze"."geap_ft003_item_faturamento_ok" FT003
        ON FT003.NroGsp = FT001.NroGsp
    WHERE YEAR(FT003.DtaAtendimento) >= 2020

    UNION ALL

    -- 4) PPE_GUIA_QUITADA (D101/D103)
    SELECT
        D103.NroGsp,
        D103.NroFolha,       -- ? nome da coluna não documentado explicitamente
        D103.NroItem,
        NULL AS NroItemExterno,
        NULL AS NroProtocolo,   -- ? PPE não documenta NroProtocolo
        D101.DtaEntrada,
        NULL AS DtaBaseCalculo,   -- ? PPE: campos de internação nulos; data presumida
        D101.DtaAtendimento,      -- ? D103 não possui DtaAtendimento; usa o cabeçalho D101
        YEAR(D101.DtaAtendimento) * 100 + MONTH(D101.DtaAtendimento) AS AnoMes,
        D103.NroServico,
        NULL AS NroTpoItem,   -- ? PPE não documenta NroTpoItem
        CAST(D103.QtdServico AS INT) AS QtdPaga,
        D103.vlrprevisto AS VlrTotalInformadoPrestador,
        D103.VlrCalculado,
        D103.vlrprevisto - D103.VlrCalculado AS VlrGlosa,
        D103.VlrParticipacao,
        D101.NroInscricao,
        D101.SeqCliente,
        CONCAT(CAST(D101.NroInscricao AS VARCHAR), '-',
               CAST(D101.SeqCliente AS VARCHAR)) AS IDCliente,
        D101.CodCid,          -- ? D103 não possui CodCid; usa o cabeçalho D101
        NULL AS CodCid2,      -- ? PPE: CID apenas em CodCid1
        'PPE_GUIA_QUITADA' AS Tabela,
        D101.NroContratado,
        D101.NroAutorizacao,
        NULL AS CaraterAtendimento_Fat  -- ? PPE não documenta caráter
    FROM "bronze"."geap_d101_guia_guia_quitada" D101
    INNER JOIN "bronze"."geap_d103_item_guia_quitada" D103
        ON D103.NroGsp = D101.NroGsp
    WHERE YEAR(D101.DtaAtendimento) >= 2020
      AND D101.TipoGsp = 3     -- ? TipoGsp = 3 fixo (PPE) — campo presumido no cabeçalho

    UNION ALL

    -- 5) PPE_FATURAMENTO_OK (D101/D103)
    SELECT
        D103.NroGsp,
        D103.NroFolha,
        D103.NroItem,
        NULL AS NroItemExterno,
        NULL AS NroProtocolo,
        D101.DtaEntrada,
        NULL AS DtaBaseCalculo,
        D101.DtaAtendimento,
        YEAR(D101.DtaAtendimento) * 100 + MONTH(D101.DtaAtendimento) AS AnoMes,
        D103.NroServico,
        NULL AS NroTpoItem,
        CAST(D103.QtdServico AS INT) AS QtdPaga,
        D103.vlrprevisto AS VlrTotalInformadoPrestador,
        D103.VlrCalculado,
        D103.vlrprevisto - D103.VlrCalculado AS VlrGlosa,
        D103.VlrParticipacao,
        D101.NroInscricao,
        D101.SeqCliente,
        CONCAT(CAST(D101.NroInscricao AS VARCHAR), '-',
               CAST(D101.SeqCliente AS VARCHAR)) AS IDCliente,
        D101.CodCid,
        NULL AS CodCid2,
        'PPE_FATURAMENTO_OK' AS Tabela,
        D101.NroContratado,
        D101.NroAutorizacao,
        NULL AS CaraterAtendimento_Fat
    FROM "bronze"."geap_d101_guia_faturamento_ok" D101
    INNER JOIN "bronze"."geap_d103_item_faturamento_ok" D103
        ON D103.NroGsp = D101.NroGsp
    WHERE YEAR(D101.DtaAtendimento) >= 2020
      AND D101.TipoGsp = 3

    UNION ALL

    -- 6) PPE_FATURAMENTO (D101/D103)
    SELECT
        D103.NroGsp,
        D103.NroFolha,
        D103.NroItem,
        NULL AS NroItemExterno,
        NULL AS NroProtocolo,
        D101.DtaEntrada,
        NULL AS DtaBaseCalculo,
        D101.DtaAtendimento,
        YEAR(D101.DtaAtendimento) * 100 + MONTH(D101.DtaAtendimento) AS AnoMes,
        D103.NroServico,
        NULL AS NroTpoItem,
        CAST(D103.QtdServico AS INT) AS QtdPaga,
        D103.vlrprevisto AS VlrTotalInformadoPrestador,
        D103.VlrCalculado,
        D103.vlrprevisto - D103.VlrCalculado AS VlrGlosa,
        D103.VlrParticipacao,
        D101.NroInscricao,
        D101.SeqCliente,
        CONCAT(CAST(D101.NroInscricao AS VARCHAR), '-',
               CAST(D101.SeqCliente AS VARCHAR)) AS IDCliente,
        D101.CodCid,
        NULL AS CodCid2,
        'PPE_FATURAMENTO' AS Tabela,
        D101.NroContratado,
        D101.NroAutorizacao,
        NULL AS CaraterAtendimento_Fat
    FROM "bronze"."geap_d101_guia_faturamento" D101
    INNER JOIN "bronze"."geap_d103_item_faturamento" D103
        ON D103.NroGsp = D101.NroGsp
    WHERE YEAR(D101.DtaAtendimento) >= 2020
      AND D101.TipoGsp = 3
),

-- GSPs das 6 origens com DtaAtendimento >= 2024-01-01 (usado p/ dedupe da integração)
CTE AS (
    SELECT NroGsp FROM ORIGENS
    WHERE DtaAtendimento >= DATE '2024-01-01'
),

-- CTE FAT: 6 origens + integração GEAP (deduplicada contra as origens)
FAT AS (
    SELECT * FROM ORIGENS

    UNION ALL

    -- 7) GEAP_INTEGRACAO (FT001/FT002/FT003) — LEFT JOINs (item/detalhe podem ser NULL)
    SELECT
        FT003.NroGsp,
        FT003.NroFolha,
        FT003.NroItem,
        FT003.NroItemExterno,   -- única ramificação que preenche NroItemExterno
        FT001.NroProtocolo,
        FT001.DtaEntrada,
        FT003.DtaBaseCalculo,
        FT003.DtaAtendimento,
        YEAR(FT003.DtaAtendimento) * 100 + MONTH(FT003.DtaAtendimento) AS AnoMes,
        FT003.NroServico,
        FT003.NroTpoItem,
        CAST(FT003.QtdServico AS INT) AS QtdPaga,
        FT003.VlrTotalInformadoPrestador,
        FT003.VlrCalculado,
        FT003.VlrTotalInformadoPrestador - FT003.VlrCalculado AS VlrGlosa,
        FT003.VlrParticipacao,
        FT001.NroInscricao,
        FT001.SeqCliente,
        CONCAT(CAST(FT001.NroInscricao AS VARCHAR), '-',
               CAST(FT001.SeqCliente AS VARCHAR)) AS IDCliente,
        FT002.CodCid1,
        FT002.CodCid2,
        'GEAP_INTEGRACAO' AS Tabela,
        FT001.NroContratado,
        FT001.NroAutorizacao,
        FT002.CodCrtAtendimento AS CaraterAtendimento_Fat
    FROM "bronze"."geap_ft001_guia_geapintegracao" FT001
    LEFT JOIN "bronze"."geap_ft002_guia_detalhe_geapintegracao" FT002
        ON FT002.NroGsp = FT001.NroGsp
    LEFT JOIN "bronze"."geap_ft003_item_geapintegracao" FT003
        ON FT003.NroGsp = FT001.NroGsp
    LEFT JOIN "bronze"."geap_ti026_recepcao_tercerizada" TI026
        ON TI026.NroGuiaFinalizada = FT003.NroGuiaFinalizada
    LEFT JOIN "bronze"."geap_ti028_guia_finalizada_tercerizada" TI028
        ON TI028.NroGuiaFinalizada = FT003.NroGuiaFinalizada
    -- ? join TI029 (batimento remessa TMS) removido: coluna num_grd inexistente em
    --   FT003 integração (join morto, ver .md §9.5)
    LEFT JOIN CTE
        ON CTE.NroGsp = FT003.NroGsp
    WHERE (YEAR(FT003.DtaAtendimento) * 100 + MONTH(FT003.DtaAtendimento)) >= 202401
      AND TI026.StaEnvio = 'A'
      AND TI028.StaEnvio = 'A'
      AND CTE.NroGsp IS NULL
)

SELECT
    F.NroGsp,
    F.NroFolha,
    F.NroItem,
    F.NroItemExterno,
    F.NroProtocolo,
    F.DtaEntrada,
    F.DtaBaseCalculo,
    F.DtaAtendimento,
    F.AnoMes,
    F.NroServico,
    PS01.nmeservico AS NmeServico,
    -- TODO: hierarquia SIP (NroGrpSIP/NmeGrpSIP/NroSubGrpSIP/NmeSubGrpSIP) — via
    -- geap_ps50_sub_grupo_sip / geap_ps49_grupo_sip (join não documentado em detalhe)
    F.QtdPaga,
    F.VlrTotalInformadoPrestador,
    F.VlrCalculado,
    F.VlrGlosa,
    F.VlrParticipacao,
    F.NroInscricao,
    F.SeqCliente,
    F.IDCliente,
    D030.Sglsexo,
    date_diff('year', D030.DtaNascimento, F.DtaAtendimento) AS Idade,
    FE.DesFaixaEtariaGeap AS FaixaEtaria,   -- ? nome da coluna (geap) presumido
    CL81.uf AS UFBeneficiario,
    CL81.NroCidade AS NroCidadeBeneficiario,
    D044.NmeCidade AS CidadeBeneficiario,
    F.NroContratado,
    D024.nmecontratado AS NmeContratado,
    D024.uf AS UFPrestador,
    D024.NroCidade AS CidadePrestador,
    D024.IdMF,
    D024.NmeFantasia,
    D045.DesClasse,
    PR165.nmegrpeconomico,
    F.NroAutorizacao AS Autorizacao,
    -- TODO: TpoAut / NroSenhaAutorizacao(Mae) — origem não documentada
    R.TpoGsp,
    -- TODO: colunas _Reg (internação conforme regulação) e _Fat (faturamento):
    -- NroTpoInternacao_Reg/_Fat, TpoInternacao_Reg/_Fat, NroRegimeInternacao_Reg/_Fat,
    -- RegimeInternacao_Reg/_Fat, NroCaraterAtedimento_Reg/_Fat, CaraterAtendimento_Reg/_Fat,
    -- NroTpoAcomodacao_Reg/_Fat, Acomodacao_Reg/_Fat — via GS11a..j (dicionários)
    F.CodCid1,
    F.CodCid2,
    F.Tabela,
    CASE
        WHEN F.CaraterAtendimento_Fat = '1' THEN 'Eletivo'
        WHEN F.CaraterAtendimento_Fat = '2' THEN 'Urgencia / Emergencia'
        WHEN F.CaraterAtendimento_Fat = '0' THEN 'Eletivo'
        ELSE NULL   -- ? ELSE GS11e.tTxt removido: chave NroCaraterAtedimento_Reg não
                    --   está disponível no FAT (join GS11e 'MODALIDADE' presumido, .md §7)
    END AS CaraterAtendimento_Fat
FROM FAT F
LEFT JOIN REGULACAO R ON F.NroAutorizacao = R.NroSenhaAutorizacao
LEFT JOIN "bronze"."geap_d030_cliente" D030
    ON D030.NroInscricao = F.NroInscricao
   AND D030.SeqCliente = F.SeqCliente
LEFT JOIN "bronze"."geap_cl81_endereco_cliente" CL81
    ON CL81.NroInscricao = F.NroInscricao
   AND CL81.SeqCliente = F.SeqCliente
   AND (CL81.DtaInibicao IS NULL OR CL81.DtaInibicao > CURRENT_DATE)
LEFT JOIN "bronze"."geap_d044_cidade" D044
    ON D044.NroCidade = CL81.NroCidade
LEFT JOIN "bronze"."geap_ps01_servico" PS01
    ON PS01.NroServico = F.NroServico
LEFT JOIN "bronze"."geap_d024_contratado" D024
    ON D024.NroContratado = F.NroContratado
LEFT JOIN "bronze"."geap_d045_classe_contratado" D045
    ON D045.NroClasse = D024.NroClasse
LEFT JOIN "bronze"."geap_pr166_grupo_economico_raiz_cnpj" PR166
    ON PR166.NroRaizCnpj = D024.CodCgcCpf
LEFT JOIN "bronze"."geap_pr165_grupo_economico" PR165
    ON PR165.GrupoEconomicoId = PR166.GrupoEconomicoId
-- ? join D027 (conveniada) removido: F.NroConveniada não existe no FAT (join morto)
-- ? join GS11e (MODALIDADE) removido: chave NroCaraterAtedimento_Reg não existe no FAT
-- TODO: joins GS11a..j restantes (tipo internação, regime, acomodação) não
-- documentados em detalhe — reproduzir conforme o layout desejado
LIMIT 100
