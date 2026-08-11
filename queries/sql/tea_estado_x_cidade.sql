-- =============================================================================
-- BENEFICIÁRIOS TEA POR ESTADO E CIDADE
-- Conta beneficiários distintos com eventos de terapias TEA (12 serviços) por
-- UF/cidade, a partir do faturamento (competência 2025-01 a 2026-03), usando o
-- endereço vigente do beneficiário no cadastro (CL81/D044).
-- Documentação: ..\tea_estado_x_cidade.md
-- Arquivo original documentado: queries\Query's\TEA Estado x Cidade.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * F.anomes BETWEEN 202501 AND 202603 — hardcoded (competência)
--   * F.NroServico IN (12 códigos TEA) — hardcoded (lista documentada no .md)
-- =============================================================================

SELECT
    -- Fallback de endereço: CL81_1 (inscrição+seq) vence; se vazio, CL81_2 (só inscrição)
    COALESCE(NULLIF(CL81_1.uf, ''), NULLIF(CL81_2.uf, '')) AS uf,
    COALESCE(NULLIF(D044_1.nmecidade, ''), NULLIF(D044_2.nmecidade, '')) AS cidade,
    COUNT(DISTINCT F.idcliente) AS Beneficiarios_TEA
FROM prata.faturamento_consolidado F
LEFT JOIN "bronze"."geap_d030_cliente" D030
    ON F.nroinscricao = D030.nroinscricao
   AND F.seqcliente = D030.seqcliente
LEFT JOIN "bronze"."geap_cl81_endereco_cliente" CL81_1
    ON CL81_1.NroInscricao = D030.nroinscricao
   AND CL81_1.SeqCliente = D030.seqcliente
   AND (CL81_1.dtainibicao IS NULL OR CL81_1.dtainibicao > CURRENT_DATE)
LEFT JOIN "bronze"."geap_cl81_endereco_cliente" CL81_2
    ON CL81_2.NroInscricao = D030.nroinscricao
   AND (CL81_2.dtainibicao IS NULL OR CL81_2.dtainibicao > CURRENT_DATE)
LEFT JOIN "bronze"."geap_d044_cidade" D044_1
    ON D044_1.nrocidade = CL81_1.nrocidade
LEFT JOIN "bronze"."geap_d044_cidade" D044_2
    ON D044_2.nrocidade = CL81_2.nrocidade
WHERE F.anomes BETWEEN 202501 AND 202603
  AND F.NroServico IN (50001213, 98100378, 98100386, 98100408, 98100416,
                       98100777, 98307550, 40318656, 98303961, 50000837,
                       50000845, 98410741)
GROUP BY
    COALESCE(NULLIF(CL81_1.uf, ''), NULLIF(CL81_2.uf, '')),
    COALESCE(NULLIF(D044_1.nmecidade, ''), NULLIF(D044_2.nmecidade, ''))
