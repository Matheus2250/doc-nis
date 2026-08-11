-- =============================================================================
-- DIMENSÃO CONTRATADO (CADASTRO + STATUS DO CONTRATO)
-- Monta a dimensão de contratados — cadastro (D024), classe, grupo econômico,
-- status vigente do contrato (geap_pr231) e flag de divulgação na rede — 1 linha
-- por contratado.
-- Documentação: ..\aws_dimensao_contratado.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * Filtro opcional "apenas ativos" (BC.nrostatus = 3) comentado
-- =============================================================================

WITH latest_bc AS (
    SELECT
        contratadoid,
        nrostatus,
        dtaatualizacao,
        ROW_NUMBER() OVER (
            PARTITION BY contratadoid
            ORDER BY dtaatualizacao DESC
        ) AS rn
    FROM "bronze"."geap_pr231_contratado_contrato"
)

SELECT DISTINCT
    D024.nrocontratado,
    D024.IdMF AS CNPJ,
    D024.nmefantasia,
    D045.desclasse,
    PR165.nmegrpeconomico,
    D024.uf,
    D024.cidade,
    D024.nrocidade,
    BP.stadivulgadonarede,
    BC.nrostatus
FROM latest_bc BC
LEFT JOIN "bronze"."geap_d024_contratado" D024
    ON BC.contratadoid = D024.nrocontratado
LEFT JOIN "bronze"."geap_d045_classe_contratado" D045
    ON D024.nroclasse = D045.nroclasse
LEFT JOIN "bronze"."geap_pr166_grupo_economico_raiz_cnpj" PR166
    ON D024.codcgccpf = PR166.nroraizcnpj
LEFT JOIN "bronze"."geap_pr165_grupo_economico" PR165
    ON PR166.grupoeconomicoid = PR165.grupoeconomicoid
LEFT JOIN "bronze"."geap_viw017_contratado" BP
    ON D024.nrocontratado = BP.contratadoid
LEFT JOIN "bronze"."geap_d044_cidade" D044 -- join morto conforme .md: coluna não usada
    ON D024.nrocidade = D044.nroCidade
WHERE BC.rn = 1
  -- AND BC.nrostatus = 3 -- (opcional) apenas ativos
ORDER BY D024.nrocontratado
