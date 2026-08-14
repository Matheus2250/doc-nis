# Query: SLA de Ordens de Serviço (casos/OS com cálculo de prazo em dias úteis)

> Arquivo: `sql\aws_sla_os.sql`
> Uso: monitorar o SLA das OS (casos/itens de análise) — calcula a data-limite em
> **dias úteis** (desconsiderando fins de semana e feriados) a partir da data-base do
> prazo, e compara com a data de fechamento para dizer se a OS está dentro/fora do
> prazo, com indicadores de atraso e parecer.
>
> **Atualizado em 2026-08-14**: o usuário forneceu a query real (o `.sql` anterior
> era uma reconstrução a partir desta própria documentação, sem acesso ao SQL
> original). Diferenças em relação à versão reconstruída: sem filtro hardcoded de
> `DtaCaso >= 2023-01-01`; adiciona `Ultima_Lotacao` (última lotação do histórico do
> caso, via `geap_ca11_caso_historico`); e as colunas derivadas finais
> (`StatusOSGeral`, `StatusOS2`, `Parecer`, `Procedimento`, `Matricula`) — antes
> marcadas como pendentes — estão confirmadas. Ver variante
> `aws_sla_os_prazos_por_motivo.md` para uma versão que também expõe os prazos
> brutos por `NmeTpoCaso`/`NmeMtvAtendimento`/`NmeMtvAtendimentoItem`.

---

## 1. Objetivo

Para cada caso (`NroCaso`) e item (`NroItem`) de OS (tabelas `geap_ca*`), a query:

- define a **data-base** do prazo (`DtaCaso` ou `DtaPrazoReanalise` quando tipo de caso 157);
- aplica o **prazo em dias úteis** (ou corridos, conforme o tipo de prazo do motivo de atendimento);
- calcula `DataLimite` (data limite formatada) e `DiasLimite`;
- mede `SlaOS` (dias corridos decorridos) e o `Atraso` (em dias úteis, com feriados compensados);
- classifica em `StatusOS2` (Fechado / Dentro do prazo / Vence hoje / Fora do prazo) e gera o texto `StatusOSGeral`.

Permite responder: "quais OS estão vencidas?", "quantas fecharam dentro do prazo?",
"qual o atraso em dias úteis?" e "qual o parecer (Procede/Não Procede) e tipo de
procedimento (OPME, PGC, HOME CARE, etc.) das OS vencidas?".

---

## 2. Fluxo geral (CTEs)

```
geap_ta16_dia_nao_util ─► FERIADOS (dias não úteis materializados)

geap_ca01_caso ──INNER── ca03_caso_item ──INNER── ca93_situacao_caso
   + LEFT d020/d030 (inscrição/cliente), d037 (vínculo), ss13 (UA),
     ca91 (tipo caso), ca97 (motivo), ca96 (motivo item), ss17 (lotação destino),
     gs11 (canal — join morto), nip007 (flag StaNIP),
     ca11 (histórico do caso, última linha por NroCaso) → ss17a (Ultima_Lotacao)
   └─ sem filtro de data nesta versão (aplicar WHERE externo)
        ▼
      QUERY ──► AJUSTE_BASE (IsBaseBusiness: data-base já é dia útil?)
        │                  │
        │                  ▼ NEXT_BUSINESS (próximo dia útil, janela de 14 dias)
        │                  │
        ▼                  ▼
   AJUSTE_INICIO (DataOcorrenciaUtil: base ajustada p/ dia útil, se prazo em dias úteis)
        ▼
      REGRAS (DiasUteisOffset: prazo − 1 quando a base é deslocada / tipos especiais)
        ▼
   CAL_UTIL_CAND (gera dias úteis, row_number por caso/item)
        ▼
   DATA_LIMITE_UTEIS (dia útil de ordem offset+1) ─┐
        ▼                                         │
      LIMITE (DataLimiteDate + EndDate = COALESCE(DtaFechamento, current_date))
        ▼
   FERIADOS_CONT (conta feriados entre limite e fim) ─► MEDIDAS (DiasLimite, SlaOS, AtrasoBase)
        ▼
      FINAL (Atraso ajustado por feriados, DataLimiteFmt)
        ▼
   SELECT final (StatusOSGeral, StatusOS2, Parecer, Procedimento, StaNIP)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_ca01_caso` | bronze | Casos de OS (cabeçalho): datas, UA, contratado, situação | — |
