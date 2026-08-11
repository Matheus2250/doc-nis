-- =============================================================================
-- FATO PGC — PROGRAMA DE GERENCIAMENTO DE CRÔNICOS (PAINEL ATENÇÃO À SAÚDE)
-- Guias quitadas (GUIA_QUITADA) cujos procedimentos pertencem à lista de
-- serviços PGC, cruzadas com as dimensões de contratado, cliente, UA e serviço.
-- Arquivo documentado: ..\painel_atencao_a_saude_fato_pgc.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: T-SQL (SQL Server) — conforme doc GEPROM
-- OBSERVAÇÕES:
--   * Todos os joins INNER (apenas itens com todas as dimensões resolvidas);
--     D034_OBS_CLIENTE é LEFT JOIN morto (DESRESUMO comentado).
--   * VLRGUIA repete o valor total da guia em todas as linhas de item da GSP.
-- =============================================================================

SELECT
    SS13.NROUA,
    D030.NROINSCRICAO,
    D030.SEQCLIENTE,
    D024.NROCONTRATADO,
    PS01.NROSERVICO,
    FT001.DTAQUITADA,
    FT001.NROGSP,
    FT003.DTAATENDIMENTO,
    FT001.VLRCALCULADO AS VLRGUIA,   -- valor total da guia (repete por item)
    FT003.VLRCALCULADO AS VLRITEM,   -- valor do item
    FT003.QTDSERVICO
    -- 'SITUAÇÃO DO BENEFICIARIO' = D034_OBS_CLIENTE.DESRESUMO  -- ? comentado no original
FROM GUIA_QUITADA.FT003_ITEM FT003
INNER JOIN GUIA_QUITADA.FT001_GUIA FT001
    ON FT001.NROGSP = FT003.NROGSP
INNER JOIN CADASTRO_CONTRATADO.D024_CONTRATADO D024
    ON D024.NROCONTRATADO = FT001.NROCONTRATADO
INNER JOIN CADASTRO_CLIENTE.D030_CLIENTE D030
    ON D030.NROINSCRICAO = FT001.NROINSCRICAO
   AND D030.SEQCLIENTE   = FT001.SEQCLIENTE
INNER JOIN DBSECURITY.SS13_UNIDADE_ADMINISTRATIVA SS13
    ON SS13.NROUA = FT001.NROUA
INNER JOIN PLANO_SAUDE.PS01_SERVICO PS01
    ON PS01.NROSERVICO = FT003.NROSERVICO
LEFT JOIN PLANO_SAUDE.D034_OBS_CLIENTE D034
    ON D034.NROOBS = D030.NROOBS      -- join morto: nenhuma coluna selecionada
WHERE FT003.NROSERVICO IN (
    -- TODO: preencher os 34 códigos PGC (faixa 97890014 ... 97960209,
    --        incl. 97860115 / 97880060) — lista idêntica à da query prata
    --        'Guias PGC' (painel_atencao_a_saude_guias_pgc.sql)
    97890014,
    -- ? demais códigos não documentados individualmente no .md
    97960209
)
  AND FT003.DTAATENDIMENTO >= '2017-01-01'   -- hardcoded: marco inicial do programa (sem teto)
  AND FT003.VLRCALCULADO > 0                 -- exclui itens sem valor calculado
