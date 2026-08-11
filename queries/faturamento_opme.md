# Query: Faturamento de OPME — Autorização TMS × Remessa (TMS/Inpart)

> Arquivo: `queries\Query's\FATURAMENTO_OPME.txt`
> Uso: cruzar **autorizações de OPME** (TMS — `ts_autorizacao*`) com a **remessa
> faturada** (`ts_ctm_nr`) e o prestador, mostrando situação da autorização,
> valores de contas lidas e o total autorizado por pedido/sequência/mês/remessa.

---

## 1. Objetivo

A query agrega os valores de autorização de OPME (`ts_autorizacao_item`) e os
liga à remessa de faturamento (`ts_ctm_nr`), ao prestador (`ts_prestador_servico`)
e à situação da autorização (`ts_autorizacao_sequencia`), resultando em uma linha
por combinação **pedido + sequência + mês + remessa + fornecedor OPME**.

O resultado permite responder:
- "Qual o valor total autorizado de OPME por pedido/remessa?"
- "A autorização foi autorizada, negada, cancelada ou está em análise?"
- "Qual o valor de contas lidas na remessa para aquele pedido?"
- "Qual fornecedor OPME e qual prestador faturaram?"

---

## 2. Fluxo geral (CTEs)

```
ts_autorizacao_item
│  agrega SUM(val_total) por (num_pedido, num_seq_pedido, mes_ano_ref, num_grd, cod_fornecedor_opme)
│  filtros: mes_ano_ref NOT NULL, num_grd NOT NULL
▼
CTE Autorizacao ───────────────► INNER JOIN ts_ctm_nr (remessa, por num_grd)
                                   INNER JOIN ts_prestador_servico (prestador, por cod_prestador_ts)
                                   LEFT JOIN ts_autorizacao_sequencia (situação da autorização)
                                   LEFT JOIN ts_situacao_remessa (nome da situação da remessa)
                                   ▼
                          SELECT final (SenhaConvenio, Situacao, valores)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao_item` | bronze | Itens autorizados de OPME — origem do valor total por pedido | — |
| `ts_ctm_nr` | bronze | Remessa (NR): liga o `num_grd` da autorização à remessa faturada; traz `cod_prestador_ts`, `ind_situacao`, `valor_contas_lidas` | 2.042.831 |
| `ts_prestador_servico` | bronze | Traduz `cod_prestador_ts` → `cod_prestador`/`nome_prestador` | 95.608 |
| `ts_autorizacao_sequencia` | bronze | Sequência da autorização: `ind_situacao`, datas, `num_autorizacao` | — |
| `ts_situacao_remessa` | bronze | Dicionário `ind_situacao` → `nome_situacao` (situação da remessa) | 52 |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Autorização × remessa | `ts_autorizacao_item.num_grd` = `ts_ctm_nr.num_grd` |
| Remessa × prestador | `ts_ctm_nr.cod_prestador_ts` = `ts_prestador_servico.cod_prestador_ts` |
| Pedido × sequência | `ts_autorizacao_sequencia.num_pedido` = `A.num_pedido` **e** `num_seq_pedido` |
| Situação da remessa | `ts_ctm_nr.ind_situacao` = `ts_situacao_remessa.ind_situacao` |

---

## 5. CTE a CTE

### `Autorizacao`
- Filtra `ts_autorizacao_item` onde `mes_ano_ref IS NOT NULL AND num_grd IS NOT NULL`
  (só itens com competência e remessa definidas).
- `SUM(val_total)` agrupado por `num_pedido, num_seq_pedido, mes_ano_ref, num_grd,
  cod_fornecedor_opme` — uma linha por pedido-sequência-mês-remessa-fornecedor.

