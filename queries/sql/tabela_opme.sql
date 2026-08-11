-- =============================================================================
-- TABELA OPME — CONSOLIDAÇÃO SISGEAP (LEILÕES) × INPART (COTAÇÕES)
-- Base única de pedidos/cotações de OPME comparando o mundo SISGEAP (leilões
-- geap_co0xx + autorizações ts_autorizacao) e o mundo Inpart (cotações da
-- plataforma), com a coluna Fonte identificando a origem. 24 colunas alinhadas
-- via UNION ALL.
-- Documentação: ..\tabela_opme.md
-- Arquivo original documentado: queries\Query's\Tabela_OPME.txt
--
-- PARÂMETROS:
--   * YEAR(C1.DtaSolicitacao) >= 2023 — leilões (hardcoded)
--   * (YEAR(dtcotacao)*100+MONTH(dtcotacao)) >= 202512 — cotações (hardcoded)
--   * Filtro de teste C.senhaconvenio = '9130860-1' — comentado no COTACAO_FINAL
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- CORREÇÕES APLICADAS (schema real):
--   * co001 não tem VlrLanceTotal → co003.vlrlancetotal (por item).
--   * co001 tem nrocartao (origem do cartão p/ beneficiário no ramo SISGEAP).
--   * inpart_vw_geap_cotacao não tem idcotacao/idseguradora/situacao
--     → derivados de chavecotacao (split_part) e situação = status.
--   * inpart_vw_geap_cotacao_historico não tem chavecotacao nem senhaconvenio
--     → join por idcotacao/idcliente/idseguradora; filtro '(duplicado)' removido.
--   * inpart_vw_geap_item não tem rn nem procedimentos → rn = ROW_NUMBER()
--     deduplicando por cdprodutofabricante; Procedimento_Principal vem da
--     cotação (procedimentos), não do catálogo.
--   * Joins mortos (nada selecionado) comentados: co005 (C5), co007 (C7),
--     d024 redundante (D024b), distribuidor (D).
--   * num_pedido/num_seq_pedido BIGINT → CAST AS VARCHAR para casar com os
--     VARCHARs derivados de nrogsptrue e de split_part (senha).

WITH S AS (
    -- Leilões SISGEAP + itens + situação + fornecedor
    SELECT
        C1.NroLeilao AS Nroleilao,
        C1.DtaSolicitacao,
        C1.NroModalidade,
        C1.NroSitTratamento,
        C1.nrogsptrue,
        C1.nrocartao AS NroCartao, -- co001.nrocartao (origem do cartão do beneficiário)
        C3.VlrLanceTotal, -- co001 não tem VlrLanceTotal; co003.vlrlancetotal (por item)
        C3.NroProduto,
        C3.NroFornecedor,
        C3.VlrLance,
        C3.VlrDesconto,
        C3.QtdAutorizada,
        C8.DescSituacao,
        D024.nmecontratado,
        D024.uf AS UF_Contratado,
        CASE C1.NroModalidade
            WHEN 0 THEN 'Reverso'
            WHEN 1 THEN 'Registro Preço'
            WHEN 2 THEN 'OPME'
            WHEN 3 THEN 'QTO'
            WHEN 4 THEN 'Odonto'
        END AS Modalidade,
        CASE C1.NroSitTratamento
            WHEN 1 THEN 'Inicio de tratamento'
            WHEN 2 THEN 'Continuidade de tratamento'
            WHEN 3 THEN 'Mudança de tratamento'
        END AS SitTratamento,
        (C3.VlrLance - COALESCE(C3.VlrDesconto, 0)) AS VlrUnitarioDescontado,
        -- VlrLanceTotal recalculado = VlrLanceTotal - (VlrDesconto * QtdAutorizada)
        (C3.VlrLanceTotal - (C3.VlrDesconto * C3.QtdAutorizada)) AS VlrLanceTotalCalc,
        -- NumeroPedido = nrogsptrue sem os 3 últimos dígitos; nrogsptrue = 0 -> '0'
        CASE WHEN C1.nrogsptrue = 0 THEN '0'
             ELSE substr(CAST(C1.nrogsptrue AS VARCHAR),
                         1, LENGTH(CAST(C1.nrogsptrue AS VARCHAR)) - 3)
        END AS NumeroPedido,
        -- sequencia = últimos 3 dígitos (TRY_CAST; NULL se não numérico)
        TRY_CAST(substr(CAST(C1.nrogsptrue AS VARCHAR), -3) AS INT) AS sequencia
    FROM "bronze"."geap_co001_leilao" C1
    LEFT JOIN "bronze"."geap_co003_leilao_item" C3 ON C3.NroLeilao = C1.NroLeilao
    -- Joins mortos (nada selecionado; chaves não documentadas) — comentados
    -- LEFT JOIN "bronze"."geap_co005_cotacao_registro_preco" C5 ON C5.nrocotacao = C1.nrocotacao
    -- LEFT JOIN "bronze"."geap_co007_cotacao_item" C7 ON /* ?: chave não documentada */
    LEFT JOIN "bronze"."geap_co051_situacao_leilao" C8 ON C8.NroSituacao = C1.NroSituacao
    LEFT JOIN "bronze"."geap_d024_contratado" D024
        ON D024.NroContratado = CAST(C3.NroFornecedor AS INT)
    WHERE YEAR(C1.DtaSolicitacao) >= 2023
      AND C1.NroModalidade IN (0, 1, 2, 4)
),

