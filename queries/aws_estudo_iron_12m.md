# Query: Estudo IRON 12M (Impacto da Captação APS)

> Arquivo: `queries\Query's\AWS - Estudo IRON 12M.txt`
> Uso: comparar a utilização de saúde dos inscritos na APS IRON **antes e depois da
> captação** — valores, quantidades e internações — numa janela simétrica de 720 dias,
> para avaliação de impacto do programa.

---

## 1. Objetivo

Para cada beneficiário inscrito na APS IRON (enquadramento A–E na competência `202602`),
constrói uma base de itens faturados (`faturamento_consolidado`) cruzada com a data de
captação (`usuario_dt_captacao_aps`) e classifica cada item como:

- `ANTES` — atendimento até 720 dias **antes** da captação;
- `POS` — até 720 dias **depois** da captação;
- `FORA_JANELA` / `SEM_CAPTACAO` — demais casos.

O resultado agrega por beneficiário + mês de atendimento + mês de captação e permite
responder: "o valor assistencial (e o nº de internações) caiu após a captação na APS?",
"quanto cada beneficiário consumiu antes × depois", "qual o perfil (idade, sexo, UF,
estratificação) e o uso de consultas IRON (`Iron_Consulta`)".
Critério de elegibilidade: o beneficiário tinha **≥ 365 dias de plano** na data da
captação (para garantir a janela ANTES completa).

---

## 2. Fluxo geral (CTEs)

```
iron_resumo_saude ── dedup por CPF (FIRST_VALUE por dt_captacao DESC, usuario_cod DESC)
      │                                                              → IRS_DEDUP
      │                                     (enquadramento A–E, competência '202602')
      ├── iron_enquadramento ──────────────┐                        → APS_FLAG (cpf_aps)
      │   JOIN iron_resumo_saude           │
      └── CAPTACAO_DIAS (DISTINCT cpf, dt_captacao, 730)            (redundante — ver §9)

iron_agendamento ── SUM(Completed) por usuario_cod                    → IRON_AGENDA

faturamento_consolidado ── (NroServico de diárias OU NroTpoGsp=11)    → INTERNACAO_MAP
      │      └─ CASE Domiciliar/Hospitalar por autorizacao+idcliente

BASE = faturamento_consolidado F
   JOIN geap_vw_beneficiario (nroinscricao+seqcliente)
   JOIN CAPTACAO_DIAS / IRS_DEDUP (CPF LPAD 11)
   JOIN APS_FLAG (CPF)                        ← INNER: só inscritos IRON
   LEFT JOIN IRON_AGENDA (usuario_cod)
   WHERE date_diff(plano, captação) >= 365
     AND DtaAtendimento BETWEEN 2022-01-01 AND current_date
   → F + periodo_janela (720d) + TpoEvento_Base

SELECT final: GROUP BY idcliente, matricula, AnoMes, DtaCaptacao, TpoEvento
   → agregados ANTES/POS (valor, qtd, internações), perfil, TmpVinculacao
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_resumo_saude` | bronze | Captação APS e estratificação (3 ocorrências) | — |
| `iron_enquadramento` | bronze | Enquadramento A–E por competência | — |
| `iron_agendamento` | bronze | Consultas concluídas por `usuario_cod` | — |
| `faturamento_consolidado` | prata | Itens faturados (BASE e INTERNACAO_MAP) | — |
| `geap_vw_beneficiario` | bronze | Perfil do beneficiário (inscrição, CPF, idade, UF) | — |

---

## 4. Chaves de junção

| Relação | Chave | Observação |
|---|---|---|
| F × beneficiário | `F.nroinscricao = vw.nroinscricao AND F.SeqCliente = vw.SeqCliente` | |
| IRS × IE | `IE.usuario_cod = IRS2.usuario_cod` | |
| BASE × IRON | `LPAD(CAST(vw.NroCpfCliente AS VARCHAR),11,'0') = usuario_cpf` | CPF 11 dígitos |
| BASE × agenda | `IRS.usuario_cod = IA.usuario_cod` | |
| BASE × internação | `b.Autorizacao = IM.Autorizacao` | |