### `SELECT` final
- `INNER JOIN ts_ctm_nr` → **remove** autorizações sem remessa correspondente.
- `INNER JOIN ts_prestador_servico` → remove remessas sem prestador traduzível.
- `LEFT JOIN ts_autorizacao_sequencia` → situação da autorização (pode ser NULL).
- `LEFT JOIN ts_situacao_remessa` → `nome_situacao` da remessa (pode ser NULL).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `mes_ano_ref IS NOT NULL AND num_grd IS NOT NULL` | CTE `Autorizacao` | qualidade mínima do dado |
| `INNER JOIN` com `ts_ctm_nr` / `ts_prestador_servico` | SELECT final | elimina autorizações sem remessa/prestador |
| Período, contratado, pedido | não existe | filtrar externamente, se necessário |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Senha de convênio | `CONCAT(num_pedido, '-', CAST(num_seq_pedido AS INT))` |
| Situação da autorização | `S.ind_situacao`: `'A'`→`Autorizado`; `'E'`→`Em Analise`; `'C'`→`Cancelado`; `'N'`→`Negado` (demais → NULL) |
| Valor total autorizado | `SUM(val_total)` por pedido/sequência/mês/remessa/fornecedor |
| Casas decimais | `valor_contas_lidas` e `valor_total_na_autorizacao` com `CAST AS DECIMAL(12,2)` |

> Nota: `Situacao` (autorização) vem de `ts_autorizacao_sequencia.ind_situacao`;
> `nome_situacao` vem de `ts_situacao_remessa` — são situações de coisas diferentes
> (autorização × remessa) e não devem ser confundidas.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `SenhaConvenio` | `num_pedido-num_seq_pedido` (senha de convênio) |
| `Situacao` | Situação da **autorização** (Autorizado/Em Analise/Cancelado/Negado) |
| `data_solicitacao`, `data_autorizacao` | Datas da autorização |
| `num_autorizacao` | Número da autorização |
| `mes_ano_ref` | Competência da remessa |
| `num_grd` | Número da remessa (NR) |
| `cod_fornecedor_opme` | Fornecedor OPME (código Inpart) |
| `cod_prestador`, `nome_prestador` | Prestador que faturou |
| `valor_contas_lidas` | Valor das contas lidas na remessa (DECIMAL(12,2)) |
| `nome_situacao` | Nome da situação da **remessa** |
| `valor_total_na_autorizacao` | Valor total autorizado para a combinação (DECIMAL(12,2)) |

---

## 9. Cuidados e limitações

1. **`INNER JOIN` com `ts_ctm_nr`**: autorizações de OPME sem remessa correspondente
   (ainda não faturadas) **somem do resultado** — para ver tudo, trocar por LEFT JOIN.
2. **Sem filtro de período/contratado**: varre `ts_autorizacao_item` e `ts_ctm_nr`
   inteiros (2M+ linhas); filtrar por `mes_ano_ref` ou `num_grd` externamente.
3. **CASE de situação sem `ELSE`**: `ind_situacao` fora de A/E/C/N retorna NULL.
4. **`CAST(AS DECIMAL(12,2))`** pode truncar totais muito grandes (12 dígitos inteiros+decimais).
5. **Join de sequência por (pedido, sequência) apenas** — se a sequência não existir
   em `ts_autorizacao_sequencia`, situação/datas ficam NULL.
6. **Nomes com acentos**: `nome_situacao` não passa por `TRANSLATE` (diferente do
   padrão de outras queries do domínio).

---

## 10. Como usar numa demanda

1. Defina o escopo (pedido, mês, fornecedor) e filtre externamente ou no CTE `Autorizacao`.
2. Leia o resultado:
   - `Situacao = 'Negado'/'Cancelado'` → autorização não vigente, mesmo com remessa.
   - `valor_total_na_autorizacao` vs `valor_contas_lidas` → compara autorizado × faturado.
   - `nome_situacao` NULL → remessa sem situação cadastrada.
3. Se a demanda exigir ver autorizações **sem remessa**, mude os `INNER JOIN` para `LEFT JOIN`.

---

## 11. Referências relacionadas

- `bronze\ts_ctm_nr.md` — estrutura da remessa (NR) usada no join
- `bronze\ts_ctm_nr_contas.md` — contas da remessa (nível conta, complemento)
- `bronze\ts_situacao_remessa.md` — dicionário de situações (`nome_situacao`)
- `bronze\ts_prestador_servico.md` — ponte `cod_prestador_ts` ↔ `cod_prestador`
- `relações\autorizacao_opme.md` — junções do domínio OPME (pedido/autorização)
- `prata\faturamento_opme_sisgeap.md`, `prata\faturamento_opme_ppe.md` — visões consolidadas de faturamento OPME
