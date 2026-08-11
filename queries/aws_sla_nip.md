# Query: SLA de Questionamentos NIP (notificação → resposta → homologação → envio)

> Arquivo: `queries\Query's\AWS - SLA NIP.txt`
> Uso: monitorar o ciclo de vida dos questionamentos NIP (ANS): mede em **dias úteis**
> cada etapa (Notificação → Questionamento → Resposta → Homologação → Envio),
> classifica cada etapa como dentro/fora do prazo (verde/amarelo/vermelho) e identifica
> questionamentos sem resposta, rejeitados e cancelados, para 5 NIPs específicos.

---

## 1. Objetivo

Para cada NIP (`NroGeapNip`) na lista filtrada, a query monta o histórico completo do
questionamento (quem perguntou, respondeu, homologou, rejeitou, cancelou) e calcula o
SLA de cada etapa usando **dias úteis** (fins de semana excluídos, feriados não
considerados):

- `Status_Notificacao_Questionamento` (N→Q, prazo 1 dia útil);
- `Status_Questionamento_Resposta` (Q→R, prazo 3 dias úteis);
- `Status_Resposta_Homologacao` (R→H, prazo 1 dia útil);
- `Status_Notificacao_Max` (N→finalização/atualização, prazo 10 dias úteis, só quando `NroSituacaoGeap = 7`);
- `Status_Homologacao_Envio` (H→envio, prazo 5 dias úteis).

Além disso, expõe o semáforo `Situacao` (1=verde, 2=amarelo, 3=vermelho) com base nas
**horas** restantes para o prazo de resposta, e os totais de iteração por questionamento.

---

## 2. Fluxo geral (CTEs)

```
geap_nip017_questionamento ──JOIN── geap_nip007_ans_detalhamento_nip (NroGeapNip)
      │                        ──JOIN── geap_nip001_ans_registro_notificacao (NroGeapNip)
      │                        ──JOIN── ss01_usuario (×6: pergunta, resposta, homologação, rejeita, cancelamento, CRE)
      │                        ──JOIN── ss17_lotacao (×3: responsável, homologação, destino) + ss13 UA + d030 cliente
      │                        ──LEFT── nip019 (resposta), nip019_2 (resposta geradora), nip031 (situação homologação)
      │
      │  ◄── q_sem_resp (questionamentos sem nenhuma resposta)
      │         │
      │         ├─► iter_min (menor iteração p/ sem-resposta)   ──► COALESCE(...,0) = NroIteracaoId
      │         └─► iter_total (total de iterações nip029)      ──► QtdTotalIteracao
      ▼
    VNIP (todas as colunas + Ordenacao = row_number global)
      ▼
SELECT DISTINCT ... (status por etapa com cardinality(filter(sequence(...))))
WHERE DtaNotificacao >= 2025-01-01 AND Cancelado = 'NÃO' AND NroGeapNip IN (192000, 192010, 192060, 192070, 191950)
ORDER BY NroGeapNip
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_nip017_questionamento` | bronze | Cabeçalho do questionamento (prazo de resposta, lotações, cancelamento) | — |
| `geap_nip007_ans_detalhamento_nip` | bronze | Detalhamento do NIP (inscrição/cliente, lotação responsável, situação GEAP) | — |
| `geap_nip001_ans_registro_notificacao` | bronze | Notificação ANS (número da demanda, protocolo, `DtaNotificacao`) | — |
| `geap_nip019_resposta_questionamento` | bronze | Respostas do questionamento (texto, homologação, usuários) — 2 joins (resposta atual e geradora) | — |
| `geap_nip029_iteracao_questionamento` | bronze | Iterações do questionamento (reiterações) | — |
| `geap_nip031_ans_situacao_homologacao` | bronze | Dicionário de situação da homologação (ex.: `Resposta Aceita`, `Encaminhamento`) | — |
| `geap_d030_cliente` | bronze | Nome do cliente (`NmeCliente`) | — |
| `geap_ss01_usuario` | bronze | Usuários (CPF) dos 6 papéis do fluxo | — |
| `geap_ss17_lotacao` | bronze | Lotações (responsável, destino, homologação) | — |
| `geap_ss13_unidade_administrativa` | bronze | UA destino → `AbrUa` | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Questionamento × NIP | `nip017.NroGeapNip = nip007.NroGeapNip` |
| NIP × notificação | `nip001.NroGeapNip = nip007.NroGeapNip` |
| Questionamento × resposta | `nip017.NroQuestionamento = nip019.NroQuestionamento` |
| Resposta geradora | `nip017.NroRespostaGeradora = nip019_2.NroRespostaQuestionamento` |
| Usuários | `nrocpf` = `userid`/`UserIdResposta`/`UserIdHomologacao`/`UserIdCancelamento`/`UserIdResponsavel` |
| Lotações | `NroLotacao*` → `ss17.NroLotacao` (3 aliases) |
| Cliente | `nip007 (NroInscricao, SeqCliente) = d030` |
| Iterações | `nip029.NroQuestionamento = nip017.NroQuestionamento` |

