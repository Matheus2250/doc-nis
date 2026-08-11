# Query: Tipos de Evento IRON (métricas antes/pós captação)

> Arquivo: `queries\Query's\AWS - Tipos de Evento IRON.txt`
> Uso: classificar os eventos de beneficiários captados pela **IRON** (competência
> de enquadramento `202602`, enquadramento A–E) e comparar quantidade e
> internações **antes vs depois** da captação na APS, com status do vínculo
> (Ativo/Cancelado) e contagem de agendamentos concluídos na plataforma.

---

## 1. Objetivo

Para o **beneficiário específico** `1109437-0` (filtro hardcoded) — ou qualquer
outro, ajustando o filtro — a query produz, por mês e tipo de evento:

- `QtdAntesInscricao_Iron` / `QtdPosInscricao_Iron` (quantidade antes/depois da
  `usuario_dt_captacao_aps`);
- `QtdInternacoesAntesInscricao_Iron` / `QtdInternacoesPosInscricao_Iron`
  (internações distintas);
- `status` do vínculo (`Ativo`/`Cancelado`), pela diferença entre
  `dtacancelamento` e a competência `202602`;
- `Iron_Consulta` (total de agendamentos concluídos na plataforma IRON);
- `usuario_estratificacao_atual`, `TmpVinculacao` (dias de vínculo).

O resultado permite responder:
- "O consumo do beneficiário mudou após a captação pela IRON?"
- "Ele está com vínculo ativo ou cancelado? Desde quando?"
- "Qual o mix de eventos e o engajamento (agendamentos) na plataforma?"

---

## 2. Fluxo geral (CTEs)

