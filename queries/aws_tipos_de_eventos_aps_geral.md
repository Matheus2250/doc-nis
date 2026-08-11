# Query: Tipos de Eventos APS Geral (com Scores de Risco)

> Arquivo: `queries\Query's\AWS - Tipos de Eventos APS Geral.txt`
> Uso: classificar cada autorização (evento) de beneficiários APS — Sírio
> (DF/SP) e IRON — por tipo de evento (consulta, internação, oncologia, exames...)
> e calcular **scores de risco** individuais (preventivos, cardiovascular,
> fragmentação, pronto-atendimento), a partir de 2024-01-01.

---

## 1. Objetivo

A query mais completa do conjunto "Tipos de Evento": une `faturamento_consolidado`
(despesa) com a carteira e as bases de APS (Sírio via `geap_pr491`, IRON via
`iron_enquadramento`/`iron_resumo_saude`) e produz, **por autorização e mês**:

- classificação do evento (`TpoEvento_Base` + sobrescrita de internação `TpoInt`);
- flags de prevenção (mamografia, papanicolau, PSA em janelas de 12/24 meses);
- CID cardiovascular (`fl_cid_cardio`);
- scores: `Score_Preventivos`, `Score_Cardiovascular`, `Score_Fragmentado`,
  `Score_PA` e `Score_Total`;
- volumes: `QtdTotal` (quantidade paga) e `ValorTotal` (valor calculado).

O resultado permite responder:
- "Quais tipos de evento consomem mais (quantidade/valor) na população APS?"
- "Qual o perfil de risco da população captada (scores)?"
- "Quanto internação domiciliar vs hospitalar pesa no total?"

---

## 2. Fluxo geral (CTEs)