---

## 5. Detalhamento (CTE a CTE)

### `q_sem_resp`
- Questionamentos que **não possuem nenhuma resposta**: `LEFT JOIN nip019` com `r.NroQuestionamento IS NULL`.

### `iter_min`
- Para questionamentos sem resposta: `MIN(NroReinteracaoId)` por questionamento (reiteração mais antiga) — vira `NroIteracaoId` (0 se não houver).

### `iter_total`
- `COUNT(*)` de iterações por questionamento — vira `QtdTotalIteracao`.

### `VNIP` — a grande junção
- Seleciona dados do questionamento, do NIP, da notificação, do beneficiário (D030) e dos 6 usuários do fluxo.
- Prazos: `Prazo` (dias até o prazo de resposta) e `PrazoResposta` (horas restantes via `current_timestamp`).
- `Situacao` (semáforo): `1` se ≥ 36h restantes; `2` se < 36h e > 12h; `3` caso contrário (≤ 12h).
- `Respondido`: `'SIM'`/`'NÃO'` conforme `nip019.TxtResposta`.
- `Cancelado`: `'SIM'`/`'NÃO'` conforme `DtaCancelamento`.
- `MotivoRejeicao`/`Rejeitado`: vêm da **resposta geradora** (`nip019_2`), não da resposta atual.
- `Ordenacao`: `row_number()` **global** (sem PARTITION), ordenado por resposta geradora e data da resposta — usado só para ordenação de exibição.

### `SELECT` final (com `DISTINCT`)
- Para cada NIP da lista, calcula os 5 status de etapa e as colunas de dias úteis via
  `cardinality(filter(sequence(data_inicial, data_final, INTERVAL '1' day), d -> day_of_week(d) NOT IN (6,7)))`.
- Datas ausentes são substituídas por `current_date` (etapa ainda em andamento).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `date(VNIP.DtaNotificacao) >= DATE '2025-01-01'` | SELECT final (WHERE) | **hardcoded** — recorte temporal da análise |
| `VNIP.Cancelado = 'NÃO'` | SELECT final (WHERE) | hardcoded — exclui questionamentos cancelados |
| `VNIP.NroGeapNip IN (192000, 192010, 192060, 192070, 191950)` | SELECT final (WHERE) | **hardcoded** — lista fechada de 5 NIPs; remover para visão geral |
| Faixas de prazo por etapa (1, 3, 1, 10, 5 dias úteis) | CASEs do SELECT | hardcoded — regras de SLA de cada etapa |
| `36h / 12h` | CASE `Situacao` (VNIP) | hardcoded — semáforo por horas restantes |

---

## 7. Regras de negócio

- **Dias úteis = exclui sábado/domingo apenas** (feriados NÃO são descontados).
- Etapas com estados especiais sobrepõem as faixas de dias:
  - N→Q: se já há questionamento → `'Encaminhado'`; senão ≤ 1 dia útil → `1-No Prazo`, senão `2-Fora do prazo`.
  - Q→R: se respondido → `'Respondido'`; senão > 3 → fora; = 3 → vence hoje; senão dentro.
  - R→H: `'Resposta Aceita'`/`'Encaminhamento'` se a homologação for essa; senão faixas (1 dia útil).
  - N→Máx: `'Finalizada'` se `NroSituacaoGeap = 7`; senão faixas de 10 dias úteis.
  - H→Envio: `'Finalizada'` se situação 7; `'Encaminhamento'`; senão faixas de 5 dias úteis.