| `geap_ca03_caso_item` | bronze | Itens do caso: prazos de reanálise, motivo, parecer, tipo de procedimento | — |
| `geap_ca93_situacao_caso` | bronze | Situação do caso (`NmeSitCaso`) | — |
| `geap_ca91_tipo_caso` | bronze | Tipo de caso (`NmeTpoCaso`) | — |
| `geap_ca97_motivo_atendimento` | bronze | Motivo de atendimento e **prazos** (`NroPrazo`, `NroPrazoSecundario`) | — |
| `geap_ca96_motivo_atendimento_item` | bronze | Motivo de atendimento do item e prazos (prazo em horas, tipo de prazo) | — |
| `geap_d020_inscricao` | bronze | Inscrição: co-responsável (vínculo) | — |
| `geap_d030_cliente` | bronze | Cliente: `SeqCliente`, `NroVinculo` | — |
| `geap_d037_vinculo` | bronze | Vínculo (`DesVinculo`) | — |
| `geap_ss13_unidade_administrativa` | bronze | UA → `AbrUa` (UF) | — |
| `geap_ss17_lotacao` | bronze | Lotação destino → `AbrLotacao` (tramitação) | — |
| `geap_gs11_tabela_generica` | bronze | Canal de atendimento (**join morto** — nenhuma coluna usada) | — |
| `geap_nip007_ans_detalhamento_nip` | bronze | Subquery DISTINCT (inscrição+cliente) apenas p/ flag `StaNIP` | — |
| `geap_ca11_caso_historico` | bronze | Histórico do caso; última linha por `NroCaso` (`row_number` por `DtaAtualizacao DESC`) usada só para achar a última lotação (`Ultima_Lotacao`) | — |
| `geap_ta16_dia_nao_util` | bronze | Feriados/dias não úteis (fonte do calendário) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Caso × item | `ca01.NroCaso = ca03.NroCaso` |
| Situação | `ca01.NroSitCaso = ca93.NroSitCaso` |
| Tipo caso | `ca03.NroTpoCaso = ca91.NroTpoCaso` |
| Motivo (nível caso) | `ca91.NroTpoCaso + ca03.NroMtvAtendimento = ca97` |
| Motivo item | `ca97.NroMtvAtendimento + ca03.NroMtvAtendimentoItem = ca96` |
| Cliente | `ca01.NroInscricao + SeqCliente = d030` |
| Vínculo | `d037.NroVinculo = CASE WHEN d020.NroInsCoresponsavel IS NULL THEN d030.NroVinculo ELSE d020.NroVncCoresponsavel END` |
| Lotação | `ca01.NroLotacaoDestino = ss17.NroLotacao` |
| NIP | `nip007 (NroInscricao, SeqCliente) = d030` — apenas flag |

---

## 5. Detalhamento (CTE a CTE)

### `FERIADOS`
- `SELECT DISTINCT CAST(DtaNaoUtil AS date)` de `geap_ta16_dia_nao_util` — materializa os feriados uma única vez e reusa em todas as CTEs seguintes.

### `QUERY` — base com joins e parâmetros de prazo
- **Sem filtro de data nesta versão** — aplicar `WHERE` externo conforme a demanda (a versão anterior reconstruída tinha `DtaCaso >= 2023-01-01` hardcoded; não está mais aqui).
- Prazos resolvidos por prioridade: se `NroMtvAtendimentoItem = 0`, usa os prazos do motivo (`ca97`); senão, os do motivo-item (`ca96`).
- `DataBasePrazo`: `DtaPrazoReanalise` se `NroTpoCaso = 157`; senão `DtaCaso`.
- `StaNIP`: 1 se existe registro em `nip007` para o cliente (questionamento NIP em aberto).
- `Ultima_Lotacao`: lotação (`AbrLotacao`) da última linha de `geap_ca11_caso_historico` por `NroCaso` (a mais recente por `DtaAtualizacao`) — pode divergir de `Tramitacao` (lotação de destino do caso em `ca01`) quando o histórico já avançou.
- **Join morto**: `gs11` (canal de atendimento) — join presente, nenhuma coluna selecionada.

### `AJUSTE_BASE` — a data-base já é dia útil?
- `IsBaseBusiness = 1` quando não é sábado/domingo e não é feriado.

### `NEXT_BUSINESS` — próximo dia útil
- Só para bases **não úteis** e prazos em dias úteis (`NroTpoPrazo IS NULL OR NroTpoPrazo <> 1`).
- Gera dias entre base+1 e base+14 (`sequence` + `UNNEST`), filtra fim de semana e feriado, `MIN(d)` por caso/item.