SISGEAP AS (
    -- Enriquecimento do lado SISGEAP (senha, procedimento principal, beneficiário)
    SELECT
        CAST(S.Nroleilao AS VARCHAR) AS ChaveCotacao, -- nroleilao int; chavecotacao Inpart é varchar
        S.Nroleilao AS chavepedido,
        S.DtaSolicitacao AS DtaInicio,
        CONCAT(S.NumeroPedido, '-', CAST(S.sequencia AS VARCHAR)) AS SenhaConvenio,
        S.Modalidade,
        S.SitTratamento,
        S.DescSituacao AS Situacao,
        CAST(S.NroFornecedor AS INT) AS Nrocontratado,
        S.nmecontratado,
        S.UF_Contratado,
        CAST(S.NroProduto AS VARCHAR) AS Nroservico, -- nroproduto decimal; cdexterno2 Inpart é varchar
        S.VlrLance AS vlrlance,
        S.VlrLanceTotalCalc AS VlrLanceTotal,
        S.QtdAutorizada,
        TAI.nome_item AS Procedimento_Principal,
        B.nroinscricao AS Nroinscricao,
        B.seqcliente,
        B.nmeplano,
        B.ufresidencia AS UF_Beneficiario,
        'SISGEAP' AS Fonte
    FROM S
    LEFT JOIN "bronze"."ts_autorizacao_sequencia" TASQ
        ON CAST(TASQ.num_pedido AS VARCHAR) = S.NumeroPedido
       AND TASQ.num_seq_pedido = S.sequencia
    LEFT JOIN "bronze"."ts_autorizacao_item" TAI
        ON TAI.num_pedido = TASQ.num_pedido
       AND TAI.num_seq_pedido = TASQ.num_seq_pedido
       AND TAI.ind_principal = 'S'
    LEFT JOIN prata.beneficiario B
        ON CAST(S.NroCartao AS VARCHAR) = B.num_associado
),

HOSPITAL AS (
    -- Hospital/cliente da cotação Inpart + nome do contratado + UF por extenso
    SELECT
        H.*,
        D024.nmecontratado,
        CASE H.uf
            WHEN 'AC' THEN 'Acre'
            WHEN 'AL' THEN 'Alagoas'
            WHEN 'AP' THEN 'Amapá'
            WHEN 'AM' THEN 'Amazonas'
            WHEN 'BA' THEN 'Bahia'
            WHEN 'CE' THEN 'Ceará'
            WHEN 'DF' THEN 'Distrito Federal'
            WHEN 'ES' THEN 'Espírito Santo'
            WHEN 'GO' THEN 'Goiás'
            WHEN 'MA' THEN 'Maranhão'
            WHEN 'MT' THEN 'Mato Grosso'
            WHEN 'MS' THEN 'Mato Grosso do Sul'
            WHEN 'MG' THEN 'Minas Gerais'
            WHEN 'PA' THEN 'Pará'
            WHEN 'PB' THEN 'Paraíba'
            WHEN 'PR' THEN 'Paraná'
            WHEN 'PE' THEN 'Pernambuco'
            WHEN 'PI' THEN 'Piauí'
            WHEN 'RJ' THEN 'Rio de Janeiro'
            WHEN 'RN' THEN 'Rio Grande do Norte'
            WHEN 'RS' THEN 'Rio Grande do Sul'
            WHEN 'RO' THEN 'Rondônia'
            WHEN 'RR' THEN 'Roraima'
            WHEN 'SC' THEN 'Santa Catarina'
            WHEN 'SP' THEN 'São Paulo'
            WHEN 'SE' THEN 'Sergipe'
            WHEN 'TO' THEN 'Tocantins'
            ELSE 'UF não identificada'
        END AS uf_extenso
    FROM "bronze"."inpart_vw_geap_hospital" H
    LEFT JOIN "bronze"."geap_d024_contratado" D024
        ON D024.NroContratado = CAST(H.cdexterno AS INT)
),