```
geap_pr491_atencao_primaria_saude           iron_enquadramento + iron_resumo_saude
   (Sírio: NroContratado 23029196/21007853)   (última competência, enquad A–E)
        └─► APS_SIRIO                          └─► APS_IRON
                                                      │
   faturamento_consolidado (F)                        │
   JOIN geap_vw_beneficiario (VW)                     │
   │  LEFT JOIN APS_SIRIO / APS_IRON (CPF)            │
   ▼                                                 ▼
   INTERNACAO_MAP (por autorização: Domiciliar/Hospitalar; scan de F inteiro)
   BASE (por linha: flags 0/1, TpoEvento_Base, DtaAtend, AnoMes)
        │ LEFT JOIN INTERNACAO_MAP ON autorizacao
        ▼
   AGG (por Idcliente + autorizacao + AnoMes: somas das flags)
        │
        ▼
   SELECT final: scores + TpoEvento (COALESCE(internação, base)) + Ano/Mes
   ORDER BY Idcliente, AnoMes, TpoEvento  LIMIT 100
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Despesas/eventos (origem); `NroServico`, `NroGrpSIP`, `NroSubGrpSip`, `VlrCalculado`, `Qtdpaga`, `CodCid1`, `NroTpoGsp`, `tpointernacao_fat` | ~226M |
| `geap_vw_beneficiario` | bronze | Dimensão beneficiário (idade, sexo, UF, faixa) | — |
| `geap_pr491_atencao_primaria_saude` | bronze | Captação Sírio (CPF, contratado, `DtaInscricao`) | — |
| `iron_enquadramento` | bronze | Enquadramento IRON (última competência, A–E) | — |
| `iron_resumo_saude` | bronze | CPF/captação IRON (`usuario_dt_captacao_aps`) | — |

> `faturamento_consolidado`: `prata\faturamento_consolidado.md`. Tabelas bronze
> de APS/Iron sem doc própria (contexto em `relações\integracao_iron.md`).

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| F × VW | `F.NroInscricao` = `VW.NroInscricao` **e** `F.SeqCliente` = `VW.SeqCliente` (INNER JOIN) |
| VW × APS_SIRIO | `VW.NroCpfCliente` = `APS.usercpf` (VARCHAR) |
| VW × APS_IRON | `CAST(VW.NroCpfCliente AS VARCHAR)` = `IRON.cpf_aps` (sem LPAD) |
| BASE × INTERNACAO_MAP | `b.autorizacao` = `im.autorizacao` |
| IE × IRS | `IE.usuario_cod` = `IRS2.usuario_cod` |

---

## 5. Detalhamento (CTE a CTE)

### `APS_SIRIO`
- CPF + `NroContratado` + `DtaInscricao` da `geap_pr491` onde
  `NroContratado IN (23029196, 21007853)` (DF e SP).

### `APS_IRON`
- `iron_enquadramento` (última competência via `MAX`, enquadramento A–E) joined
  com `iron_resumo_saude` por `usuario_cod`; traz CPF, `DtaInscricaoIron` e
  enquadramento.

### `INTERNACAO_MAP`
- **Varre `faturamento_consolidado` inteiro** (sem filtro de data) e marca, por
  autorização: `Domiciliar` se houver qualquer `NroServico` domiciliar
  (`98012053`...`50000551`), senão `Hospitalar`.
- Incluída quando `NroServico IN (lista ~300 códigos de internação)` (com
  exclusão de `97950017`) **ou** `NroTpoGsp = 11` (ambos os ramos excluem
  `97950017`).
- Agrupada por `autorizacao`, `Idcliente` (1 linha por autorização).

### `BASE`
- `F JOIN VW` (só beneficiários presentes na view) + LEFT JOINs de APS.
- Filtro: `F.DtaAtendimento >= DATE '2024-01-01'`.
- Por linha: `DtAtend` (date), `AnoMes` (`yyyy-MM`), flags 0/1
  (`fl_mammo_12m/24m`, `fl_papa_12m/24m`, `fl_psa_12m/24m`, `fl_cid_cardio`,
  `fl_eletiva`, `fl_urgencia`) e `TpoEvento_Base` (CASE — ver §7).
- `F.tpointernacao_fat AS TpoInt` é selecionada mas **não é usada** adiante
  (código morto; o `TpoInt` final vem do `INTERNACAO_MAP`).

### `AGG`
- Agrupa por `Idcliente` + `Autorizacao` + `AnoMes`; soma as flags; aplica
  `MAX` nas dimensões; `TpoEvento = COALESCE(arbitrary(im.TpoInt), MAX(b.TpoEvento_Base))`
  — internação detectada **sobrescreve** a classificação da linha.

### `SELECT` final
- Deriva `Ano`/`Mes` de `AnoMes`; aplica os 4 scores + `Score_Total` (soma com
  NULL→0) e traz `QtdTotal`/`ValorTotal` (cast INTEGER).
- `ORDER BY Idcliente, AnoMes, TpoEvento` com **`LIMIT 100`**.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroContratado IN (23029196, 21007853)` | CTE `APS_SIRIO` | **hardcoded** — Sírio DF e SP |
| `IE.competencia = (SELECT MAX(competencia) ...)` | CTE `APS_IRON` | dinâmico (última) |
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `APS_IRON` | **hardcoded** |
| `F.DtaAtendimento >= DATE '2024-01-01'` | CTE `BASE` | **hardcoded** — janela dos eventos |
| `NroServico NOT IN (97950017)` | CTE `INTERNACAO_MAP` | **hardcoded** — exclusão de código |
| `LIMIT 100` | SELECT final | **hardcoded** — amostra |

---

## 7. Regras de negócio

### Classificação `TpoEvento_Base` (por prioridade)
`Consulta de Urgencia` → `Consulta Eletiva` → `TEA` → `Oncologia` (`NroSubGrpSip`
3030/3035/8102/8103/8104) → `Terapias Exceto TEA` (`NroGrpSIP = 30`) → `PGC` →
`APS` → `Mamografia` → `Papanicolau` → `PSA` → `Colonoscopia` → `Hipertensao` →
`Exames` (`NroGrpSIP = 20`) → `Odontologia` (`85`) → `MAT/MED` (`81/80/82` ou
NULL) → `OPME` (`96`) → `Outros`.

### Rastreamento por idade/sexo
- Mamografia: `F` entre 50–69 anos (códigos fixos ou faixa etária).
- Papanicolau: `F` entre 25–64.
- PSA: `M` ≥ 50.
- Colonoscopia: códigos fixos ou `IdadeAtual >= 40`.

### Flags e scores
- Flags olham janelas de 12/24 meses atrás de `current_date` (`date_add('month',
  -12/-24, current_date)`), não do evento.