---

## 5. Detalhamento (CTE a CTE)

- **`IRS_DEDUP`**: deduplica `iron_resumo_saude` por CPF com `FIRST_VALUE` ordenando por
  `usuario_dt_captacao_aps DESC, usuario_cod DESC` (um registro por CPF).
- **`APS_FLAG`**: CPFs com enquadramento A–E na competência **fixa `'202602'`**.
- **`IRON_AGENDA`**: total de agendamentos concluídos por `usuario_cod`.
- **`INTERNACAO_MAP`**: identifica autorizações de internação (serviços de diária listados
  **ou** `NroTpoGsp = 11`) e classifica `Domiciliar`/`Hospitalar` (se houver pelo menos um
  serviço domiciliar na autorização, é Domiciliar).
- **`CAPTACAO_DIAS`**: re-deriva de `IRS_DEDUP` com `730 AS dias_janela` — **join
  redundante** (ver §9).
- **`BASE`**: junta faturamento × cadastro × IRON (INNER `APS_FLAG` restringe aos
  inscritos), aplica elegibilidade (`≥ 365 dias de plano`) e janela de data; classifica
  `periodo_janela` (720 dias) e `TpoEvento_Base` (mesma taxonomia de `AWS - Faturamento`).
- **SELECT final**: agrega por beneficiário/mês/evento; soma condicional
  (`VlrAntesInscricao_Iron`, `VlrPosInscricao_Iron`, etc.); conta internações distintas
  por janela; `TmpVinculacao` = menor entre 720 e o tempo real desde a captação;
  `APS_IRON = 'SIM'` (constante — a base já é só de inscritos).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `IE.competencia = '202602'` | CTE `APS_FLAG` | **hardcoded** — atualizar por competência |
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `APS_FLAG` | hardcoded |
| `F.NroServico IN (lista de diárias) OR F.NroTpoGsp = 11` | CTE `INTERNACAO_MAP` | hardcoded — lista ~230 serviços |
| `date_diff('day', DtaInscricao, captacao) >= 365` | CTE `BASE` | hardcoded — elegibilidade (~12M de plano) |
| `F.DtaAtendimento BETWEEN DATE '2022-01-01' AND current_date` | CTE `BASE` | hardcoded |
| `dias_janela` | BASE | literal `720` no SELECT (comentário no SQL fala em "12 meses") |

---

## 7. Regras de negócio

- **`periodo_janela`**: `SEM_CAPTACAO` (sem data de captação) / `POS` (atendimento entre a
  captação e +720 dias) / `ANTES` (entre −720 dias e a captação) / `FORA_JANELA` (resto).
- **Janela de 720 dias**: o SQL usa `720` (≈ 24 meses) apesar do comentário "Janela fixa
  de 720 dias (12 meses)" — **discrepância entre comentário e código**.
- **`TpoEvento_Base`**: taxonomia idêntica à de `AWS - Faturamento` (consulta, TEA,
  oncologia, terapias, PGC, APS, exames, odonto, MAT/MED, OPME, outros), resolvida por
  `NroServico`/`NroGrpSIP`/`NroSubGrpSip` (agora direto do F).
- **`TmpVinculacao`**: `LEAST(720, dias entre captação e hoje)` — beneficia recentes.
- **Internações**: `COUNT(DISTINCT autorizacao)` com `IM.TpoInt IN ('Hospitalar','Domiciliar')`
  por janela.
- **Coalesce final**: `COALESCE(IM.TpoInt, b.TpoEvento_Base)` — autorizações de internação
  assumem o tipo de internação; o resto mantém o evento base.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `idcliente`, `Matricula` | Beneficiário (id composto e `NroInscricao-SeqCliente`) |
