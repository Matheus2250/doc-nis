-- =============================================================================
-- DWGEAP/GEPROM — FATO_AUXILIO_FINANCEIRO (EXTRAÇÃO SQL SERVER)
-- Script T-SQL de extração do fato de auxílio financeiro do DW GEAP (schema
-- GEPROM): itens de guias quitadas (GUIA_QUITADA) cujos serviços estejam na
-- lista de auxílio financeiro (65 códigos), desde 2017-01-01.
-- Documentação: ..\painel_atencao_a_saude_dwgeap_geprom_fato_auxilio_financeiro.md
-- Arquivo original documentado: queries\Query's\Painel Atenção à Saúde\DWGEAP.GEPROM.FATO_AUXILIO_FINANCEIRO.sql
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- ATENÇÃO: NÃO é Athena/Presto — é T-SQL (SQL Server do DW; GUIA_QUITADA.DBO.*).
--
-- PARÂMETROS:
--   * @DATA_INICIO = '2017-01-01' — editável (início da janela)
--   * FT003_ITEM.NROSERVICO IN (65 códigos) — hardcoded
-- =============================================================================

DECLARE @DATA_INICIO DATE = '2017-01-01';

SELECT
    SS13.NROUA AS NroUa,
    FT001.NROINSCRICAO,
    FT001.SEQCLIENTE,
    FT001.NROCONTRATADO,
    FT003.NROSERVICO,
    FT003.NROGSP,
    FT003.DTAATENDIMENTO,
    FT001.DTAQUITADA,
    FT001.VLRCALCULADO AS VLRGUIA,
    FT003.VLRCALCULADO AS VLRITEM,
    FT003.QTDSERVICO
FROM GUIA_QUITADA.DBO.FT003_ITEM FT003
INNER JOIN GUIA_QUITADA.DBO.FT001_GUIA FT001
    ON FT001.NROGSP = FT003.NROGSP
INNER JOIN CADASTRO_CONTRATADO.DBO.D024_CONTRATADO D024
    ON D024.NROCONTRATADO = FT001.NROCONTRATADO
INNER JOIN CADASTRO_CLIENTE.DBO.D030_CLIENTE D030
    ON D030.NROINSCRICAO = FT001.NROINSCRICAO
   AND D030.SEQCLIENTE = FT001.SEQCLIENTE
INNER JOIN DBSECURITY.DBO.SS13_UNIDADE_ADMINISTRATIVA SS13
    ON SS13.NROUA = FT001.NROUA
INNER JOIN PLANO_SAUDE.DBO.PS01_SERVICO PS01
    ON PS01.NROSERVICO = FT003.NROSERVICO
-- Join morto: D034_OBS_CLIENTE não é selecionada (documentado no .md)
LEFT JOIN PLANO_SAUDE.DBO.D034_OBS_CLIENTE D034
    ON D034.NROOBS = D030.NROOBS
WHERE FT003.NROSERVICO IN (
    -- TODO: 65 códigos de auxílio financeiro — lista não documentada no .md
    -- (ex.: 97060046, 97030201 ... 97030457, 97100030, 97910163, 97960098, 9xxxxxxx)
    97060046,
    97030201
    -- TODO: demais 63 códigos
)
  AND FT003.DTAATENDIMENTO BETWEEN @DATA_INICIO AND GETDATE();
