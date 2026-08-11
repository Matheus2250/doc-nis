-- =============================================================================
-- FATO INTERNAÇÃO DOMICILIAR — PAINEL ATENÇÃO À SAÚDE
-- Monta a fato de internação domiciliar a partir da staging GEPROM.GUIAS_ID,
-- enriquecida com complexidade, posse de pacote, UF (dimensão localização)
-- e descrição do serviço.
-- Arquivo documentado: ..\painel_atencao_a_saude_fato_internacao_domiciliar.md
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
--
-- AMBIENTE: T-SQL (SQL Server) — conforme doc GEPROM
-- OBSERVAÇÕES:
--   * Sem WHERE próprio — o recorte de domínio (internação domiciliar) foi
--     aplicado na construção da staging STG.GEPROM.GUIAS_ID.
--   * Acentos corrompidos no original ('N�O', 'M�DIA') — normalizados aqui.
-- =============================================================================

SELECT
    L.ABRUA                                           AS SGLESTADO,        -- UF da UA da autorização
    A.ANOMESATENDIMENTO,                                                   -- ano-mês do atendimento (AAAAMM)
    A.NROSENHAAUTORIZACAOMAE,                                              -- senha da autorização mãe
    A.NROTPOSOLICITACAO,
    A.NROREGIMEINTERNACAO,
    A.NROTPOINTERNACAO,
    CONVERT(VARCHAR(10), A.DTAALTA, 103)              AS DTAALTA,          -- dd/MM/yyyy
    CASE
        WHEN B.PACOTE = 1 THEN 'SIM'
        ELSE 'NÃO'                                                         -- NULL (sem registro) também vira 'NÃO'
    END                                               AS POSSUIPACOTE,
    -- ? cadeia de complexidade descrita como "vencendo o maior"; quando os
    --   três campos são NULL o default é 'BAIXA' (faltas de registro ficam 'BAIXA')
    CASE
        WHEN B.ALTACOMPLEXIDADE = 1 THEN 'ALTA'
        WHEN B.MEDIACOMPLEXIDADE = 1 THEN 'MÉDIA'
        ELSE 'BAIXA'
    END                                               AS COMPLEXIDADE,
    A.NROGSP,
    A.NROAUTORIZACAO,
    A.NROCONTRATADO,
    L.NROUA,
    A.NROTPOGSP,
    A.NROCARTAO,
    A.NROINSCRICAO,
    A.SEQCLIENTE,
    CONVERT(VARCHAR(10), A.DTABASECALCULO, 103)       AS DTABASECALCULO,   -- dd/MM/yyyy
    CONVERT(VARCHAR(10), A.DTAQUITADA, 103)           AS DTAQUITADA,       -- dd/MM/yyyy
    CONVERT(VARCHAR(10), A.DTAATENDIMENTO, 103)       AS DTAATENDIMENTO,   -- dd/MM/yyyy
    A.NROSERVICO,
    CONVERT(INT, A.QTDSERVICO)                        AS QTDSERVICO,
    A.VLRCALCULADO,
    A.VLRPARTICIPACAO,
    A.BASE                                                                 -- 'QUITADA' / 'FATURAMENTO_OK' (herdada da staging)
FROM GEPROM.GUIAS_ID A
LEFT JOIN GEPROM.NIVEL_COMPLEXIDADE B
    ON A.NROSENHAAUTORIZACAOMAE = B.NROSENHAAUTORIZACAOMAE
   AND A.ANOMESATENDIMENTO     = B.ANOMESATENDIMENTO
INNER JOIN CONFORMADAS.DIM_LOCALIZACAO L
    ON A.NROUAINT = L.NROUA                          -- UA da autorização (não a da guia)
LEFT JOIN CONFORMADAS.DIM_SERVICO PS01
    ON A.NROSERVICO = PS01.NROSERVICO                -- join morto: nenhuma coluna usada no SELECT
-- Joins comentados no original (código morto):
-- LEFT JOIN PLANO_SAUDE.DBO.D038_ORGAO_LOCAL OL ON A.NROUAINT = OL.NROUAINT
-- LEFT JOIN PLANO_SAUDE.DBO.PS01_SERVICO PS ON A.NROSERVICO = PS.NROSERVICO
-- ? NENHUM WHERE: filtrar ANOMESATENDIMENTO/DTAATENDIMENTO externamente
--   quando a janela precisar ser menor que o marco da staging (>= 201901)