- `fl_cid_cardio` usa regex no `CodCid1` (`I10..I13|E10..|E78|E66|J44|J45|I50|M80|M82`).
- `Score_Preventivos`: 0 = exame em 12m; 1 = em 24m; 2 = nenhum; NULL fora das faixas.
- `Score_Cardiovascular`: 0/1/2/3 conforme nº de linhas com CID cardíaco.
- `Score_Fragmentado`: 0 (≤3 eletivas), 1 (4–5), 2 (>5).
- `Score_PA`: 0 (nenhuma urgência), 1 (exatamente 2), 2 (>2) — **1 ocorrência cai
  em NULL** (ver cuidados).
- `Score_Total` = soma dos 4 scores com `COALESCE(...,0)`.
- `APS`: `Sírio DF` / `Sírio SP` / `Iron` / `Não`; `APS_Conflito`: `Conflito`
  quando Sírio ∩ IRON.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Idcliente`, `Autorizacao`, `AnoMes`, `Ano`, `Mes` | Identificação e período |
| `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | Perfil do beneficiário |
| `CodCid1` | CID principal do evento |
| `TpoInt` | `Domiciliar`/`Hospitalar` (via INTERNACAO_MAP) |
| `TpoEvento` | Classificação final (internação sobrescreve a base) |
| `APS`, `APS_Conflito` | Operadora de APS e conflito |
| `Score_Preventivos`, `Score_Cardiovascular`, `Score_Fragmentado`, `Score_PA`, `Score_Total` | Scores de risco (0–3 por dimensão) |
| `QtdTotal`, `ValorTotal` | Quantidade paga e valor calculado (inteiro) |

---

## 9. Cuidados e limitações

1. **`INTERNACAO_MAP` sem filtro de data**: agrega **todo** o
   `faturamento_consolidado` (~226M linhas) por autorização — etapa de alto
   custo; é o maior gargalo da query.
2. **`LIMIT 100`**: a saída é truncada; para o universo completo remover o `LIMIT`
   (e exportar).
3. **CPF sem LPAD**: joins de APS com `CAST(NroCpfCliente AS VARCHAR)` sem
   normalização de zeros — mesmo risco das demais queries de APS.
4. **`Score_PA` com 1 urgência → NULL**: o CASE não cobre `cnt_urgencia = 1`
   (vira `ELSE NULL`), mas o `Score_Total` trata NULL como 0 — possível
   inconsistência.
5. **Flags por `current_date`**: janelas de 12/24 meses são relativas à data de
   execução, não à do evento — resultados mudam ao longo do tempo.
6. **Código morto**: `F.tpointernacao_fat AS TpoInt` em `BASE` (não usado no
   `AGG`); o join de `INTERNACAO_MAP` em `AGG` usa só `autorizacao` (o
   `Idcliente` do mapa não participa do join).
7. **Inner join com a view**: beneficiários ausentes de `geap_vw_beneficiario`
   ficam de fora, mesmo que estejam nas bases de APS.
8. **Duplicação potencial**: se `VW` tiver mais de uma linha por
   inscrição/seqcliente, o INNER JOIN multiplica linhas de faturamento.

---

## 10. Como usar numa demanda

1. Rode com o `LIMIT 100` para validar a classificação; remova para o total.
2. Para um recorte de evento: filtre externamente `TpoEvento IN (...)`
   (ou no `WHERE` do `BASE`).
3. Para perfil de risco da população APS: agregue `Score_*` por `APS`/UF/faixa.
4. Para internações: use `TpoInt`/`TpoEvento` = `Hospitalar`/`Domiciliar`.
5. Para reduzir custo, restrinja o `INTERNACAO_MAP` com
   `DtaAtendimento >= DATE 'AAAA-MM-DD'` ou troque o `JOIN` por um `LEFT JOIN`
   sobre as autorizações do próprio `BASE`.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — tabela central de despesa (NroServico, NroGrpSIP, NroTpoGsp)
- `queries\aws_tipos_de_evento_sirio.md` — versão somente Sírio (com métricas antes/pós inscrição)
- `queries\aws_tipos_de_evento_iron.md` — versão somente IRON (com agendamentos)
- `queries\aws_total_beneficiarios_aps.md` — população APS (Sírio/IRON/Amparo)
- `relações\integracao_iron.md`, `relações\despesa.md`
