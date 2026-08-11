# Query: Remessas Devolvidas (por prestador)

> Arquivo: `queries\Query's\Remessas Devolvidas.txt`
> Uso: listar remessas (NR) de um prestador com dados de devolução (data,
> observação) e valores (contas, glosado, aprovado) — consulta simples de
> devoluções TMS.

---

## 1. Objetivo

- Extrai de `bronze.ts_ctm_nr` as remessas de um prestador com os campos de
  devolução e valores.
- Traz exemplo pronto (`'17074592'`) e opções comentadas: filtrar apenas
  remessas com data de devolução e/ou remessas específicas.
- Permite responder: "quais remessas do prestador foram devolvidas, com qual
  observação e valores?".

## 2. Fluxo geral (CTEs)

Sem CTEs — `SELECT` direto de uma única tabela:

```
bronze.ts_ctm_nr (tsrr)
  ├─ WHERE cod_prestador IN ('17074592')        ← prestador
  ├─ (comentado) dt_registro_devolucao IS NOT NULL
  └─ (comentado) num_grd IN ()
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_ctm_nr` | bronze | Remessas (NR): devoluções e valores do lote | 2.042.831 |

## 4. Chaves de junção

— (nenhuma junção)

## 5. Detalhamento

- Projeção direta das colunas; valores convertidos com
  `CAST AS DECIMAL(12,2)`.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `cod_prestador IN ('17074592')` | WHERE | **hardcoded** — trocar pelo prestador da demanda (string) |
| `tsrr.dt_registro_devolucao IS NOT NULL` | comentado | excluir remessas sem data de devolução |
| `num_grd IN ()` | comentado | pesquisar remessa específica |

## 7. Regras de negócio

- Sem lógica de cálculo na query — os valores vêm prontos da tabela.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `cod_prestador` | Prestador |
| `num_grd` | Remessa (NR) |
| `data_entrega` | Data de entrega da remessa |
| `ind_uso` | 'A' (ativa) / 'R' (revisada) |
| `dt_devolucao` | Data da devolução |
| `obs_devolucao` | Observação da devolução |
| `valor_contas`, `valor_glosado`, `val_aprovado` | Valores (DECIMAL(12,2)) |

## 9. Cuidados e limitações

1. **Sem o filtro `dt_registro_devolucao IS NOT NULL`** (descomentável), a query
   retorna também remessas sem devolução (com `dt_devolucao` nula) — descomente
   conforme a demanda.
2. `cod_prestador` é string — manter as aspas na substituição.
3. Não cruza com SISGEAP nem com as contas (`ts_ctm_nr_contas`); para ver o
   outro lado (situação SISGEAP, valores faturados) usar a reconciliação.

## 10. Como usar numa demanda

1. Troque `'17074592'` pelo prestador da demanda.
2. Descomente o filtro de `dt_registro_devolucao` para retornar apenas
   devolvidas.
3. Se a demanda for de remessa específica, preencha `num_grd IN (...)`.
4. Leia `dt_devolucao`/`obs_devolucao` para o motivo e `valor_contas` ×
   `val_aprovado` para o impacto.

## 11. Referências relacionadas

- `bronze\ts_ctm_nr.md` — estrutura da tabela (devoluções, valores)
- `bronze\ts_ctm_nr_contas.md` — contas TMS (para cruzar com a remessa)
- `queries\remessa_reconciliacao_tms_sisgeap.md` — contexto de devoluções × SISGEAP
