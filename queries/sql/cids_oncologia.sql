-- =============================================================================
-- CIDs DE ONCOLOGIA POR BENEFICIÁRIO
-- Identifica beneficiários com CID de oncologia (C00–C97 ou D45/D46/D47/D75/D69)
-- nas solicitações de autorização — TISS (RT001) e TMS — desde 2024, com os
-- CIDs agregados e dados cadastrais.
-- Documentação: ..\cids_oncologia.md
-- Arquivo original documentado: queries\Query's\CIDs Oncologia.txt
-- Uso: consolidar CIDs oncológicos por beneficiário (1 linha por matrícula).
--
-- PARÂMETROS:
--   * PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104) (hardcoded)
--   * RT001.dtasolicitacao / A.data_solicitacao >= DATE '2024-01-01' (hardcoded)
--   * Filtros comentados: CIDs IS NOT NULL e nom_grupo_analise LIKE 'GEAP GAO%'
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
-- =============================================================================

WITH Cid_P AS (
    -- Ramo TISS (regulação): critério oncológico pelo subgrupo de serviço
    SELECT
        CAST(RT001.nrocartao AS VARCHAR) AS num_associado,
        SUBSTR(RT001.codcid1, 1, 3) AS cod_cid_principal,
        SUBSTR(RT001.codcid1, 1, 3) AS cod_cid_principal_operadora,
        RT001.dtasolicitacao AS data_solicitacao
    FROM "bronze"."geap_rt001_solicitacao_autorizacao_regulacao_tiss" RT001
    INNER JOIN "bronze"."geap_rt003_item_solicitacao_autorizacao" RT003
        ON RT003.nrogspsolicitacao = RT001.nrogspsolicitacao
    INNER JOIN "bronze"."geap_ps01_servico" PS01
        ON RT003.nroservico = PS01.nrogrpservico
    WHERE PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
      AND RT001.dtasolicitacao >= DATE '2024-01-01'

    UNION ALL

    -- Ramo TMS (TopSaúde): pedidos com item em serviço oncológico e CID oncológico
    SELECT
        A.num_associado,
        SUBSTR(A.cod_cid_principal, 1, 3) AS cod_cid_principal,
        SUBSTR(A.cod_cid_principal_operadora, 1, 3) AS cod_cid_principal_operadora,
        A.data_solicitacao
    FROM "bronze"."ts_autorizacao" A
    INNER JOIN (
        SELECT DISTINCT
            A2.num_pedido
        FROM "bronze"."ts_autorizacao_item" A2
        INNER JOIN "bronze"."geap_ps01_servico" PS01
            ON CAST(PS01.NroServico AS VARCHAR) = A2.item_medico
        WHERE PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
    ) B ON A.Num_pedido = B.num_pedido
    WHERE A.data_solicitacao >= DATE '2024-01-01'
      AND (
            SUBSTR(A.cod_cid_principal, 1, 1) = 'C'
         OR SUBSTR(A.cod_cid_principal_operadora, 1, 1) = 'C'
         OR (SUBSTR(A.cod_cid_principal, 1, 3) IN ('D45', 'D46', 'D47', 'D75', 'D69')
             AND SUBSTR(A.cod_cid_principal_operadora, 1, 3) IN ('D45', 'D46', 'D47', 'D75', 'D69'))
      )
    -- AND A.cod_cid_principal IS NOT NULL
    -- AND A.cod_cid_principal_operadora IS NOT NULL
    -- AND A.nom_grupo_analise LIKE 'GEAP GAO%'
),

FINAL_CIDs AS (
    SELECT
        BEN.NroInscricao,
        BEN.SeqCliente,
        array_join(array_agg(DISTINCT C.cod_cid_principal), ', ') AS CIDs_principal,
        array_join(array_agg(DISTINCT C.cod_cid_principal_operadora), ', ') AS CIDs_operadora
    FROM Cid_P C
    INNER JOIN prata.beneficiario BEN
        ON CAST(C.num_associado AS VARCHAR) = CAST(BEN.num_associado AS VARCHAR)
    GROUP BY BEN.NroInscricao, BEN.SeqCliente
)

SELECT
    CONCAT(CAST(Ben.NroInscricao AS VARCHAR), '-', CAST(Ben.SeqCliente AS VARCHAR)) AS IDCliente,
    F.CIDs_principal,
    F.CIDs_operadora,
    COALESCE(NULLIF(F.CIDs_operadora, ''), F.CIDs_principal) AS CIDs_Unificado,
    DATE_DIFF('YEAR', Ben.Dtanascimento, CURRENT_DATE) AS Idade,
    FE.desfaixaetariaans,
    Ben.dtaultimainscricao, -- último ingresso (dtaultimainscricao; "Dta_ultimo_ingresso" do original não existe no schema real)
    Ben.dtacancelamento,
    Ben.ufresidencia,
    Ben.sglsexo,
    CASE
        WHEN Ben.dtacancelamento IS NULL OR Ben.dtacancelamento >= CURRENT_DATE THEN 'Ativo'
        ELSE 'Cancelado'
    END AS Situacao
FROM prata.beneficiario Ben
INNER JOIN FINAL_CIDs F
    ON Ben.NroInscricao = F.NroInscricao
   AND Ben.SeqCliente = F.SeqCliente
LEFT JOIN prata.faixa_etaria FE
    ON DATE_DIFF('YEAR', Ben.Dtanascimento, CURRENT_DATE) = FE.nroidade
ORDER BY IDCliente
