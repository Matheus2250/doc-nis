# Query: Pedidos por Críticas — Dia (Autorizações com Glosa 319)

> Arquivo: `queries\Query's\Pedidos por Criticas  - Dia.txt`
> Uso: listar **pedidos de autorização com crítica (motivo de glosa 319)** para
> um dia específico, com itens, quantidades, situação da sequência, contratado,
> UF e dados do beneficiário — respostas de "pedidos com crítica em X".

---

## 1. Objetivo

A query devolve os **itens de autorização** (TMS — `ts_autorizacao_item`) cujo
`cod_motivo_glosa = 319` (crítica de pedido) foram **solicitados em uma data
específica** (`seq.data_solicitacao`), com a situação da sequência da autorização,
as quantidades solicitada/liberada, o item médico, o contratado e a UF.

O resultado permite responder:
- "Quais pedidos caíram em crítica (motivo 319) no dia X?"
- "Qual a situação (autorizado/em análise/negado/cancelado) de cada sequência?"
- "Qual item e quantidades (solicitada × liberada) para cada pedido?"

---

## 2. Fluxo geral (CTEs)

```
Sem CTEs — um único SELECT DISTINCT com LEFT JOINs:

ts_autorizacao Aut
  ├─► ts_autorizacao_item i              ON num_pedido (itens; cod_motivo_glosa, item_medico, qtds)
  ├─► ts_prestador_servico P             ON cod_prestador_ts = cod_prestador_exec (ponte)
  ├─► geap_d024_contratado D024          ON CAST(nrocontratado AS VARCHAR) = cod_prestador
  ├─► ts_autorizacao_sequencia Seq       ON num_pedido + num_seq_pedido (situação, datas, UF)
  ├─► ts_tipo_tratamento Trat            ON cod_tratamento (dead)
  ├─► ts_autorizacao_item_msg M          ON num_pedido + num_seq_pedido + num_seq_item (dead)
  └─► prata.beneficiario B               ON num_associado (dead)

WHERE cod_motivo_glosa = 319 AND seq.data_solicitacao = DATE '2026-05-28'
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Pedido de autorização (cabeçalho) | — |
| `ts_autorizacao_item` | bronze | Itens do pedido: `cod_motivo_glosa`, `item_medico`, `qtd_solicitada/liberada` | — |
| `ts_autorizacao_sequencia` | bronze | Sequência: `ind_situacao`, datas, `UF` | — |
| `ts_prestador_servico` | bronze | Ponte `cod_prestador_ts` ↔ `cod_prestador` | 95.608 |
| `geap_d024_contratado` | bronze | Nome do contratado (`nmecontratado`) | — |
| `ts_tipo_tratamento` | bronze | Tipo de tratamento — **join morto** | — |
| `ts_autorizacao_item_msg` | bronze | Mensagens do item — **join morto** | — |
| `beneficiario` | prata | Beneficiário — **join morto** | — |

> As tabelas `ts_autorizacao*` não possuem doc própria no repositório.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Pedido × itens | `Aut.num_pedido = i.num_pedido` |
| Pedido × sequência | `Seq.num_pedido = Aut.num_pedido` **e** `Seq.num_seq_pedido = i.num_seq_pedido` |
| Prestador × contratado | `P.cod_prestador_ts = Aut.cod_prestador_exec`; `D024.cod_prestador = CAST(nrocontratado AS VARCHAR)` |
| Mensagens (morto) | `M.num_pedido + num_seq_pedido + num_seq_item` |
| Beneficiário (morto) | `B.num_associado = Aut.num_associado` |

---

## 5. Detalhamento (estágios)

- Seleção de colunas do cabeçalho (`Aut`), itens (`i`), sequência (`Seq`) e
  contratado (`D024`).
- `Pedido_seq` = `CONCAT(num_pedido, '-', num_seq_pedido)`; `nmecontratado` e
  `NmeServico` (nome do item) passam por `TRANSLATE` (remoção de acentos).
- Datas: `CAST(data_solicitacao / data_autorizacao AS DATE)`.
- `Situacao` via CASE sobre `Seq.ind_situacao` (A/E/N/C + fallback `'Verificar'`).
- `qtd_solicitada`/`qtd_liberada` castadas para INT; `cod_motivo_glosa` vindo do item.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `cod_motivo_glosa = 319` | WHERE | **hardcoded** — código da crítica |
| `seq.data_solicitacao = DATE '2026-05-28'` | WHERE | **hardcoded** — dia da demanda |
| Período/contratado | não existe | filtrar externamente |

> Para outra data, trocar o literal `DATE '2026-05-28'`; para outra crítica, o `319`.

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Situação da sequência | `A`→`Autorizado`; `E`→`Em Análise`; `N`→`negado`; `C`→`Cancelado`; senão `'Verificar'` |
| Pedido + sequência | `CONCAT(CAST(num_pedido AS varchar), '-', CAST(num_seq_pedido AS varchar))` |
| Nomes sem acento | `TRANSLATE(nmecontratado / nome_item, 'áàãâäÁÀÃÂÄéèêëÉÈÊËíìîïÍÌÎÏóòõôöÓÒÕÔÖúùûüÚÙÛÜçÇ', 'aaaaaAAAAAeeeeEEEEiiiiIIIIoooooOOOOOuuuuUUUUcC')` |
| Quantidades | `CAST AS INT` (trunca decimais) |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Pedido_seq` | `num_pedido-num_seq_pedido` |
| `nrocontratado`, `nmecontratado` | Contratado (nome sem acentos) |
| `Dta_solicitacao`, `Dta_autorizacao` | Datas da solicitação/autorização |
| `UF` | UF do pedido (sequência) |
| `Situacao` | Situação da sequência (Autorizado/Em Análise/negado/Cancelado/Verificar) |
| `item_medico` | Item médico (código) |
| `NmeServico` | Nome do item (sem acentos) |
| `qtd_solicitada`, `qtd_liberada` | Quantidades (INT) |
| `num_seq_item` | Nº de sequência do item |
| `cod_motivo_glosa` | Código do motivo da crítica (319) |

