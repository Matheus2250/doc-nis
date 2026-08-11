# Query: Pedidos por Tipo de Tratamento (Autorizações TMS)

> Arquivo: `queries\Query's\pedidos por tipo de tratamento.txt`
> Uso: listar pedidos de autorização (TMS/TopSaúde) de tratamentos específicos
> (códigos 7 e 26), em 13 prestadores determinados, que ainda **não têm data de
> internação** — acompanhamento de pedidos autorizados/em análise/negados sem
> atendimento efetivado.

---

## 1. Objetivo

- Seleciona pedidos de autorização (`ts_autorizacao`) dos tratamentos 7 e 26
  (`ts_tipo_tratamento`), de 13 prestadores, com solicitação a partir de
  2025-01 e sem `data_internacao`.
- Classifica a situação do pedido (Autorizado / Em Análise / Negado /
  Cancelado) e monta a data-hora de internação (ou apenas a data, quando não há
  hora).
- Permite responder: "quais pedidos desses tratamentos seguem sem internação no
  período?" e "qual a situação de cada um?".

## 2. Fluxo geral (CTEs)

Sem CTEs — pipeline única de um `SELECT DISTINCT` com 4 LEFT JOINs (que
degeneram em 3 INNERs pela ação dos filtros):

```
ts_autorizacao (Aut)
├─ LEFT JOIN ts_autorizacao_sequencia (Seq) ON num_pedido
├─ LEFT JOIN ts_prestador_servico (c) ON cod_prestador_exec = cod_prestador_ts
├─ LEFT JOIN ts_autorizacao_situacao (Sit) ON cod_situacao   ← join morto
└─ LEFT JOIN ts_tipo_tratamento (Trat) ON cod_tratamento
        ↓
SELECT DISTINCT (CASE situação + CASE data_hora_internacao)
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Pedidos de autorização (cabeçalho) | — |
| `ts_autorizacao_sequencia` | bronze | Sequências do pedido (`data_solicitacao`, `ind_situacao`) | — |
| `ts_prestador_servico` | bronze | `cod_prestador_ts` → `cod_prestador` (GEAP) e `nome_prestador` | 95.608 |
| `ts_autorizacao_situacao` | bronze | Dicionário de situação do pedido — **join morto** | — |
| `ts_tipo_tratamento` | bronze | Nome do tratamento (`cod_tratamento` 7 e 26) | — |

## 4. Chaves de junção

- `ts_autorizacao.num_pedido` ↔ `ts_autorizacao_sequencia.num_pedido`
- `ts_autorizacao.cod_prestador_exec` ↔ `ts_prestador_servico.cod_prestador_ts`
- `ts_autorizacao.cod_situacao` ↔ `ts_autorizacao_situacao.cod_situacao` (morto)
- `ts_autorizacao.cod_tratamento` ↔ `ts_tipo_tratamento.cod_tratamento`

## 5. Detalhamento

- `SELECT DISTINCT` evita duplicatas geradas pelos joins (um pedido pode ter
  várias sequências).
- `AnoMes` calculado na query: `YEAR(data_solicitacao)*100 + MONTH(data_solicitacao)`.
- Situação traduzida por CASE sobre `Seq.ind_situacao` (A/E/N/C).
- `data_hora_internacao`: se `Aut.hora_internacao` preenchida, concatena
  `data_internacao` (yyyy-MM-dd) + hora + ':00' como TIMESTAMP; senão, apenas a
  data de internação.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `(YEAR(seq.data_solicitacao)*100 + MONTH(seq.data_solicitacao)) >= 202501` | WHERE | **hardcoded** — período (jan/2025 em diante) |
| `Trat.COD_TRATAMENTO IN (7,26)` | WHERE | **hardcoded** — tipos de tratamento |
| `C.cod_prestador IN ('17085225','17093260','17102057','17104769','17110742','17111749','17111757','17111765','17113636','17113644','17113695','17100429','17051703')` | WHERE | **hardcoded** — 13 prestadores (string) |
| `Aut.data_internacao IS NULL` | WHERE | **hardcoded** — pedidos sem internação |

## 7. Regras de negócio

- Situação do pedido (CASE `Seq.ind_situacao`): 'A' → Autorizado; 'E' → Em
  Análise; 'N' → Negado; 'C' → Cancelado; senão 'Verificar'.
- `data_hora_internacao`: junção de data + hora quando a hora existe (com ':00'
  de preenchimento).

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| AnoMes | AAAAMM da solicitação (1ª coluna do DISTINCT) |
| `data_solicitacao` | Data da solicitação |
| `NUM_PEDIDO`, `num_seq_pedido` | Pedido e sequência |
| `cod_prestador`, `nome_prestador` | Prestador (código GEAP) e nome |
| `nome_tratamento` | Nome do tratamento |
| `Situacao` | Situação traduzida (A/E/N/C) |
| `data_hora_internacao` | Data/hora de internação (ou só data) |

## 9. Cuidados e limitações

1. **LEFT JOINs degeneram em INNER**: os filtros em `Trat`, `C` (e o cálculo de
   AnoMes sobre `Seq`) eliminam linhas sem correspondência — pedidos sem
   sequência ou com tratamento/prestador fora das listas saem do resultado.
2. **Join morto**: `ts_autorizacao_situacao` (alias `Sit`) nunca é selecionado
   nem filtrado.
3. `data_hora_internacao` sempre leva ':00' — o componente de hora é artificial
   quando a hora vem de `hora_internacao`, e a própria hora é ignorada caso o
   valor seja inválido (CAST de `data_internacao` apenas).
4. O filtro de mês usa `seq.data_solicitacao` (da sequência), não a data do
   pedido — sequências atualizadas tardiamente caem no mês correto, mas pedidos
   sem sequência somem (ver item 1).

## 10. Como usar numa demanda

1. Substitua a lista `C.cod_prestador IN (...)` pelos prestadores da demanda
   (manter aspas — é string).
2. Ajuste `>= 202501` para o período desejado.
3. Para todos os tratamentos, remova o filtro `COD_TRADAMENTO IN (7,26)`.
4. Leia `Situacao` para separar autorizados de negados e `data_hora_internacao`
   NULL como confirmação de não internado.

## 11. Referências relacionadas

- `bronze\ts_prestador_servico.md` — ponte prestador TMS × GEAP
- `prata\ts_v1_autorizacao.md` — visão prata de autorizações (contexto)
- `prata\autorizacao.md` — contexto de autorizações