```
iron_resumo_saude ──► IRS_DEDUP (1 linha por usuario_cpf, MAX_BY na captação)
iron_enquadramento ──► ENQUADRAMENTO_COMP (comp 202602, enquad A–E)
iron_enquadramento ──► APS_FLAG (CPFs distintos, comp 202602, enquad A–E)
iron_agendamento   ──► IRON_AGENDA (agendamentos concluídos por usuario_cod)

faturamento_consolidado (F)                   INTERNACAO_MAP (F inteiro, por autorização)
JOIN geap_vw_beneficiario (VW)                NroTpoGsp=11 OR NroServico IN (10 códigos)
LEFT JOIN IRS_DEDUP (LPAD CPF 11)
LEFT JOIN IRON_AGENDA (usuario_cod)
LEFT JOIN APS_FLAG (LPAD CPF 11)
   │
   ▼
subquery b — filtros: DtaAtendimento 2025-06-01..current_date
              e Matricula = '1109437-0'
   │
   ▼
LEFT JOIN INTERNACAO_MAP (autorizacao + idcliente)
LEFT JOIN ENQUADRAMENTO_COMP (LPAD idcliente 11)
   │
   ▼
WHERE b.APS_IRON = 'SIM'
GROUP BY Idcliente, AnoMes, status, TpoEvento
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Eventos/despesa (origem) | ~226M |
| `geap_vw_beneficiario` | bronze | Perfil do beneficiário (idade, sexo, UF, datas de inscrição/cancelamento) | — |
| `iron_resumo_saude` | bronze | CPF/cod/captação/estratificação do usuário IRON | — |
| `iron_enquadramento` | bronze | Enquadramento por competência (filtro `202602`, A–E) | — |
| `iron_agendamento` | bronze | Agendamentos na plataforma (status `Completed`) | — |

> `faturamento_consolidado`: `prata\faturamento_consolidado.md`. Tabelas
> `iron_*` bronze sem doc própria (contexto em `relações\integracao_iron.md`).

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| F × VW | `F.nroinscricao` = `VW.nroinscricao` **e** `F.seqcliente` = `VW.seqcliente` |
| VW × IRS_DEDUP | `LPAD(CAST(VW.NroCpfCliente AS VARCHAR),11,'0')` = `IRS.usuario_cpf` |
| IRS × IRON_AGENDA | `IRS.usuario_cod` = `IA.usuario_cod` |
| VW × APS_FLAG | `LPAD(CAST(VW.NroCpfCliente AS VARCHAR),11,'0')` = `AF.cpf_aps` |
| b × INTERNACAO_MAP | `b.Autorizacao` = `IM.Autorizacao` **e** `b.idcliente` = `IM.idcliente` |
| b × ENQUADRAMENTO_COMP | `LPAD(CAST(b.idcliente AS VARCHAR),11,'0')` = `EC.usuario_cpf` |

> CPF sempre normalizado com `LPAD(...,11,'0')` no lado IRON — diferente das
> queries de APS/Sírio.

---

## 5. Detalhamento (CTE a CTE)

### `IRS_DEDUP`
- 1 linha por `usuario_cpf` de `iron_resumo_saude`: `MAX_BY(usuario_cod,
  usuario_dt_captacao_aps)` (código da captação mais recente), `MAX(dt_captacao)`
  e `MAX_BY(estratificação, dt_captacao)`.

### `ENQUADRAMENTO_COMP` / `APS_FLAG`
- Ambos sobre `iron_enquadramento` com `enquadramento IN ('A','B','C','D','E')`
  e **`competencia = '202602'`** (hardcoded).
- `ENQUADRAMENTO_COMP`: pares cpf+competência (para o cálculo de status);
  `APS_FLAG`: só os CPFs distintos (flag da população).

### `IRON_AGENDA`
- Soma de `agendamento_status = 'Completed'` por `usuario_cod` — **total
  histórico**, sem recorte de data.

### `INTERNACAO_MAP`
- Por autorização: `Domiciliar` se houver item domiciliar (`98012053`...
  `98980050`), senão `Hospitalar`.
- Filtro: `F.NroTpoGsp = 11 OR F.NroServico IN ('60000023',... 10 códigos)` —
  **lista bem menor** que as versões Sírio/geral (ver cuidados: os códigos
  domiciliares não estão no filtro do WHERE).
- **Sem filtro de data** — varre o `faturamento_consolidado` inteiro.

### subquery `b`
- F JOIN VW + LEFT JOINs (IRS_DEDUP, IRON_AGENDA, APS_FLAG).
- Filtros: `F.DtaAtendimento BETWEEN DATE '2025-06-01' AND current_date` e
  `CONCAT(NroInscricao,'-',SeqCliente) = '1109437-0'` (**beneficiário fixo**).
- `APS_IRON = 'SIM'` se o CPF está em `APS_FLAG`.
- `TpoEvento_Base` pelo CASE (versão com TEA reduzido e sem APS/rastreios).

### `SELECT` final
- `status`: `Cancelado` se `date_diff('month', dtacancelamento, competência) >= 3`,
  senão `Ativo` (compara com `202602`).
- Agrupa por `Idcliente` + `AnoMes` + `status` + `TpoEvento`
  (`COALESCE(IM.TpoInt, b.TpoEvento_Base)`).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `competencia = '202602'` | `ENQUADRAMENTO_COMP` e `APS_FLAG` | **hardcoded** — competência fixa; atualizar a cada ciclo |
| `IE.enquadramento IN ('A','B','C','D','E')` | idem | **hardcoded** |
| `F.DtaAtendimento BETWEEN DATE '2025-06-01' AND current_date` | subquery `b` | **hardcoded** (início) + dinâmico (fim) |
| `CONCAT(NroInscricao,'-',SeqCliente) = '1109437-0'` | subquery `b` | **hardcoded** — beneficiário da análise; trocar por demanda |
| `b.APS_IRON = 'SIM'` | SELECT final | **hardcoded** — recorte da população IRON |

---

## 7. Regras de negócio

- **Status do vínculo**: `Cancelado` quando a diferença em meses entre
  `dtacancelamento` e a competência `202602` é ≥ 3; senão `Ativo`. (Beneficiário
  sem `dtacancelamento` → diferença NULL → `Ativo`.)
- **Janela "antes" espelhada** (internações): `DtAtend < dt_captacao` e
  `DtAtend >= dt_captacao − (current_date − dt_captacao)` — janela de duração
  igual ao vínculo. Para quantidade geral, o "antes" é simplesmente
  `DtAtend < dt_captacao` (sem janela mínima).
- **Internações**: autorizações distintas com `TpoInt IN ('Hospitalar','Domiciliar')`
  — nota: aqui usa **só** o `IM.TpoInt` (não o `COALESCE` do evento).
- `Iron_Consulta` = agendamentos `Completed` **de todo o histórico** (não da
  janela de eventos).
- `TmpVinculacao` = dias desde `usuario_dt_captacao_aps` até `current_date`.
- `TpoEvento_Base` (versão IRON): urgência/eletiva/TEA (lista reduzida)/Oncologia/
  Terapias/PGC/APS (`98303503`...`97930378`)/Exames/Odontologia/MAT-MED/OPME/Outros —
  não tem Hipertensao/Mamografia/Papanicolau/PSA/Colonoscopia.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `idcliente` | Matrícula do beneficiário |
| `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | Perfil (MAX) |
| `AnoMes` | Competência do evento (`yyyy-MM`) |
| `status` | `Ativo` / `Cancelado` (regra dos 3 meses) |
| `TpoEvento_Base` | Classificação final (internação sobrescreve) |
| `CodCid`, `TpoInternacao` | CID e tipo de internação (`tpointernacao_fat`) |
| `QtdTotal`, `ValorTotal` | Quantidade e valor do grupo |
| `QtdAntesInscricao_Iron`, `QtdPosInscricao_Iron` | Quantidade antes/depois da captação |
| `QtdInternacoesAntesInscricao_Iron`, `QtdInternacoesPosInscricao_Iron` | Internações distintas antes/depois |
| `usuario_estratificacao_atual` | Estratificação atual na IRON |
| `Iron_Consulta` | Agendamentos concluídos (histórico) |
| `TmpVinculacao` | Dias de vínculo |
| `APS_IRON` | `SIM`/`NÃO` (flag da população) |