### `AJUSTE_INICIO` — `DataOcorrenciaUtil`
- Prazo em dias corridos (`NroTpoPrazo = 1`) → data-base pura.
- Base já útil → data-base pura.
- Senão → `NextBusinessDate`.

### `REGRAS` — `DiasUteisOffset`
- Tipos de caso `148, 159, 20, 11, 155, 157, 10` → `NroPrazoSecundario − 1` (quando a data-base foi deslocada ou tipo 157).
- Tipos `16, 17, 27, 161` com prazo em dias (não em horas) → `NroPrazo − 1` (se > 0).
- Demais → `NroPrazo`.

### `CAL_UTIL_CAND` / `DATA_LIMITE_UTEIS`
- Gera a sequência de dias a partir de `DataOcorrenciaUtil` com janela `offset*2 + 30` dias, filtrando fins de semana e feriados; `row_number()` por caso/item.
- `DATA_LIMITE_UTEIS` pega a linha `rn = offset + 1` (o dia útil que cai exatamente no prazo).

### `LIMITE`
- `DataLimiteDate`: prazo corrido → `date_add('day', offset, DataOcorrenciaUtil)`; prazo em dias úteis → `DataLimiteUteis`.
- `EndDate = COALESCE(CAST(DtaFechamento AS date), current_date)`.

### `FERIADOS_CONT`
- Conta feriados entre `DataLimiteDate` e `EndDate` (separando feriados "positivos" e "negativos" conforme o limite veio antes/depois do fim).

### `MEDIDAS`
- `DiasLimite = date_diff('day', DtaCaso, DataLimiteDate)`.
- `SlaOS = date_diff('day', DtaCaso, EndDate)` — **dias corridos**.
- `AtrasoBase = 999` quando não há data-limite (prazo indefinido), senão dias entre limite e fim.

### `FINAL`
- `Atraso`: 999 se indefinido; senão `AtrasoBase ∓ feriados` (compensa feriados no intervalo, conforme o sentido).
- `DataLimiteFmt`: `'Análise pendente'` quando tipo 157 com `DtaPrazoReanalise NULL` e `StaItem = 0`; senão `date_format(..., '%d/%m/%Y')`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| — | CTE `QUERY` | **sem filtro de data** nesta versão — aplicar `WHERE` externo para restringir o recorte temporal |
| Tipos de caso `148,159,20,11,155,157,10` e `16,17,27,161` | CTE `REGRAS` | hardcoded — regras de prazo por tipo de caso |
| `NroTpoCaso = 157` (reanálise) | `QUERY`, `FINAL` | hardcoded — caso de reanálise usa `DtaPrazoReanalise` |
| `NroTpoPrazo = 1` (prazo em dias corridos) | várias CTEs | hardcoded — distingue prazo corrido × útil |
| `NroContratado`, `NroUA`/`UF` | saída | **sem filtro** — aplicar `WHERE` externo para restringir |

---

## 7. Regras de negócio