---

## 9. Cuidados e limitações

1. **Data hardcoded** (`2026-05-28`): o resultado é instantâneo de um dia —
   para série histórica, parametrizar ou remover o filtro.
2. **Motivo 319 hardcoded**: demais críticas exigem trocar o código (e o nome do
   arquivo deixa de ser literal).
3. **Joins mortos**: `ts_tipo_tratamento`, `ts_autorizacao_item_msg` e
   `prata.beneficiario` não alimentam a saída — apenas custo (e risco de
   multiplicação de linhas, mitigado pelo `SELECT DISTINCT`).
4. **CASE com fallback `'Verificar'`**: situações fora de A/E/N/C aparecem como
   `'Verificar'` (inclusive `NULL`).
5. **`UF` sem alias de tabela** — vem de `ts_autorizacao_sequencia`; se o
   cabeçalho também tiver `UF`, verificar a coluna retornada.
6. **`CAST(nrocontratado AS VARCHAR) = cod_prestador`**: cast implícito de
   `cod_prestador` (string) — verificar formato (zeros à esquerda).
7. **Sem filtro de período além do dia**: pedidos solicitados em outros dias do
   mesmo lote não aparecem.

---

## 10. Como usar numa demanda

1. Troque a data `DATE '2026-05-28'` pelo dia da demanda (e o `319` pela crítica, se for o caso).
2. Leia o resultado:
   - `Situacao` mostra o estágio de cada sequência do pedido crítico.
   - `qtd_solicitada` vs `qtd_liberada` mostra o impacto da crítica.
   - Agrupe por `nrocontratado`/`UF` para visão gerencial.
3. Para acompanhar mensagens da crítica, descomente/reutilize o join `M`
   (`ts_autorizacao_item_msg`).

---

## 11. Referências relacionadas

- `bronze\ts_prestador_servico.md` — ponte `cod_prestador_ts` ↔ `cod_prestador`
- `bronze\geap_d024_contratado.md` — cadastro do contratado (nome)
- `prata\beneficiario.md` — beneficiário (join morto, contexto `num_associado`)
- `relações\autorizacao_opme.md` — junções do domínio de autorização (num_pedido/num_seq_pedido)