- `Situacao` (cores) usa **horas restantes** e `current_timestamp` (UTC do Athena).
- `Homologacao = COALESCE(NIP019.StaHomologacao, 1)` — sem resposta, assume "homologado" (1).
- `MotivoRejeicao` = complemento de homologação da **resposta geradora** (a que o substitui).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroGeapNip`, `NroDemanda`, `NroProtocolo`, `DtaNotificacao` | Identificação do NIP |
| `NroLotacaoResponsavelHomologacao` / `NmeLotacaoDestino` / `NmeUaDestino` | Áreas envolvidas |
| `Dias_Notificacao_Questionamento`, `Dias_Questionamento_Resposta`, `Dias_Resposta_Homologacao`, `Dias_Notificacao_Max`, `Dias_Homologacao_Envio` | Dias úteis por etapa |
| `Status_*` (5 status) | Classificação da etapa (dentro/vence hoje/fora/estados especiais) |
| `DtaQuestionamento`, `DtaResposta`, `DtaHomologacao`, `DtaRejeita`, `DtaAtualizacaoNIP007` | Datas de cada marco |
| `NmeLotacaoResponsavelHomologacao`, `UsuarioQuestionamento/Resposta/Homologacao/Rejeita` | Responsáveis (quando presentes) |
| `Ordenacao` | `row_number` global (ordem de apresentação) |

---

## 9. Cuidados e limitações

1. **Lista de NIPs hardcoded** (`IN (192000, 192010, 192060, 192070, 191950)`) — a query só retorna esses 5; para monitorar todos, remover o filtro.
2. **Feriados não descontados**: o "dia útil" ignora `geap_ta16_dia_nao_util` (diferente da `AWS - SLA OS`, que compensa feriados).
3. **`current_date`/`current_timestamp`** (UTC): etapas em andamento usam a data do dia; `PrazoResposta` em horas pode divergir do fuso local no fim do prazo.
4. **Múltiplas respostas por questionamento**: o `LEFT JOIN nip019` pode multiplicar linhas (uma resposta por questionamento é o esperado; `DISTINCT` no final mitiga duplicatas).
5. **`NIP019_2` (resposta geradora)**: se o questionamento não tem resposta geradora, `MotivoRejeicao`/`Rejeitado`/`TxtSubstituiMensagem` vêm NULL.
6. **Custo**: sem o filtro de data, varre todo o histórico de `nip017`/`nip007`; manter `DtaNotificacao >= 2025-01-01` (ou ajustar).
7. **`Ordenacao` global sem PARTITION** tem valor apenas informativo (a saída é `ORDER BY NroGeapNip`).

---

## 10. Como usar numa demanda

1. Ajuste a lista `NroGeapNip IN (...)` para os NIPs da demanda (ou remova para visão geral).
2. Ajuste `DtaNotificacao >= 'AAAA-MM-DD'` para o recorte desejado.
3. Leia o resultado:
   - `Status_Questionamento_Resposta = '3-Fora do prazo'` → questionamentos sem resposta vencendo.
   - `Situacao` (se exportar o CTE `VNIP`) → semáforo por horas restantes.
   - `Rejeitado`/`MotivoRejeicao` → respostas rejeitadas na homologação.
   - `Dias_Notificacao_Max` com `Status_Notificacao_Max = '3-Fora do prazo'` → NIPs estourando o prazo total.
4. Para incluir cancelados, remova `Cancelado = 'NÃO'`.

---

## 11. Referências relacionadas

- `queries\aws_nip.md` — query companheira do acervo (lista geral de NIPs com motivos e situação)
- `relações\cadastro.md` — contexto das tabelas `geap_d030`/`ss01`/`ss13`/`ss17` (beneficiário, usuários, lotação)
