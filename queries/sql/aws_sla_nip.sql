-- =============================================================================
-- SLA DE QUESTIONAMENTOS NIP (notificação → resposta → homologação → envio)
-- Mede em dias úteis (sem fins de semana; feriados NÃO descontados) cada etapa do
-- ciclo NIP e classifica cada etapa como dentro/fora do prazo, para 5 NIPs.
-- Documentação: ..\aws_sla_nip.md
-- Arquivo original: queries\Query's\AWS - SLA NIP.txt
--
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- PARÂMETROS (hardcoded no SELECT final):
--   * DtaNotificacao >= DATE '2025-01-01'
--   * Cancelado = 'NÃO'
--   * NroGeapNip IN (192000, 192010, 192060, 192070, 191950)
--   * Faixas de prazo por etapa: 1, 3, 1, 10 e 5 dias úteis
--   * Semáforo por horas restantes: 36h / 12h
-- =============================================================================

WITH q_sem_resp AS (
    -- Questionamentos sem nenhuma resposta
    SELECT DISTINCT
        Q.NroQuestionamento
    FROM "bronze"."geap_nip017_questionamento" Q
    LEFT JOIN "bronze"."geap_nip019_resposta_questionamento" R
        ON R.NroQuestionamento = Q.NroQuestionamento
    WHERE R.NroQuestionamento IS NULL
),

iter_min AS (
    -- Reiteração mais antiga dos questionamentos sem resposta
    SELECT
        NroQuestionamento,
        MIN(nroreinteracaoid) AS NroIteracaoId  -- coluna real: nroreinteracaoid (geap_nip029)
    FROM "bronze"."geap_nip029_iteracao_questionamento"
    WHERE NroQuestionamento IN (SELECT NroQuestionamento FROM q_sem_resp)
    GROUP BY NroQuestionamento
),

iter_total AS (
    -- Total de iterações por questionamento
    SELECT
        NroQuestionamento,
        COUNT(*) AS QtdTotalIteracao
    FROM "bronze"."geap_nip029_iteracao_questionamento"
    GROUP BY NroQuestionamento
),

VNIP AS (
    -- A grande junção: questionamento + NIP + notificação + beneficiário + usuários
    SELECT
        Q.NroGeapNip,
        Q.NroQuestionamento,
        NIP001.NroDemanda,
        NIP001.NroProtocolo,
        NIP001.DtaNotificacao,
        Q.DtaAtualizacao AS DtaQuestionamento,       -- ? nip017 não possui data de criação — usa dtaatualizacao
        R.DtaAtualizacaoResposta AS DtaResposta,
        R.DtaAtualizacaoHomologacao AS DtaHomologacao,
        R2.DtaAtualizacaoHomologacao AS DtaRejeita,  -- ? nip019 não possui data de rejeição — usa data de homologação da geradora
        NIP007.DtaAtualizacao AS DtaAtualizacaoNIP007,
        Q.NroLotacaoResponsavelHomologacao,           -- ? nomes das colunas não documentados no .md
        SS17D.NmeLotacao AS NmeLotacaoDestino,
        SS13.NmeUa AS NmeUaDestino,
        D030.NmeCliente,
        date_diff('day', NIP001.DtaNotificacao, Q.DtaPrazoResposta) AS Prazo,  -- ? prazo (dias) — computado: notificação até prazo de resposta
        date_diff('hour', current_timestamp, Q.DtaPrazoResposta) AS PrazoResposta,  -- ? horas restantes até o prazo de resposta
        CASE
            WHEN R.TxtResposta IS NOT NULL THEN 'SIM'
            ELSE 'NÃO'
        END AS Respondido,
        CASE
            WHEN Q.DtaCancelamento IS NOT NULL THEN 'SIM'
            ELSE 'NÃO'
        END AS Cancelado,
        CASE
            WHEN R2.StaRejeitaResposta = 1 THEN 'SIM'
            ELSE 'NÃO'
        END AS Rejeitado,                             -- ? rejeição vem da resposta geradora (R2)
        R2.TxtComplementoHomologacao AS MotivoRejeicao,  -- ? complemento de homologação da resposta geradora
        R2.TxtResposta AS TxtSubstituiMensagem,       -- ? texto da resposta geradora (substituta)
        COALESCE(iter_min.NroIteracaoId, 0) AS NroIteracaoId,
        COALESCE(iter_total.QtdTotalIteracao, 0) AS QtdTotalIteracao,
        row_number() OVER (ORDER BY R2.DtaAtualizacaoResposta, R.DtaAtualizacaoResposta) AS Ordenacao  -- ? ORDER BY exato não documentado
    FROM "bronze"."geap_nip017_questionamento" Q
    JOIN "bronze"."geap_nip007_ans_detalhamento_nip" NIP007
        ON NIP007.NroGeapNip = Q.NroGeapNip
    JOIN "bronze"."geap_nip001_ans_registro_notificacao" NIP001
        ON NIP001.NroGeapNip = Q.NroGeapNip
    LEFT JOIN "bronze"."geap_nip019_resposta_questionamento" R
        ON R.NroQuestionamento = Q.NroQuestionamento
    LEFT JOIN "bronze"."geap_nip019_resposta_questionamento" R2
        ON R2.NroRespostaQuestionamento = Q.NroRespostaGeradora
    LEFT JOIN "bronze"."geap_nip031_ans_situacao_homologacao" NIP031
        ON NIP031.NroStaHomologacao = R.StaHomologacao  -- ? chave exata não documentada (nip019 não possui NroSituacaoHomologacao)
    LEFT JOIN "bronze"."geap_d030_cliente" D030
        ON NIP007.NroInscricao = D030.NroInscricao
       AND NIP007.SeqCliente = D030.SeqCliente
    -- Usuários (5 papéis com coluna real; o papel "rejeita" não tem coluna no nip019) — join por CPF (decimal(11,0))
    LEFT JOIN "bronze"."geap_ss01_usuario" UQ ON UQ.NroCpf = Q.UserId
    LEFT JOIN "bronze"."geap_ss01_usuario" UR ON UR.NroCpf = R.UserIdResposta
    LEFT JOIN "bronze"."geap_ss01_usuario" UH ON UH.NroCpf = R.UserIdHomologacao
    -- LEFT JOIN "bronze"."geap_ss01_usuario" UJ ON UJ.NroCpf = R.UserIdRejeita  -- coluna não existe no nip019 — join removido
    LEFT JOIN "bronze"."geap_ss01_usuario" UC ON UC.NroCpf = Q.UserIdCancelamento
    LEFT JOIN "bronze"."geap_ss01_usuario" UCR ON UCR.NroCpf = NIP007.UserIdResponsavel
    -- Lotações (3 aliases) — ? colunas exatas não documentadas no .md
    LEFT JOIN "bronze"."geap_ss17_lotacao" SS17R ON SS17R.NroLotacao = NIP007.NroLotacaoResponsavel
    LEFT JOIN "bronze"."geap_ss17_lotacao" SS17D ON SS17D.NroLotacao = Q.NroLotacaoDestino
    LEFT JOIN "bronze"."geap_ss17_lotacao" SS17H ON SS17H.NroLotacao = Q.NroLotacaoResponsavelHomologacao
    LEFT JOIN "bronze"."geap_ss13_unidade_administrativa" SS13 ON SS13.NroUa = Q.NroUaDestino  -- ? UA destino do questionamento (nip007 só tem NroUaNip)
    LEFT JOIN iter_min ON iter_min.NroQuestionamento = Q.NroQuestionamento
    LEFT JOIN iter_total ON iter_total.NroQuestionamento = Q.NroQuestionamento
),

