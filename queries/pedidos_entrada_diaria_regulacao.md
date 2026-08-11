# Query: Pedidos de Entrada Diária — Automático × Regulado (Painel de Regulação)

> Arquivo: `queries\sql\pedidos_entrada_diaria_regulacao.sql`
> Uso: nova aba do **painel de regulação (BI)** — lista os pedidos que entram por
> dia, discriminados por pedido e sequência, e classifica cada um em
> **Automático** ou **Regulado**, para acompanhar volume e natureza da entrada
> diária no fluxo de regulação.
> Solicitante: **Lucas Vitorio (GRA)**.
> Status: **NOVO** — criado para esta demanda; validado via `EXPLAIN` em
> 2026-08-07 (workgroup `prd.predicta`) e com valores reais amostrados na
> mesma data.

---

## 1. Objetivo

- Responder "quantos pedidos entraram hoje/no dia X, e quantos foram
  atendidos automaticamente vs. foram para regulação?".
- Servir de fonte para uma **aba de acompanhamento diário** no painel de
  regulação existente: lista detalhada (pedido + sequência) e indicadores
  agregados por dia (volume total, automático, regulado, % de cada um).
- Base única: `prata.ts_v1_autorizacao`, que já traz o pedido no grão
  pedido + sequência com a data de entrada e a classificação de atuação.

## 2. Fluxo geral

Sem CTEs — dois SELECTs sobre a mesma tabela, grãos diferentes:

```
prata.ts_v1_autorizacao
  ├─ BLOCO 1 (detalhe): 1 linha por num_pedido + num_seq_pedido, filtrado por dia
  │    CASE atuacao_pedido → 'Automático' | 'Regulado' | 'Não classificado'
  └─ BLOCO 2 (resumo): GROUP BY date(data_soliticao_seq)
       COUNT/COUNT DISTINCT condicionados por atuacao_pedido
```

## 3. Tabela envolvida

| Tabela | Schema | Papel na query |
|---|---|---|
| `ts_v1_autorizacao` | prata | Fonte única — pedido/sequência, data de solicitação, `atuacao_pedido` |

Ver `prata\ts_v1_autorizacao.md` para a estrutura completa (36 colunas).

## 4. Chave de granularidade

- `num_pedido` + `num_seq_pedido` identificam a linha (um pedido pode ter
  várias sequências — ex.: itens liberados em momentos diferentes).
- `data_soliticao_seq` é a data de entrada usada para "pedidos que entram por
  dia" (não é a data de autorização).

## 5. Classificação Automático × Regulado

Valores reais de `atuacao_pedido` confirmados por amostragem em 2026-08-07
(`GROUP BY atuacao_pedido` na tabela inteira):

| Valor de `atuacao_pedido` | Classificação na aba | Linhas (amostra) | Pedidos distintos (amostra) |
|---|---|---|---|
| `Ação Automática` | Automático | 7.158.081 | 7.128.973 |
| `Regulação` | Regulado | 4.649.805 | 2.953.626 |

- Apenas esses dois valores existem hoje; o CASE inclui um terceiro rótulo
  **"Não classificado"** como rede de segurança (`NULL` ou valor novo), para
  não fazer a aba silenciosamente sumir com pedidos se a origem introduzir uma
  categoria nova.
- **Reguladas têm mais sequências por pedido** que automáticas (4.649.805 /
  2.953.626 ≈ 1,57 vs. 7.158.081 / 7.128.973 ≈ 1,004) — esperado, pois pedidos
  regulados passam por mais idas e voltas (múltiplas sequências).

## 6. Volume real (amostra últimos 10 dias, coletada em 2026-08-07)

| Dia | Pedidos | Sequências | Automáticos | Regulados |
|---|---|---|---|---|
| 2026-08-05 | 20.961 | 21.975 | 14.788 | 6.176 |
| 2026-08-04 | 21.142 | 22.224 | 14.521 | 6.627 |
| 2026-08-03 | 21.363 | 22.502 | 15.087 | 6.294 |
| 2026-08-02 (dom.) | 1.806 | 1.839 | 1.224 | 583 |
| 2026-08-01 (sáb.) | 6.607 | 6.765 | 4.340 | 2.271 |
| 2026-07-31 | 17.658 | 18.831 | 12.158 | 5.511 |
| 2026-07-30 | 20.428 | 21.604 | 14.231 | 6.205 |
| 2026-07-29 | 21.379 | 22.771 | 14.774 | 6.637 |
| 2026-07-28 | 20.942 | 22.385 | 14.419 | 6.534 |

- Volume útil ≈ 17-21 mil pedidos/dia em dias de semana, caindo bastante no
  fim de semana — parâmetro útil para dimensionar o card/gráfico da aba.
- Proporção Automático/Regulado fica em torno de **70% automático / 30%
  regulado** nos dias de semana observados.
- `2026-08-06` e `2026-08-07` (dia da coleta) aparecem com volume muito baixo
  porque a extração/carga do dia ainda não tinha completado — **não usar o dia
  corrente como referência de volume "fechado"** na aba (considerar D-1 como
  último dia completo, ou sinalizar visualmente o dia em carga).

