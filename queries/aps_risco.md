# Query: APS — Score de Risco por Beneficiário/Ano

> Arquivo: `queries\Query's\APS - RISCO.txt`
> Uso: calcular **score de risco** anual de beneficiários de APS (Sírio DF/SP e
> Iron) a partir do faturamento desde 2024 — preventivos (mamografia/papanicolau/
> PSA), cardiovascular (CIDs), consultas eletivas/urgência e internações.

---

## 1. Objetivo

A query agrega, por **beneficiário × ano**, os eventos de saúde de 2024+ e produz:

- Identificação de APS: `'Sírio DF'`, `'Sírio SP'`, `'Iron'` ou `'Não'` (e conflito
  quando o CPF está nas duas fontes).
- **Score_Preventivos** (0–2): rastreio de mamografia/papanicolau/PSA em dia
  (12m) ou atrasado (24m).
- **Score_Cardiovascular** (0–3): quantidade de eventos com CID cardiovascular
  (I10–I13, E10–E14, E78, E66, J44, J45, I50, M80, M82).
- **Score_Risco** (soma de 4 componentes): preventivos + cardiovascular +
  eletivas + urgência.
- Contagens de consultas eletivas/urgência e **autorizações de internação**
  (hospitalar e domiciliar) no ano.

Permite responder: "quais beneficiários APS têm maior risco assistencial em
2024/2025? Quem está com preventivos atrasados? Quem mais internou?"

---

## 2. Fluxo geral (CTEs)

```
geap_pr491 (Sírio DF/SP) ──► APS_SIRIO
iron_enquadramento × iron_resumo_saude (competência = MAX) ──► APS_IRON
faturamento_consolidado ──► INTERNACAO_MAP (autorização → Domiciliar/Hospitalar)
faturamento_consolidado × geap_vw_beneficiario + APS_SIRIO + APS_IRON
        ▼
BASE (1 linha por evento de faturamento + flags preventivas/cardio/consultas)
        ▼
AGG (1 linha por idcliente + autorização + mês; cnt_* das flags)
        ▼
YEARLY (1 linha por idcliente + ano; somas anuais; autorizações de internação)
        ▼
SELECT final (scores preventivos/cardiovascular/risco; consultas; internações)
        ORDER BY Idcliente, Ano
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_pr491_atencao_primaria_saude` | bronze | Cadastrados na APS Sírio (CPF, contratado, data de inscrição) | — |
| `iron_enquadramento` | bronze | Enquadramento IRON da competência mais recente (A–E) | — |
| `iron_resumo_saude` | bronze | `usuario_dt_captacao_aps` (data de captação na APS Iron) | — |
| `faturamento_consolidado` | prata | Eventos de saúde desde 2024 (base do score) | ~226M |
| `geap_vw_beneficiario` | bronze | Demografia (idade, sexo, UF, faixa etária) e CPF p/ cruzar APS | — |

> `geap_pr491_*` e `iron_*` sem documentação própria em `bronze\`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Beneficiário × APS Sírio | `VW.NroCpfCliente = APS.usercpf` |
| Beneficiário × APS Iron | `CAST(VW.NroCpfCliente AS VARCHAR) = IRON.cpf_aps` |
| Enquadramento × resumo saúde | `IE.usuario_cod = IRS2.usuario_cod` |
| Faturamento × beneficiário | `F.NroInscricao = VW.NroInscricao` e `F.SeqCliente = VW.SeqCliente` (INNER) |
| Evento × internação | `b.autorizacao = im.autorizacao` |

---

## 5. Detalhamento (CTE a CTE)

### `APS_SIRIO`
- `geap_pr491` com `NroContratado IN (23029196, 21007853)` (**hardcoded** — Sírio
  DF e SP); 1 linha por CPF/contratado/inscrição.

### `APS_IRON`
- `iron_enquadramento` × `iron_resumo_saude` por `usuario_cod`, na competência mais
  recente (`MAX(competencia)` — dinâmico) e enquadramento A–E.

### `INTERNACAO_MAP`
- Faturamento com serviços de internação/domiciliar (lista grande de códigos
  6xxxxxxx/9598xxxx/98xxxxxx/9898xxxx + 50000543/50000551) **ou** `NroTpoGsp = 11`,
  excluindo `NroServico 97950017` (atenção à precedência: `(lista AND not 97950017)
  OR (NroTpoGsp=11 AND not 97950017)`).
- `'Domiciliar'` se **qualquer** item da autorização é domiciliar; senão `'Hospitalar'`.
- 1 linha por `(autorizacao, Idcliente)`.

### `BASE`
- Faturamento (desde `2024-01-01`, **hardcoded**) × `geap_vw_beneficiario` (INNER) +
  LEFT JOIN APS_SIRIO/APS_IRON.
- Gera: demografia, `AnoMes` (formato `yyyy-MM`), `TpoEvento_Base` (CASE de
  prioridade: Urgência → Eletiva → TEA → Oncologia → Terapias → PGC → APS →
  Mamografia → Papanicolau → PSA → Colonoscopia → Hipertensão → Exames → Odonto →
  MAT/MED → OPME → Outros) e flags 0/1:
  - `fl_mammo_12m`/`fl_mammo_24m` (F, 50–69, serviços 32080050.../97850306)
  - `fl_papa_12m`/`fl_papa_24m` (F, 25–64, 83310231/97850314)
  - `fl_psa_12m`/`fl_psa_24m` (M, ≥50, 28061624.../40712150)
  - `fl_cid_cardio` (regex `^(I10|I11|I12|I13|E10..E14|E78|E66|J44|J45|I50|M80|M82)` no `CodCid1`)
  - `fl_eletiva`, `fl_urgencia` (listas de serviços)

### `AGG`
- 1 linha por `(idcliente, autorizacao, AnoMes)`; soma `Qtdpaga` (INT) e
  `VlrCalculado` (**CAST para INTEGER — truncamento monetário**); soma as flags;
  `TpoEvento = COALESCE(arbitrary(im.TpoInt), MAX(TpoEvento_Base))` (internação
  prevalece); `arbitrary(im.TpoInt) AS TpoInt`.

### `YEARLY`
- 1 linha por `(idcliente, ano)` (`substr(AnoMes,1,4)`); re-soma os totais e as
  contagens; conta autorizações de internação distintas por ano:
  `AutInt_QtdAutorizacoes` (Hospitalar **ou** Domiciliar), `AutInt_Hospitalar`,
  `AutInt_Domiciliar`.

### `SELECT` final
- Recalcula os scores com as somas anuais (§7) e ordena por `Idcliente, Ano`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroContratado IN (23029196, 21007853)` | `APS_SIRIO` | **hardcoded** — Sírio DF e SP |
| `IE.competencia = (SELECT MAX(competencia) ...)` | `APS_IRON` | dinâmico (competência mais recente) |
| `IE.enquadramento IN ('A','B','C','D','E')` | `APS_IRON` | hardcoded |
| `F.DtaAtendimento >= DATE '2024-01-01'` | `BASE` | **hardcoded** — corte temporal da análise |
| Flags 12m/24m | `BASE` | janelas fixas: `>= date_add('month', -12/-24, current_date)` |