- **Prazo em dias úteis** é o padrão; prazo em dias corridos (`NroTpoPrazo = 1`) pula o ajuste de calendário.
- `StaPrazoEmHoras = 1` (prazo em horas, tipos 16/17/27/161) **não** entra no cálculo de dias úteis — cai no `ELSE` de `REGRAS`.
- **Atraso em dias úteis** com compensação de feriados; `SlaOS` (coluna de saída) é **dias corridos** desde o caso.
- `StatusOS2`: `0-Fechado` (StaFechado=1) → `1-Dentro do prazo` (SlaOS < DiasLimite) → `2-Vence hoje` (=) → `3-Fora do prazo` (>).
- `StatusOSGeral` é o texto legível (ex.: `"5  dia(s) em atraso"`, `"Fechado com 3 dia(s) em atraso."`, `"Vence hoje!"`).
- `Parecer`: `NroParecer` 0/1/2 → Procede / Procede Parcialmente / Não Procede.
- `Procedimento`: `NroTpoProcedimento` 0..7 → OPME, ODONTOLOGIA, PROCEDIMENTOS, PGC, HOME CARE, TRANSLADO/UTI VIDA, FISIOTERAPIA DOMICILIAR, LAUDO 34.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroCaso`, `NroItem` | Caso e item da OS |
| `DtaCaso`, `DtaPrazoReanalise`, `DtaAtualizacao`, `DtaFechamento` | Datas do caso |
| `StaFechado`, `Situacao` (`NmeSitCaso`), `Tramitacao` (lotação destino) | Estado da OS |
| `NmeTpoCaso`, `NmeMtvAtendimento`, `NmeMtvAtendimentoItem` | Tipo de caso, motivo de atendimento e motivo-item (nomes) |
| `Ultima_Lotacao` | Última lotação do histórico do caso (`ca11`), pode divergir de `Tramitacao` |
| `NroInscricao`, `SeqCliente`, `Matricula` (concat), `Vinculo` | Beneficiário |
| `DataLimite`, `DiasLimite` | Prazo limite (formato dd/mm/aaaa) e dias totais |
| `StatusOSGeral`, `StatusOS2`, `SlaOS` | Situação de SLA |
| `NroContratado`, `UF` | Unidade administrativa/contratado |
| `Parecer`, `Procedimento` | Resultado e tipo da OS |
| `StaNIP` | `Sim`/`Não` — há detalhamento NIP vinculado ao cliente |

> Esta versão **não expõe** os valores brutos de prazo (`NroPrazo`/`NroPrazoSecundario`
> por nível `ca97`/`ca96`, `StaPrazoEmHoras`, `NroTpoPrazo`) no `SELECT` final — eles
> só são usados internamente no cálculo de `Atraso`/`DataLimite`. Para vê-los abertos
> por `NmeTpoCaso`/`NmeMtvAtendimento`/`NmeMtvAtendimentoItem`, ver
> `aws_sla_os_prazos_por_motivo.md`.

---

## 9. Cuidados e limitações

1. **`SlaOS` é em dias corridos** e `Atraso` em dias úteis — não comparar diretamente; o `StatusOS2` usa `SlaOS × DiasLimite` (ambos corridos), enquanto o texto de `StatusOSGeral` usa o `Atraso` ajustado.
2. **Custo**: **sem filtro de data nesta versão** — os `UNNEST` geram N linhas por caso/item (janela `offset*2+30` dias) sobre a base inteira; recomendável adicionar `WHERE CAST(DtaCaso AS date) >= ...` externamente para reduzir custo, salvo quando a demanda exigir o histórico completo.
3. **Janela de 14 dias** do `NEXT_BUSINESS` cobre feriados+final de semana, mas uma base muito antiga com sequência longa de feriados poderia ficar sem `NextBusinessDate` (casos raros).
4. **`GS11` é join morto** (canal de atendimento) — não afeta o resultado.
5. **`AtrasoBase = 999`** é usado como sentinela de "sem prazo" — em `StatusOSGeral` vira `''` (vazio), mas não é feita distinção explícita no `StatusOS2`.
6. **Feriados**: a tabela `geap_ta16_dia_nao_util` precisa estar atualizada — feriados novos não cadastrados subestimam o prazo útil.
7. **Sem filtro de contratado/UA/data na query** — filtrar externamente por `NroContratado`/`UF`/`DtaCaso` conforme a demanda.
8. **Não validada via EXPLAIN/execução real nesta atualização (2026-08-14)** — a execução de query no Athena estava bloqueada por permissão (`AccessDeniedException` em `athena:StartQueryExecution`) na sessão em que a query foi conferida; só os schemas de `ca97`/`ca96` foram checados via Glue Data Catalog.

---

## 10. Como usar numa demanda

1. Aplique filtro de data (`CAST(DtaCaso AS date) >= ...`) na CTE `QUERY` ou externamente, conforme o recorte temporal da demanda (não há filtro por padrão nesta versão).
2. Aplique filtro externo por `NroContratado`, `UF` ou `Situacao`, se a demanda for de uma OS/unidade específica.
3. Leia o resultado:
   - `StatusOS2 = '3-Fora do prazo'` → OS vencidas; cruze com `Parecer`/`Procedimento` para priorizar.
   - `DataLimite = 'Análise pendente'` → casos de reanálise (tipo 157) ainda não reanalisados.
   - `StatusOSGeral` traz o texto pronto para e-mail/planilha.
4. Para prazo em horas (tipos 16/17/27/161 com `StaPrazoEmHoras = 1`), o cálculo de dias úteis não se aplica — tratar à parte.

---

## 11. Referências relacionadas

- `relações\cadastro.md` — contexto das tabelas `geap_d020/d030/d037` (beneficiário/vínculo)
- `prata\ts_v1_autorizacao_base_sla.md` — outra visão de SLA do acervo (autorização), mesma família de negócio
- `aws_sla_os_prazos_por_motivo.md` — mesma query com os prazos brutos (`ca97`/`ca96`) abertos por `NmeTpoCaso`/`NmeMtvAtendimento`/`NmeMtvAtendimentoItem`