MED AS (
    -- Médico solicitante: 1º por cdexterno
    SELECT
        M.*,
        CONCAT(CAST(M.crm AS VARCHAR), '-', M.uf) AS crm_uf,
        ROW_NUMBER() OVER (PARTITION BY M.cdexterno ORDER BY M.cdexterno) AS ordem
    FROM "bronze"."inpart_vw_geap_medico" M
),

MEDICO AS (
    SELECT *
    FROM MED
    WHERE ordem = 1
),

COTACAO AS (
    -- Cotações Inpart (cabeçalho) + histórico; DtaAutorizacao derivada do histórico
    SELECT
        TRY_CAST(split_part(C.chavecotacao, '-', 1) AS BIGINT) AS idcotacao, -- view não tem idcotacao
        TRY_CAST(split_part(C.chavecotacao, '-', 3) AS BIGINT) AS idseguradora, -- view não tem idseguradora
        C.idcliente,
        C.idmedico,
        C.chavecotacao,
        C.senhaconvenio,
        C.dtcotacao,
        C.dataultimaalteracao,
        C.status AS situacao, -- coluna real: status
        C.procedimentos, -- catálogo não tem; origem: cotação
        hc.dsobservacao,
        hc.cdacao,
        hc.dthist,
        CASE
            WHEN hc.dsobservacao = 'Encerramento cotação' OR hc.cdacao = 411 THEN hc.dthist
        END AS DtaAutorizacao,
        ROW_NUMBER() OVER (PARTITION BY C.senhaconvenio ORDER BY C.dataultimaalteracao DESC) AS Ordem
    FROM "bronze"."inpart_vw_geap_cotacao" C
    LEFT JOIN "bronze"."inpart_vw_geap_cotacao_historico" hc
        ON hc.idcotacao = TRY_CAST(split_part(C.chavecotacao, '-', 1) AS BIGINT)
       AND hc.idcliente = C.idcliente
       AND hc.idseguradora = TRY_CAST(split_part(C.chavecotacao, '-', 3) AS BIGINT)
),

COTACAO_1 AS (
    SELECT
        C.*,
        CASE
            WHEN C.situacao IN ('Encerrada', 'Cancelada', 'Cotação Finalizada', 'Sem Continuidade')
                THEN 'Encerrada'
            ELSE 'Em andamento'
        END AS Status_Final
    FROM COTACAO C
    WHERE C.Ordem = 1
      AND C.senhaconvenio IS NOT NULL
      AND (YEAR(C.dtcotacao) * 100 + MONTH(C.dtcotacao)) >= 202512
      -- filtro inócuo (sempre verdadeiro) — documentado no .md; provável intenção
      -- era excluir 2 cotações com AND / NOT IN (1-49976-2262, 8-50728-2262)
      AND (C.senhaconvenio <> '7927336-1'
           OR C.chavecotacao <> '1-49976-2262'
           OR C.chavecotacao <> '8-50728-2262')
),

ITEM AS (
    -- Itens da cotação: última versão por chavecotacao + produto
    SELECT *
    FROM (
        SELECT
            CI.*,
            ROW_NUMBER() OVER (PARTITION BY CI.chavecotacao, CI.cdprodutofabricante
                               ORDER BY CI.dataultimaalteracao DESC) AS Ordem
        FROM "bronze"."inpart_vw_geap_cotacao_item" CI
    )
    WHERE Ordem = 1
),