---

## 7. Regras de negócio (scores)

- **Score_Preventivos** (0 = em dia, 1 = atrasado 24m, 2 = sem exame):
  - F 50–69: `cnt_mammo_12m > 0 → 0`; senão `cnt_mammo_24m > 0 → 1`; senão `2`.
  - F 25–64: idem com papanicolau.
  - M ≥ 50: idem com PSA.
  - Demais faixas: `NULL`.
- **Score_Cardiovascular**: `cnt_cid_cardio` 0 → 0; 1 → 1; 2 → 2; > 2 → 3.
- **Score_Risco** = soma de 4 componentes (cada um com `COALESCE(..., 0)`):
  1. Score preventivo (mesma lógica acima);
  2. Score cardiovascular;
  3. Consultas eletivas: ≤ 3 → 0; 4–5 → 1; > 5 → 2;
  4. Consultas urgência: 0 → 0; 2 → 1; > 2 → 2 (1 → `NULL` → 0).
- **APS**: `'Sírio DF'` (23029196), `'Sírio SP'` (21007853), senão `'Iron'`, senão
  `'Não'`; **APS_Conflito** `'Conflito'` quando o CPF está nas duas fontes.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Idcliente`, `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | Identificação e demografia |
| `Ano` | Ano de referência (2024+) |
| `APS`, `APS_Conflito` | Fonte de APS e flag de conflito Sírio × Iron |
| `Score_Preventivos` | 0–2 (rastreios mamografia/papanicolau/PSA) |
| `Score_Cardiovascular` | 0–3 (quantidade de CIDs cardiovasculares) |
| `Consultas_Eletivas`, `Consultas_Urgencia` | Total de eventos de consulta no ano |
| `AutInt_QtdAutorizacoes`, `AutInt_Hospitalar`, `AutInt_Domiciliar` | Autorizações de internação distintas no ano |
| `Score_Risco` | Soma dos 4 componentes (0–9+2...) — escala 0–9+ |
| `QtdTotal`, `ValorTotal` | Quantidade paga e valor calculado anuais (INT) |

---

## 9. Cuidados e limitações

1. **`ValorTotal` = `CAST(SUM(VlrCalculado) AS INTEGER)`** — valor monetário
   truncado; usar com ressalva para análises financeiras.
2. **Flags 24m incluem os eventos dos últimos 24 meses** (não são "exclusivas" de
   24m); o score testa 12m primeiro, então a precedência está correta, mas as
   contagens não são mutuamente exclusivas.
3. **Score de urgência**: `cnt_urgencia = 1` cai no `ELSE → NULL → 0` (sem ponto);
   não há pontuação intermediária entre 0 e 2 eventos.
4. **`INTERNACAO_MAP` junta por `autorizacao` apenas** (sem `IdCliente`) no `AGG` —
   se a mesma autorização existir para dois clientes, há risco de fan-out;
   `arbitrary()` mascara a duplicidade.
5. **Filtro fixo `>= 2024-01-01`** (não é janela móvel) — anos anteriores ficam fora.
6. **`IdadeAtual` é a idade na execução**, não na data do atendimento; as regras de
   faixa (ex.: 50–69 anos) podem classificar eventos com idade diferente da regra.
7. **Custo**: `BASE` varre `faturamento_consolidado` desde 2024 sem filtro de
   contratado/prestador (~226M linhas) — janela longa e sem partição por cliente.
8. Tabelas `geap_pr491_*`, `iron_*` e `geap_vw_beneficiario` sem documentação em
   `bronze\` — colunas descritas são as usadas pelo SQL.

---

## 10. Como usar numa demanda

1. Ajuste o corte de data em `BASE` (`F.DtaAtendimento >= DATE '2024-01-01'`) para o
   período da análise.
2. (Opcional) filtre por contratado/prestador para reduzir custo e escopo.
3. Use `APS`/`APS_Conflito` para segmentar Sírio DF, Sírio SP, Iron ou não-APS.
4. Leia o resultado: `Score_Risco` ordena a população por risco; `Score_Preventivos`
   identifica atraso de rastreio; `AutInt_*` indica uso hospitalar.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — tabela central de eventos de saúde
- `relações\integracao_iron.md` — integração IRON (enquadramento e resumo de saúde)
- `prata\beneficiario.md` — cadastro de beneficiários (contexto `geap_vw_beneficiario`)
