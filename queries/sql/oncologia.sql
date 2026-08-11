-- =============================================================================
-- ONCOLOGIA — BASE DE FATURAMENTO ONCOLÓGICO (LAYOUT DE RELATÓRIO)
-- Extrai a base de faturamento oncológico de faturamento_consolidado
-- (subgrupos SIP de oncologia, excluindo uma lista fixa de serviços), com
-- layout fixo de colunas (várias sempre NULL) e enriquecimento de cliente,
-- plano, conveniada, contratado e grupo econômico.
-- Arquivo original documentado: queries\Query's\Oncologia.txt
-- Documentação: ..\oncologia.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS (hardcoded):
--   * NroSubGrpSIP IN (3030,3035,8102,8103,8104)
--   * YEAR(Dtaatendimento) >= 2024 AND Dtaatendimento <= current_date
--   * NroServico NOT IN (...~150 códigos 30301xxx-30313xxx e 30909xxx...)
-- =============================================================================

SELECT
    F.anomes      AS DT_OCORR,
    F.Dtaatendimento,
    F.nrotpogsp   AS "Tipo Guia",
    F.NroGsp,
    F.autorizacao AS NroAutorizacao,
    F.DtaBaseCalculo,
    F.DtaEntrada,
    F.idcliente   AS "Matrícula",
    F.Nroinscricao,
    F.SeqCliente,
    D030.nmecliente,
    F.idade,
    F.NroPlano,
    PS71.desplano,
    F.NroConveniada,
    D027.nmeconveniada,
    F.nroua,
    F.ua,
    F.ufbeneficiario AS UF_Benef,
    F.cidadebeneficiario,
    PR165.nmegrpeconomico AS "GRUPO ECONOMICO",
    F.NroContratado,
    F.nmecontratado,
    F.ufprestador AS UF_Prestador,
    F.cidadeprestador AS Cidade,
    D024.cep,
    D024.pessoafisjur AS PessoaFisJur,
    F.idmf        AS CPF_CNPJ,
    F.desclasse,
    F.NroGrpSIP   AS "Grupo sip",
    F.NroSubGrpSIP AS "SubGrupo sip",
    F.NroServico,
    F.nmeservico  AS NmeServico,
    F.qtdpaga     AS QtdServico,        -- ? prata.faturamento_consolidado usa qtdpaga (não qtdservico)
    F.vlrcalculado AS VlrTotalItem,     -- ? origem presumida (total pago do item)
    F.vlrtotalinformadoprestador AS VlrTotalItemInfPrest,
    F.vlrcalculado AS VlrCalculadoItem, -- ? origem presumida (mesmo valor de VlrTotalItem)
    F.vlrparticipacao AS VlrParticipacaoItem,
    F.vlrglosa,
    'faturamento_consolidado' AS BaseDeOrigem,
    -- Colunas sempre NULL (layout de relatório)
    NULL AS CodUsoX,
    NULL AS NroGspVinculada,
    NULL AS "Guia Principal",
    NULL AS Dta_autorizacao,
    NULL AS Dtacalculo,
    NULL AS DtaQuitada,
    NULL AS NroPagamento,
    NULL AS SitProcessamento,
    NULL AS SitDescricao,
    NULL AS CIB,
    NULL AS DtaAdesao,
    NULL AS dtacancelamento,
    NULL AS NrotabServico
FROM prata.faturamento_consolidado F
LEFT JOIN "bronze"."geap_d030_cliente" D030
    ON D030.nroinscricao = F.nroinscricao
   AND D030.seqcliente = F.seqcliente
LEFT JOIN "bronze"."geap_ps71_plano" PS71
    ON PS71.nroplano = F.nroplano
LEFT JOIN "bronze"."geap_d027_conveniada" D027
    ON D027.nroconveniada = F.nroconveniada
LEFT JOIN "bronze"."geap_d024_contratado" D024
    ON D024.nrocontratado = F.nrocontratado
LEFT JOIN "bronze"."geap_pr166_grupo_economico_raiz_cnpj" PR166
    ON PR166.nroraizcnpj = F.idmf   -- ? faturamento_consolidado não tem codcgccpf; idmf = CNPJ/CPF do prestador
LEFT JOIN "bronze"."geap_pr165_grupo_economico" PR165
    ON PR165.grupoeconomicoid = PR166.grupoeconomicoid
WHERE F.NroSubGrpSIP IN (3030, 3035, 8102, 8103, 8104)
  AND YEAR(F.Dtaatendimento) >= 2024
  AND F.Dtaatendimento <= current_date
  AND F.NroServico NOT IN (30301001, 30301002)  -- ? ~150 códigos 30301xxx-30313xxx e 30909xxx — substituir pela lista oficial
