-- =============================================================================
-- FATO TRATAMENTO SERIADO — PAINEL ATENÇÃO À SAÚDE
-- Guias quitadas cujos procedimentos pertencem à lista de serviços de
-- tratamento seriado (16 códigos), cruzadas com as dimensões de contratado,
-- cliente, UA e serviço. Mesmo esqueleto do FATO_PGC.
-- Arquivo documentado: ..\painel_atencao_a_saude_fato_tratamento_seriado.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: T-SQL (SQL Server) — conforme doc GEPROM
-- OBSERVAÇÕES:
--   * Junções INNER em cadeia a partir do item; D034_OBS_CLIENTE é LEFT JOIN
--     morto (nenhuma coluna selecionada).
--   * Sem agregação: uma linha por item; VLRGUIA se repete em cada item da GSP.
-- =============================================================================

SELECT
    FT003.DTAATENDIMENTO,
    PS01.NROSERVICO,
    SS13.NROUA,
    D024.NROCONTRATADO,
    D030.NROINSCRICAO,
    D030.SEQCLIENTE,
    FT001.NROGSP,
    FT001.VLRCALCULADO AS VLRGUIA,   -- valor total da guia (repete por item)
    FT003.VLRCALCULADO AS VLRITEM,   -- valor do item
    FT001.DTAQUITADA,
    FT003.QTDSERVICO                 -- quantidade de sessões/serviços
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
    -- TODO: preencher os 16 códigos de tratamento seriado (faixa
    --        97870803 ... 97930180; ex.: 97870803, 97870811, 9792xxxxx/9793xxxxx)
    --        — lista idêntica à da query prata 'Guias Tratamento Seriado'
    --        (painel_atencao_a_saude_guias_tratamento_seriado.sql)
    97870803,
    -- ? demais códigos não documentados individualmente no .md
    97930180
)
  AND FT003.DTAATENDIMENTO >= '2017-01-01'   -- hardcoded: marco inicial (sem teto)
  AND FT003.VLRCALCULADO > 0                 -- exclui itens sem valor calculado
