-- =============================================================================
-- PROGRAMAS ASSISTENCIAIS — NUTRIÇÃO
-- Atendimentos de nutrição (~3.080 nroservico) de beneficiários participantes
-- de programas assistenciais (PGC — Programa de Gerenciamento de Crônicos —
-- ou Internação Domiciliar) no faturamento.
-- Arquivo original documentado: queries\Query's\Programas Assistenciais - Nutrição.txt
-- Documentação: ..\programas_assistenciais_nutricao.md
--
-- PARÂMETROS:
--   * Serviços PGC (hardcoded: 34 códigos 9789xxxx/9791xxxx/9786xxxx/9788xxxx)
--   * Internação Domiciliar (hardcoded: nrotpointernacao_reg = 1 e nroregimeinternacao_reg = 3)
--   * Serviços de nutrição (hardcoded: 3.079 códigos — linhas 44–3124 do arquivo)
--   * dtaatendimento >= 2021-01-01; vlrcalculado > 0; nroregimeinternacao_reg <> 1
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.

WITH programas AS (
    SELECT DISTINCT idcliente, 'PGC' AS programa
    FROM prata.faturamento_consolidado
    WHERE nroservico IN (
        -- TODO: lista de 34 códigos de serviços PGC não documentada no .md
        -- (faixa 9789xxxx/9791xxxx/9786xxxx/9788xxxx)
        97890000 -- ? placeholder — substituir pela lista real
    )
    UNION
    SELECT DISTINCT idcliente, 'INTERNACAO_DOMICILIAR' AS programa
    FROM prata.faturamento_consolidado
    WHERE nrotpointernacao_reg = 1
      AND nroregimeinternacao_reg = 3
)
SELECT
    f.nroua AS sk_localizacao,
    f.ua,
    f.nroinscricao,
    f.seqcliente,
    f.idcliente AS sk_beneficiario,
    f.nrocontratado AS sk_prestador,
    f.nroservico AS sk_servico,
    f.nmeservico,
    f.dtaquitada,
    f.nrogsp,
    f.dtaatendimento,
    f.vlrcalculado,
    f.qtdinformada AS qtdservico,
    f.qtdpaga,
    p.programa
FROM prata.faturamento_consolidado f
INNER JOIN programas p
    ON f.idcliente = p.idcliente
WHERE f.nroservico IN (
        -- TODO: lista de 3.079 códigos de serviços de nutrição não documentada no .md
        -- (arquivo original: linhas 44–3124)
        00000000 -- ? placeholder — substituir pela lista real
    )
  AND DATE(f.dtaatendimento) >= DATE '2021-01-01'
  AND f.vlrcalculado > 0
  AND f.nroregimeinternacao_reg <> 1
