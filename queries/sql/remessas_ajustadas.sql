-- =============================================================================
-- REMESSAS AJUSTADAS (ESPELHO TS × SISGEAP VIA guia_prestador)
-- Espelho de remessas (situação SISGEAP × TMS, valores, recursos e devoluções)
-- para uma lista de contratados a partir da tabela materializada
-- prata.guia_prestador — versão "pronta" da reconciliação TMS × SISGEAP.
-- Arquivo original documentado: queries\Query's\Remessas Ajustadas.txt
-- Documentação: ..\remessas_ajustadas.md
--
-- PARÂMETROS:
--   * nrocontratado IN (...): lista NÃO salva no arquivo original —
--     o arquivo termina em "where nrocontratado in ("; preencher na execução
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- CORREÇÕES APLICADAS (schema real):
--   * substr() sobre colunas timestamp (dtaentrada/dtaquitada/*rec*/dt_devolucao)
--     → CAST AS VARCHAR antes do recorte (Athena não aceita substr em timestamp).

SELECT
    nrocontratado,
    nmecontratado,
    nroprotocolo,
    nrolote,
    nrogsp,
    substr(CAST(dtaentrada AS VARCHAR), 1, 10) AS dtaentrada,
    substr(CAST(dtaquitada AS VARCHAR), 1, 10) AS dtaquitada,
    vlrinformado,
    vlrcalculado,
    glosa,
    TRANSLATE(situacao_sisgeap,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS situacao_sisgeap,
    TRANSLATE(situacaotms,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS situacaotms,
    tem_recurso,
    nrogsprecsigeap,
    nrogsprectms,
    remessarecsigeap,
    remessarectms,
    TRANSLATE(situacao_rec_sisgeap,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS situacao_rec_sisgeap,
    TRANSLATE(situacao_rec_tms,
        'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ',
        'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC') AS situacao_rec_tms,
    substr(CAST(dtaentrada_rec AS VARCHAR), 1, 10) AS dtaentrada_rec,
    substr(CAST(dtaquitada_rec AS VARCHAR), 1, 10) AS dtaquitada_rec,
    vlrinformado_rec,
    vlrcalculado_rec,
    vlrglosa_rec,
    substr(CAST(dt_devolucao AS VARCHAR), 1, 10) AS dt_devolucao,
    obs_devolucao
FROM prata.guia_prestador
WHERE nrocontratado IN (
    -- TODO: preencher lista de códigos — lista de contratados pendente no arquivo original (arquivo truncado)
    0 -- ? placeholder — preencher com os contratados da demanda
)
