-- =============================================================================
-- PAINEL ATENÇÃO À SAÚDE — DIMENSÃO BENEFICIÁRIOS DOS PROGRAMAS
-- Dimensão de beneficiários que participaram de programas assistenciais (PGC,
-- Tratamento Seriado, Hiperdia e Internação Domiciliar) desde 2021, com o
-- cadastro mais recente de cada beneficiário (última dataatualizacao) e chave
-- SK_BENEFICIARIO, sem acentos nos campos de texto.
-- Documentação: ..\painel_atencao_a_saude_dimensao_beneficiarios_programas.md
-- Arquivo original documentado: queries\Query's\Painel Atenção à Saúde\Dimensão Beneficiários Programas.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * nroservico IN (...) — 61 códigos hardcoded (34 PGC + 16 TS + 11 Hiperdia)
--   * DATE(dtaatendimento) >= DATE '2021-01-01' — janela do painel
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
WITH beneficiarios_programas AS (
    -- Pares inscrição/seq dos usuários de programas assistenciais
    SELECT DISTINCT
        nroinscricao,
        seqcliente
    FROM prata.faturamento_consolidado
    WHERE (
            -- TODO: 61 códigos hardcoded (34 PGC + 16 Tratamento Seriado + 11 Hiperdia)
            -- lista não documentada no .md (ver painel_atencao_a_saude_dimensao_servicos_programas_assistenciais.md)
            nroservico IN (0) -- TODO: preencher lista de 61 codigos (34 PGC + 16 Tratamento Seriado + 11 Hiperdia)
            -- Internação domiciliar
            OR (nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3)
          )
      AND DATE(dtaatendimento) >= DATE '2021-01-01'
      AND vlrcalculado > 0
),

beneficiario_ultimo AS (
    -- Cadastro mais recente por par (inscrição, seq)
    SELECT
        b.*,
        ROW_NUMBER() OVER (PARTITION BY b.nroinscricao, b.seqcliente
                           ORDER BY b.dataatualizacao DESC) AS rn
    FROM prata.beneficiario b
    WHERE b.stareciprocidade = 0
)

SELECT
    CONCAT(CAST(b.nroinscricao AS VARCHAR), '-', CAST(b.seqcliente AS VARCHAR)) AS SK_BENEFICIARIO,
    b.nroinscricao,
    b.seqcliente,
    TRANSLATE(b.nmecliente,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS nmecliente,
    b.dtanascimento,                                -- ?: origem não documentada no .md
    b.idadeatual AS idade,
    b.sglsexo,                                      -- ?: origem não documentada no .md
    b.nrocpfcliente,                                          -- ?: origem não documentada no .md
    b.email,                                        -- ?: origem não documentada no .md
    b.telefone,                                     -- ?: origem não documentada no .md
    b.num_associado AS cib,
    TRANSLATE(b.logradourotitular,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS endereco,
    b.numerotitular AS numero,
    b.bairrotitular AS bairro,                      -- ?: coluna-fonte não documentada no .md
    TRANSLATE(b.nmecidadetitular,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS cidade,
    b.ufresidenciatitular AS uf,
    TRANSLATE(b.nmeplano,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS plano,
    b.situacao,                                     -- ?: coluna-fonte não documentada no .md
    b.dtacancelamento,
    b.sglconveniada,                                -- ?: origem não documentada no .md
    b.dataatualizacao
FROM beneficiario_ultimo b
INNER JOIN beneficiarios_programas bp
    ON b.nroinscricao = bp.nroinscricao
   AND b.seqcliente = bp.seqcliente
WHERE b.rn = 1