## 7. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `data_soliticao_seq = DATE '2026-08-07'` | WHERE (Bloco 1 — detalhe) | **trocar pelo dia** selecionado no painel (parâmetro de filtro da aba) |
| `data_soliticao_seq >= DATE '2026-01-01'` | WHERE (Bloco 2 — resumo) | início da janela do gráfico/série diária — ajustar ao período que a aba deve exibir |
| `data_soliticao_seq <= current_date` | WHERE (Bloco 2) | **necessário** — ver §9 (datas corrompidas no futuro) |

## 8. Colunas de saída

**Bloco 1 (detalhe)**

| Coluna | Significado |
|---|---|
| `dia` | Data de entrada do pedido (`data_soliticao_seq`) |
| `num_pedido`, `num_seq_pedido` | Pedido e sequência (grão da linha) |
| `atuacao_pedido`, `classificacao` | Valor bruto e classificação (Automático/Regulado/Não classificado) |
| `nom_situacao_pedido`, `nom_situacao_seq` | Situação do pedido e da sequência |
| `nome_tratamento`, `nom_grupo_tratamento`, `carater_atendimento` | Natureza da solicitação |
| `nome_associado`, `cod_prestador`, `nome_prestador`, `uf` | Beneficiário e prestador |

**Bloco 2 (resumo diário)**

| Coluna | Significado |
|---|---|
| `dia` | Data de entrada |
| `qtd_pedidos` | Pedidos distintos no dia |
| `qtd_sequencias` | Total de linhas (pedido × sequência) no dia |
| `pedidos_automaticos` / `sequencias_automaticas` | Automático — por pedido / por sequência |
| `pedidos_regulados` / `sequencias_reguladas` | Regulado — por pedido / por sequência |
| `pedidos_nao_classificados` | Rede de segurança — deve ficar em 0; se não ficar, investigar novo valor de `atuacao_pedido` |

## 9. Cuidados e limitações

1. **Datas corrompidas em `data_soliticao_seq`**: a tabela tem outliers de
   data completamente fora do domínio (ex.: `3202-04-14`, `8202-06-08` —
   aparentam ser dígitos de ano trocados/typo de digitação). Sem o filtro
   `data_soliticao_seq <= current_date`, esses registros aparecem como
   "pedidos futuros" e quebram a série temporal da aba (eixo X esticado por
   séculos). **Sempre limitar o teto da janela.**
2. **`num_pedido` distinto ≠ soma de automáticos + regulados**: um mesmo
   pedido pode ter sequências com `atuacao_pedido` diferente entre si (ex.:
   uma sequência automática e outra regulada no mesmo pedido) — por isso
   `pedidos_automaticos + pedidos_regulados` pode passar de `qtd_pedidos`.
   Se a aba exigir "1 pedido = 1 categoria", definir uma regra de desempate
   (ex.: prioridade para "Regulado" se qualquer sequência for regulada) e
   ajustar o CASE/agregação.
3. **Volume da tabela** (~124 MB no `SELECT *`, ver `prata\ts_v1_autorizacao.md`)
   — o Bloco 2 sem filtro de data faria full scan; manter sempre a janela de
   `data_soliticao_seq` no WHERE.
4. **Dia corrente parcial**: como no exemplo de `2026-08-06`/`2026-08-07`
   acima, o dia em andamento tem carga incompleta — a aba deve deixar claro
   (ex.: rótulo "em atualização") quando exibir o dia corrente, para não
   parecer queda real de volume.
5. **`atuacao_pedido` novo**: se surgir um terceiro valor além de
   `Ação Automática`/`Regulação`, ele cai em "Não classificado" — monitorar
   `pedidos_nao_classificados` (Bloco 2) para detectar isso rapidamente.

## 10. Como usar numa demanda

1. **Card/gráfico de série diária**: usar o Bloco 2, com a janela de datas
   parametrizada pelo filtro de período do painel (últimos 30/90 dias, mês
   corrente, etc.).
2. **Tabela de drill-down por dia**: usar o Bloco 1, filtrando pelo dia
   clicado no gráfico do Bloco 2 (padrão master-detail).
3. **% Automático × Regulado**: calcular na camada de visualização a partir de
   `pedidos_automaticos` / `qtd_pedidos` e `pedidos_regulados` / `qtd_pedidos`
   (ou por sequência, conforme o indicador desejado — ver §6 para a diferença
   entre as duas óticas).
4. Se a aba precisar de mais contexto por pedido (contratado/glosa/valor),
   cruzar por `num_pedido` com `prata.autorizacao` ou `ts_autorizacao_item`
   (bronze) conforme a necessidade.

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — estrutura completa da tabela-fonte
- `prata\ts_v1_autorizacao_itens.md` — itens de autorização (complemento, mesmo `atuacao_pedido`)
- `prata\ts_v1_autorizacao_base_sla.md` — base de SLA (mesma classificação de atuação)
- `queries\pedidos_regulados_por_usuario.md` — auditoria de produtividade por regulador (nível item, TMS)
- `queries\aws_pedidos_ultimos_90_dias.md` — outro recorte de pedidos por tipo de evento
- `relações\autorizacao_opme.md` — junções do domínio de autorização