-- ? Dias úteis entre duas datas (exclui sábado/domingo; feriados NÃO descontados):
--   cardinality(filter(sequence(data_inicial, data_final, INTERVAL '1' day),
--                      d -> day_of_week(d) NOT IN (6, 7)))
--   (a sintaxe de CTE "dias_uteis(inicio, fim)" do rascunho é SQL Server — inválida
--   no Trino; os CASEs dos 5 status/colunas Dias_* não foram documentados no .md e
--   permanecem como TODO abaixo)

-- TODO: os 5 status de etapa (Status_Notificacao_Questionamento, Status_Questionamento_Resposta,
-- Status_Resposta_Homologacao, Status_Notificacao_Max, Status_Homologacao_Envio) e as colunas
-- Dias_* dependem de CASEs com estados especiais não documentados em detalhe no .md
SELECT DISTINCT
    NroGeapNip,
    NroDemanda,
    NroProtocolo,
    DtaNotificacao,
    NroLotacaoResponsavelHomologacao,
    NmeLotacaoDestino,
    NmeUaDestino,
    -- ? Dias_Notificacao_Questionamento: dias úteis N→Q (prazo 1 dia útil)
    -- ? Dias_Questionamento_Resposta: dias úteis Q→R (prazo 3 dias úteis)
    -- ? Dias_Resposta_Homologacao: dias úteis R→H (prazo 1 dia útil)
    -- ? Dias_Notificacao_Max: dias úteis N→finalização (prazo 10, só quando NroSituacaoGeap = 7)
    -- ? Dias_Homologacao_Envio: dias úteis H→envio (prazo 5 dias úteis)
    DtaQuestionamento,
    DtaResposta,
    DtaHomologacao,
    DtaRejeita,
    DtaAtualizacaoNIP007,
    Respondido,
    Cancelado,
    Rejeitado,
    MotivoRejeicao,
    NroIteracaoId,
    QtdTotalIteracao,
    Ordenacao
FROM VNIP
WHERE date(VNIP.DtaNotificacao) >= DATE '2025-01-01'                    -- hardcoded — recorte temporal
  AND VNIP.Cancelado = 'NÃO'                                            -- hardcoded
  AND VNIP.NroGeapNip IN (192000, 192010, 192060, 192070, 191950)       -- hardcoded — lista de 5 NIPs
ORDER BY NroGeapNip
