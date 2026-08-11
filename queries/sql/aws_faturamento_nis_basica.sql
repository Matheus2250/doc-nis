-- =============================================================================
-- FATURAMENTO BÁSICO POR NIS (EXTRATO SIMPLIFICADO)
-- Extrato simplificado dos itens faturados de um beneficiário em um contratado,
-- mês a mês, para conferência pontual de despesas.
-- Documentação: ..\aws_faturamento_nis_basica.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- PARÂMETROS:
--   * nrocontratado = 23021071 e nroinscricao = 1299568 hardcoded (trocar p/ demanda)
--   * Janela: dtaatendimento entre 2025-01-01 e current_date
-- =============================================================================
-- Validado via EXPLAIN (correçoes aplicadas) em 2026-08-08.
SELECT DISTINCT
    F.nrogsp,
    YEAR(F.dtaatendimento) AS anoatendimento,
    MONTH(F.dtaatendimento) AS mesatendimento,
    F.nroservico,
    F.nmeservico,
    F.nrotpogsp,
    F.qtdpaga,
    F.vlrtotalinformadoprestador,
    F.vlrcalculado,
    F.vlrglosa,
    F.vlrparticipacao,
    F.nroinscricao,
    F.seqcliente,
    F.idcliente,
    F.faixaetaria,
    F.idade,
    B.nmecliente,
    F.nrocontratado,
    F.nmecontratado,
    F.sglconveniada,
    F.ufprestador,
    F.cidadeprestador,
    F.nmefantasia,
    F.autorizacao,
    F.carateratendimento_reg
FROM prata.faturamento_consolidado F
LEFT JOIN prata.beneficiario B -- cadastro do beneficiario (fonte de nmecliente; faturamento_consolidado nao possui a coluna)
    ON F.nroinscricao = B.nroinscricao
    AND F.SeqCliente = B.seqcliente
WHERE F.nrocontratado = 23021071
  AND F.nroinscricao = 1299568
  AND date(F.dtaatendimento) BETWEEN date '2025-01-01' AND current_date
  -- AND F.nroservico = 90537939
  -- AND F.ufprestador = 'DF'
ORDER BY anoatendimento, mesatendimento