COTACAO_FINAL AS (
    -- Itens + cotação (ordem 1) + hospital + médico + catálogo
    SELECT
        C.chavecotacao,
        C.senhaconvenio,
        C.idcotacao, -- p/ subconsulta correlacionada (histórico)
        C.idcliente,
        C.idseguradora, -- p/ subconsulta correlacionada (histórico)
        C.dtcotacao,
        C.DtaAutorizacao,
        C.Status_Final,
        C.idmedico,
        H.nmecontratado,
        H.uf_extenso,
        CAST(H.cdexterno AS INT) AS Nrocontratado, -- cdexterno varchar; Nrocontratado do ramo SISGEAP é int
        G.cdexterno2 AS Nroservico,
        G.cdanvisa AS nroregistroanvisa,
        G.dsprodutofabricante AS DesProduto,
        C.procedimentos AS Procedimento_Principal, -- catálogo não tem; origem: cotação
        I.Valornegociado AS vlrlance,
        I.QtdAutorizada,
        I.cdprodutofabricante
    FROM ITEM I
    LEFT JOIN COTACAO_1 C ON C.chavecotacao = I.chavecotacao
    LEFT JOIN HOSPITAL H ON H.idcliente = C.idcliente
    LEFT JOIN MEDICO M ON M.idmedico = C.idmedico
    -- catálogo: 1ª versão por produto/fabricante/distribuidor (rn = 1)
    LEFT JOIN (
        SELECT *
        FROM (
            SELECT
                G2.*,
                ROW_NUMBER() OVER (PARTITION BY G2.cdprodutofabricante, G2.iddistribuidor, G2.idfabricante
                                   ORDER BY G2.cdprodutofabricante) AS rn
            FROM "bronze"."inpart_vw_geap_item" G2
        )
        WHERE rn = 1
    ) G
        ON G.cdprodutofabricante = I.cdprodutofabricante
       AND G.iddistribuidor = I.iddistribuidor
       AND G.idfabricante = I.idfabricante
    -- JOIN morto (nada selecionado) — comentado
    -- LEFT JOIN "bronze"."inpart_vw_geap_distribuidor" D ON D.iddistribuidor = I.iddistribuidor
    -- WHERE C.senhaconvenio = '9130860-1'   -- filtro de teste comentado (documentado no .md)
)

-- Ramo 1 — Fonte 'SISGEAP' (24 colunas)
SELECT
    YEAR(S.DtaInicio) * 100 + MONTH(S.DtaInicio) AS AnoMes,
    S.DtaInicio,
    NULL AS DtaAutorizacao,                                     -- TODO: fonte da autorização não documentada no .md
    S.ChaveCotacao,
    S.SenhaConvenio,
    S.Situacao,
    NULL AS nrocartao,                                          -- TODO: nrocartao do lado SISGEAP não documentado no .md
    S.Nroinscricao,
    S.seqcliente,
    S.nmeplano,
    S.UF_Beneficiario,
    S.Nrocontratado,
    S.nmecontratado,
    S.UF_Contratado,
    S.Nroservico,
    NULL AS nroregistroanvisa,                                  -- TODO: ANVISA do leilão não documentada no .md
    NULL AS DesProduto,                                         -- TODO: descrição do produto não documentada no .md
    NULL AS NroItem,                                            -- TODO: número do item do leilão não documentado no .md
    S.vlrlance,
    S.VlrLanceTotal,
    NULL AS Qtd_Solicitada,                                     -- TODO: quantidade solicitada não documentada no .md
    S.QtdAutorizada,
    S.Procedimento_Principal,
    S.Fonte
FROM SISGEAP S

UNION ALL

-- Ramo 2 — Fonte 'Inpart' (24 colunas)
SELECT
    YEAR(C.dtcotacao) * 100 + MONTH(C.dtcotacao) AS AnoMes,
    C.dtcotacao AS DtaInicio,
    COALESCE(C.DtaAutorizacao,
             (SELECT MAX(hc.dthist)
              FROM "bronze"."inpart_vw_geap_cotacao_historico" hc
              WHERE hc.idcotacao = C.idcotacao
                AND hc.idcliente = C.idcliente
                AND hc.idseguradora = C.idseguradora
                AND (hc.dsobservacao = 'Encerramento cotação' OR hc.cdacao = 411))) AS DtaAutorizacao,
    C.chavecotacao AS ChaveCotacao,
    C.senhaconvenio AS SenhaConvenio,
    C.Status_Final AS Situacao,
    A.Num_associado AS nrocartao,
    B.nroinscricao AS Nroinscricao,
    B.seqcliente,
    B.nmeplano,
    B.ufresidencia AS UF_Beneficiario,
    C.Nrocontratado,
    C.nmecontratado,
    C.uf_extenso AS UF_Contratado,
    C.Nroservico,
    C.nroregistroanvisa,
    C.DesProduto,
    NULL AS NroItem,
    C.vlrlance,
    (C.QtdAutorizada * C.vlrlance) AS VlrLanceTotal,
    NULL AS Qtd_Solicitada,                                     -- TODO: quantidade solicitada não documentada no .md
    C.QtdAutorizada,
    C.Procedimento_Principal,
    'Inpart' AS Fonte
FROM COTACAO_FINAL C
-- Autorização Inpart: NUM_pedido = senha (sem a sequência)
LEFT JOIN "bronze"."ts_autorizacao" A
    ON CAST(A.num_pedido AS VARCHAR) = split_part(C.senhaconvenio, '-', 1)
-- Beneficiário via num_associado
LEFT JOIN prata.beneficiario B
    ON B.num_associado = A.Num_associado
