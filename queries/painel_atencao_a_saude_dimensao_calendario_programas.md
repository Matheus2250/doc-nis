# Query: Painel Atenção à Saúde — Dimensão Calendário dos Programas

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Dimensão Calendário Programas.txt`
> Uso: gerar a **dimensão de datas** do painel de atenção à saúde: todos os dias com
> atendimento em `faturamento_consolidado` desde 2021-01-01 até hoje, com hierarquia
> de ano, mês, semana, trimestre e indicadores (dia da semana, fim de semana).

---

## 1. Objetivo

Construir o calendário do painel a partir dos próprios dados (datas de atendimento
do faturamento), com atributos prontos para agregação e drill-down:

- Ano, mês (número/nome/abreviação), dia do mês/ano;
- Dia da semana (número, nome, ordem segunda=1…domingo=7);
- Indicador de fim de semana;
- Semana do ano (nome), trimestre (nome/ano);
- `indice_ano_mes` (`YYYYMM`) e `qtd_de_dias_no_mes` — úteis para metas mensais.

O resultado permite responder, por exemplo: "qual o total de eventos por mês/trimestre?",
"como o uso dos programas se distribui entre semana vs fim de semana?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado
        │  SELECT DISTINCT CAST(dtaatendimento AS DATE)
        │  WHERE dtaatendimento IS NOT NULL
        │    AND data BETWEEN 2021-01-01 AND CURRENT_DATE
        ▼
datas (dias com atendimento)
        │  SELECT com ~25 colunas derivadas (YEAR/DAY/MONTH/WEEK/QUARTER/CASEs)
        ▼
Dimensão calendário (ORDER BY data)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Origem das datas de atendimento (CTE `datas`) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Dimensão (saída) | `data` (DATE) — chave para juntar com os fatos |

---

## 5. Detalhamento

### CTE `datas`
- `SELECT DISTINCT CAST(dtaatendimento AS DATE)` de `faturamento_consolidado`,
  com `dtaatendimento IS NOT NULL` e `DATE(dtaatendimento) BETWEEN DATE '2021-01-01'
  AND CURRENT_DATE`.

### `SELECT` final
- Uma linha por dia, com colunas derivadas por funções de data e CASEs:
  - **Ano**: `ano`, `ano_por_ordem_numerico` (ambos `YEAR(data)` — duplicados);
  - **Dia**: `dia_do_mes` (`DAY`), `dia_do_ano` (`DAY_OF_YEAR`),
    `dia_da_semana_numero` (`DAY_OF_WEEK`, 1=DOMINGO…7=SÁBADO conforme o CASE),
    `dia_da_semana_nome` (CASE 1→'DOMINGO'…7→'SABADO'),
    `dia_da_semana_por_ordem_d_n` (CASE: 1→7, senão `DAY_OF_WEEK-1`; segunda=1…domingo=7),
    `day_desc` (`dd/MM/yyyy`);
  - **Fim de semana**: `fim_de_semana_indicador` ('SIM' se `DAY_OF_WEEK IN (1,7)`, senão 'NAO');
  - **Mês**: `mes_numero`, `mes_abrev` ('JAN'…'DEZ'), `mes_nome` ('JANEIRO'…),
    `mes_ano` ('JAN/2025'), `indice_ano_mes` (`YEAR*100+MONTH`),
    `qtd_de_dias_no_mes` (`DAY(LAST_DAY_OF_MONTH(data))`);
  - **Semana**: `semana_do_ano_numero` (`WEEK`), `semana_nome` ('SEM 01'…),
    `semana_do_mes_numero` (`WEEK` — **na prática semana do ano**, ver §9),
    `semana_do_mes_nome` ('SEM 05/03');
  - **Trimestre**: `trimestre_numero` (`QUARTER`), `trimestre_nome` ('T1'…),
    `trimestre_ano_nome` ('2025 - T1').

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE` | CTE `datas` | janela do painel; `CURRENT_DATE` é dinâmico |
| `dtaatendimento IS NOT NULL` | CTE `datas` | descarta linhas sem data |

---

## 7. Regras de negócio

- **Semana do ano**: `WEEK(data)` (numeração ISO da semana).
- **Ordem dia da semana**: `dia_da_semana_por_ordem_d_n` converte domingo=7,
  segunda=1, …, sábado=6 (útil para ordenar).
- **Fim de semana**: apenas domingo (1) e sábado (7).
- **`day_desc`** usa `FORMAT_DATETIME` com máscara `dd/MM/yyyy` — padrão brasileiro.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `data` | Data (DATE) — chave da dimensão |
| `ano`, `ano_por_ordem_numerico` | Ano (duplicado) |
| `dia_do_mes`, `dia_do_ano` | Dia do mês / dia do ano |
| `dia_da_semana_numero`, `dia_da_semana_nome`, `dia_da_semana_por_ordem_d_n` | Dia da semana (1=DOMINGO…7=SÁBADO; ordem 2ª=1…dom=7) |
| `day_desc` | Data formatada `dd/MM/yyyy` |
| `fim_de_semana_indicador` | 'SIM' (dom/sáb) ou 'NAO' |
| `mes_numero`, `mes_abrev`, `mes_nome`, `mes_ano`, `indice_ano_mes` | Atributos de mês |
| `qtd_de_dias_no_mes` | Total de dias do mês |
| `semana_do_ano_numero`, `semana_nome` | Semana do ano |
| `semana_do_mes_numero`, `semana_do_mes_nome` | **`WEEK` (semana do ano)** — nomenclatura inconsistente, ver §9 |
| `trimestre_numero`, `trimestre_nome`, `trimestre_ano_nome` | Atributos de trimestre |

---

## 9. Cuidados e limitações

1. **Só existem dias com atendimento** — não há "gap-fill": dias sem evento não
   aparecem na dimensão. Para calendário completo, gerar via `UNNEST(SEQUENCE(...))`.
2. **`semana_do_mes_numero` usa `WEEK(data)`** (semana do ano, 1–53) — apesar do
   nome, não é a semana dentro do mês; e `semana_do_mes_nome` concatena esse valor
   com o mês ('SEM 05/03'). Rever a lógica se a intenção era semana do mês.
3. **`ano` e `ano_por_ordem_numerico` são idênticos** — coluna redundante.
4. **`fim_de_semana` considera apenas sábado/domingo** — feriados não são marcados.
5. **Dimensão dinâmica**: a cada execução a janela vai até `CURRENT_DATE` e pode
   ganhar dias novos; materializar (snapshot) se precisar de consistência histórica.
6. Origem é o **faturamento** — um dia sem qualquer atendimento (ex.: feriado
   nacional sem eventos) sai da dimensão.

---

## 10. Como usar numa demanda

1. Materialize a dimensão (`CREATE TABLE prata.dim_calendario_programas AS ...`) ou
   use como subconsulta.
2. Junte com os fatos do painel por `data` = `dtaatendimento` (cast para DATE).
3. Agrupe por `mes_ano`, `trimestre_ano_nome`, `fim_de_semana_indicador` etc.
4. Se precisar de calendário com todos os dias do período, complete a CTE `datas`
   com `SEQUENCE(DATE '2021-01-01', CURRENT_DATE, INTERVAL '1' DAY)`.

---

## 11. Referências relacionadas

- `prata\dim_calendario.md` — dimensão de calendário prata (alternativa completa)
- `prata\faturamento_consolidado.md` — fonte das datas (`dtaatendimento`)
- `queries\painel_atencao_a_saude_dimensao_beneficiarios_programas.md` —
  dimensão de beneficiários do mesmo painel (mesma janela 2021 → hoje)