---

## 9. Cuidados e limitações

1. **Beneficiário fixo hardcoded** (`'1109437-0'`): a query retorna um único
   beneficiário; para a população inteira, remover esse filtro (custo aumenta).
2. **Competência hardcoded `202602`**: `ENQUADRAMENTO_COMP`/`APS_FLAG` precisam
   ser atualizados a cada competência (diferente da query geral, que usa
   `MAX(competencia)`).
3. **`INTERNACAO_MAP` com lista curta**: só 10 códigos de internação no WHERE
   (vs ~260 na versão Sírio) e os códigos domiciliares **não** estão no filtro —
   autorizações que tenham só itens domiciliares (sem `NroTpoGsp = 11` e sem os
   10 códigos) são **perdidas** da classificação de internação.
4. **`INTERNACAO_MAP` sem filtro de data**: varre todo o `faturamento_consolidado`
   (~226M) — etapa cara.
5. **`Iron_Consulta` é histórico total**: não é limitado à janela de eventos —
   não comparar diretamente com `QtdTotal` sem ressalva.
6. **`MAX(b.tpointernacao_fat)`** vem da tabela de faturamento; pode divergir do
   `IM.TpoInt` (derivado na query) — usar `TpoEvento_Base`/`TpoInt` para
   consistência.
7. **Sem volume real** das tabelas `iron_*` bronze.

---

## 10. Como usar numa demanda

1. Troque `'1109437-0'` pela matrícula do beneficiário da demanda (ou remova o
   filtro para a população IRON toda).
2. Atualize `competencia = '202602'` para a competência vigente.
3. Rode e leia: `status` (vínculo), `Iron_Consulta` (engajamento),
   `QtdAntes`/`QtdPos` e `QtdInternacoesAntes`/`Pos` (impacto da captação) por
   `AnoMes`/`TpoEvento_Base`.
4. Para scores de risco, use `aws_tipos_de_eventos_aps_geral.md` (mesma
   população, porém com janela de eventos a partir de 2024 e sem filtro de
   beneficiário).

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — tabela central de despesa
- `queries\aws_tipos_de_eventos_aps_geral.md` — versão geral (Sírio + IRON, com scores)
- `queries\aws_tipos_de_evento_sirio.md` — versão Sírio (métricas antes/pós)
- `queries\aws_total_beneficiarios_aps.md` — população APS por UF
- `relações\integracao_iron.md` — relações do domínio Iron
- `prata\beneficiarios_iron.md`, `prata\iron_pessoa.md` — visões Iron na prata