| `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | Perfil (MAX) |
| `AnoMes`, `DtaCaptacao` | Mês do atendimento e mês da captação (AAAA-MM) |
| `TpoEvento_Base` | Evento (coalescido com tipo de internação) |
| `CodCid`, `TpoInternacao` | Diagnóstico e tipo de internação |
| `PeriodoJanela` | ANTES / POS / FORA_JANELA / SEM_CAPTACAO |
| `QtdTotal`, `ValorTotal` | Quantidade e valor calculado totais |
| `VlrAntesInscricao_Iron`, `VlrPosInscricao_Iron` | Valor por janela (condicional) |
| `QtdAntesInscricao_Iron`, `QtdPosInscricao_Iron` | Quantidade por janela |
| `QtdInternacoesAntes/PosInscricao_Iron` | Internações distintas por janela |
| `usuario_estratificacao_atual` | Estratificação IRON |
| `Iron_Consulta` | Agendamentos concluídos no IRON |
| `TmpVinculacao` | Menor entre 720 e tempo real de vínculo (dias) |
| `APS_IRON` | Constante `'SIM'` |

---

## 9. Cuidados e limitações

1. **Competência hardcoded `'202602'`** no `APS_FLAG` — reexecutar para outra competência
   exige editar a query (diferente da técnica `MAX(competencia)` usada em outras queries
   IRON).
2. **Janela 720 dias ≠ "12 meses"** apesar do comentário no código; o título "12M" e o
   nome do arquivo sugerem 12 meses — confirmar a intenção do negócio antes de usar os
   números.
3. **`CAPTACAO_DIAS` (730 dias) é redundante**: deriva de `IRS_DEDUP` (mesmo conjunto) e
   sua coluna `dias_janela` nunca é usada — o INNER JOIN não adiciona restrição nem dados.
4. **`INTERNACAO_MAP`**: autorização com **qualquer** serviço domiciliar vira
   `Domiciliar`, mesmo que o grosso das diárias seja hospitalar; e autorizações sem
   serviço de diária nem GSP 11 ficam de fora.
5. **`date_diff >= 365`** usa `DtaInscricao` do `geap_vw_beneficiario` (data de inscrição
   no plano) — beneficiários sem a coluna preenchida saem da base.
6. **Custo**: BASE varre `faturamento_consolidado` completo (2022 → hoje) com joins por
   CPF (função em coluna — sem partição); usar recorte de data menor quando possível.
7. **CPF**: dependente do formato 11 dígitos sem máscara nos dois lados; CPF com
   zeros/preenchimento diferente não casa.
8. **Agregação por `AnoMes`+`DtaCaptacao`+`TpoEvento`**: a mesma autorização de internação
   pode aparecer em várias linhas (itens em meses distintos) — internações são contadas
   com `DISTINCT autorizacao`.

---

## 10. Como usar numa demanda

1. Atualize a competência em `APS_FLAG` (`IE.competencia = 'AAAAMM'`).
2. Confirme se a janela desejada é 720 dias (24M) ou 12M — se for 12M, ajustar o literal
   `720` (e `CAPTACAO_DIAS`) para 360.
3. Para comparar antes × depois: use `VlrPosInscricao_Iron − VlrAntesInscricao_Iron` e as
   colunas `Qtd*` por beneficiário; agregue por `DtaCaptacao` para ver a evolução por
   coorte de captação.
4. Filtre por `TpoEvento_Base` para analisar uma categoria (ex.: internações).
5. Leia `TmpVinculacao` com cautela: beneficiários captados há pouco têm janela POS
   incompleta.

---

## 11. Referências relacionadas

- `bronze\README.md` — domínio `iron_*` (10 tabelas, ainda não documentado)
- `relações\integracao_iron.md` — junções do ecossistema Iron
- `prata\faturamento_consolidado.md` — estrutura da tabela de faturamento
- `prata\beneficiario.md` — cadastro de beneficiários
- `queries\aws_faturamento.md` — taxonomia de `TpoEvento` compartilhada
