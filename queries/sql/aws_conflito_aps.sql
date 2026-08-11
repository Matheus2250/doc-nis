-- =============================================================================
-- CLASSIFICAÇÃO DE EVENTOS COM CONFLITO APS (faturamento_consolidado)
-- Classifica cada item de GSP faturado em tipo de evento (Consulta de Urgência,
-- Consulta Eletiva, TEA, Oncologia, Terapias, PGC, APS, Exames, Internação,
-- Odontologia, MAT/MED, OPME, Outros) e tipo de atendimento
-- (ASSISTENCIAL/ODONTOLOGIA), marcando itens vinculados a internações pela
-- autorização — base para análises de conflito de classificação APS.
-- Documentação: ..\aws_conflito_aps.md
-- Arquivo original: queries\Query's\AWS - Conflito APS.txt
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível. Validar antes de executar.
--
-- PARÂMETROS:
--   * Janela de análise hardcoded: dtaatendimento BETWEEN '2024-01-01' AND current_date
--   * Listas de NroServico hardcoded nos CASEs (urgência, eletiva, TEA, PGC, APS)
-- =============================================================================

WITH

-- Itens de internação (NroTpoGsp = 11) com tipo de internação derivado
INTERNACAO AS (
    SELECT DISTINCT
        F.NroGsp,
        F.Autorizacao,
        CASE
            WHEN F.NroServico IN (98012053, 98012010, 98012029, 98012169, 98012126,
                                  98012134, 98012118, 98012142, 98012150, 98012002,
                                  50000543, 50000551) THEN 'Domiciliar'
            ELSE 'Hospitalar'
        END AS TpoInt
    FROM prata.faturamento_consolidado F
    WHERE F.NroTpoGsp = 11
    -- ? INTERNACAO.NroGsp é coluna morta: o join seguinte é por Autorizacao
),

-- Todas as GSPs (qualquer NroTpoGsp) cuja autorização tem ao menos uma
-- internação — propaga o flag de internação para a autorização inteira
Guias_Internacao AS (
    SELECT DISTINCT
        F.NroGsp,
        I.TpoInt
    FROM prata.faturamento_consolidado F
    JOIN INTERNACAO I ON F.Autorizacao = I.Autorizacao
),

-- Todos os itens das GSPs envolvidas, enriquecidos com TpoInt
Internacao_completa AS (
    SELECT
        F.*,
        G.TpoInt
    FROM prata.faturamento_consolidado F
    JOIN Guias_Internacao G ON F.NroGsp = G.NroGsp
)

SELECT
    F.CidadePrestador,
    F.NroContratado,
    -- TODO: AnoMes não documentado — provável ano-mês derivado de DtaAtendimento
    CAST(date_format(date(F.DtaAtendimento), '%Y%m') AS INT) AS AnoMes, -- ?
    YEAR(date(F.DtaAtendimento)) AS Ano,
    MONTH(date(F.DtaAtendimento)) AS Mes,
    F.NroTpoGsp,
    F.Autorizacao,
    F.NroGsp,
    F.VlrCalculado,
    F.VlrTotalInformadoPrestador AS VlrInformado,
    F.VlrGlosa,
    F.QtdPaga,
    F.SglConveniada,
    F.UFBeneficiario,
    F.NroPlano,
    F.IDCliente,
    F.nrocidadebeneficiario,
    PS01.NroServico,
    PS01.NmeServico,
    PS49.NmeGrpSIP,
    PS50.NmeSubGrpSIP,
    F.DtaAtendimento,
    F.tpointernacao_reg,
    F.carateratendimento_fat,
    IC.TpoInt,
    -- Tipo de atendimento: ODONTOLOGIA / ASSISTENCIAL
    CASE
        WHEN F.NroTpoGsp IN (17, 19) OR PS49.NroGrpSIP = 85 THEN 'ODONTOLOGIA'
        ELSE 'ASSISTENCIAL'
    END AS TpoAtendimento,
    -- TpoEvento: CASE avaliado em ordem — a 1ª condição verdadeira vence
    CASE
        WHEN F.NroServico IN (/* lista de urgência */) -- ? lista não documentada no .md (ex.: 10101705)
             AND IC.NroGsp IS NULL THEN 'Consulta de Urgência'
        WHEN F.NroServico IN (/* lista de eletiva */) -- ? lista não documentada no .md (ex.: 10101659)
             AND IC.NroGsp IS NULL THEN 'Consulta Eletiva'
        WHEN F.NroServico IN (/* lista TEA */) -- ? lista não documentada no .md
             AND IC.NroGsp IS NULL THEN 'TEA'
        WHEN PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)
             AND IC.NroGsp IS NULL THEN 'Oncologia'
        WHEN F.NroServico NOT IN (/* lista TEA */) -- ? mesma lista TEA
             AND PS49.NroGrpSIP = 30
             AND IC.NroGsp IS NULL THEN 'Terapias Exceto TEA'
        WHEN F.NroServico IN (/* lista PGC */) -- ? lista não documentada no .md
             AND IC.NroGsp IS NULL THEN 'PGC'
        -- APS não exige IC.NroGsp IS NULL: serviço APS vence a Internação
        WHEN F.NroServico IN (98303503, 97930288, 97930261, 97930300, 97930296,
                              97930378) THEN 'APS'
        WHEN PS49.NroGrpSIP = 20 AND IC.NroGsp IS NULL THEN 'Exames'
        WHEN IC.NroGsp IS NOT NULL THEN 'Internação'
        WHEN PS49.NroGrpSIP = 85 THEN 'Odontologia'
        -- OR NULL: serviço sem grupo SIP cai em MAT/MED (vence antes do OPME)
        WHEN PS49.NroGrpSIP IN (81, 80, 82) OR PS49.NroGrpSIP IS NULL THEN 'MAT/MED'
        WHEN PS49.NroGrpSIP = 96 OR PS49.NroGrpSIP IS NULL THEN 'OPME'
        ELSE 'Outros'
    END AS TpoEvento
FROM prata.faturamento_consolidado F
-- Enriquecimento por item: chave completa (5 campos, efetivamente 1:1)
LEFT JOIN Internacao_completa IC
    ON F.NroGsp = IC.NroGsp
   AND F.NroFolha = IC.NroFolha
   AND F.NroItem = IC.NroItem
   AND F.NroTpoItem = IC.NroTpoItem
   AND F.NroServico = IC.NroServico
-- Cadeia SIP: serviço → subgrupo → grupo
LEFT JOIN "bronze"."geap_ps01_servico" PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN "bronze"."geap_ps50_sub_grupo_sip" PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN "bronze"."geap_ps49_grupo_sip" PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
-- Exclui GSPs de recurso/vinculadas
WHERE F.NroTpoGsp <> 18
  AND date(F.DtaAtendimento) BETWEEN date '2024-01-01' AND current_date
-- Sem filtro de contratado/remessa: varre faturamento_consolidado inteiro na janela
