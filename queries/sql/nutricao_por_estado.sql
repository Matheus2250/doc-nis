-- =============================================================================
-- NUTRIÇÃO POR ESTADO — BENEFICIÁRIOS POR UF (FATURAMENTO)
-- Lista beneficiários distintos com atendimento desde 2025 em contratados
-- específicos (nutrição), com a UF de residência (fallback entre dois cadastros
-- de endereço).
-- Arquivo original documentado: queries\Query's\Nutrição por estado.txt
-- Documentação: ..\nutricao_por_estado.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS (hardcoded):
--   * nrocontratado IN (21101914, 17114403) — contratados da demanda (nutrição)
--   * year(dtaatendimento) >= 2025
-- NOTA: o SQL NÃO filtra por serviço de nutrição — recorte está nos contratados
-- =============================================================================

SELECT DISTINCT
    F.idcliente,
    F.nrocartao,
    F.sglsexo,
    D030.nmecliente,
    F.IDADE,
    F.UA,   -- ? nome da coluna de unidade de atendimento presumido
    COALESCE(NULLIF(CL81_1.uf, ''), NULLIF(CL81_2.uf, '')) AS ufbeneficiario
FROM prata.faturamento_consolidado F
LEFT JOIN "bronze"."geap_d030_cliente" D030
    ON D030.nroinscricao = F.nroinscricao
   AND D030.seqcliente = F.seqcliente
LEFT JOIN "bronze"."geap_cl81_endereco_cliente" CL81_1
    ON CL81_1.nroinscricao = F.nroinscricao
   AND CL81_1.seqcliente = F.seqcliente
   AND (CL81_1.dtainibicao IS NULL OR CL81_1.dtainibicao > CURRENT_DATE)
LEFT JOIN "bronze"."geap_cl81_endereco_cliente" CL81_2
    ON CL81_2.nroinscricao = F.nroinscricao
   AND (CL81_2.dtainibicao IS NULL OR CL81_2.dtainibicao > CURRENT_DATE)
WHERE F.nrocontratado IN (21101914, 17114403)
  AND year(F.dtaatendimento) >= 2025
