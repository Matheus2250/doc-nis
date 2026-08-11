# Query: Pedidos dos Últimos 90 Dias (Internação e SADT) com Tipo de Evento

> Arquivo: `queries\Query's\AWS - pedidos ultimos 90 dias (int e sadt).txt`
> Uso: listar os **pedidos de autorização** (internação e SADT) dos últimos 90 dias da
> conveniada 518, classificando cada pedido em tipo de evento (Oncologia, Imunobiológico,
> TEA, Internação Domiciliar, Internação Hospitalar, Tratamento Seriado, PGC) pela lista
> de itens médicos, e retornando **1 pedido por beneficiário × tipo de evento** (o mais recente).

---

## 1. Objetivo

Para pedidos da conveniada `518` com solicitação nos últimos 90 dias, a query:

- classifica o **item médico** (`item_medico`) em categorias de evento via uma lista de
  ~1.000 códigos hardcoded (`TpoEventoWith`);
- descarta pedidos classificados como `OUTROS`;
- deduplica com `ROW_NUMBER()` por **beneficiário + tipo de evento**, mantendo o pedido
  mais recente (`data_solicitacao DESC`) — `rn = 1`.

O resultado permite responder: "quais beneficiários tiveram pedidos de oncologia,
TEA, PGC, internação (domiciliar/hospitalar) etc. nos últimos 90 dias?", "quando foi
solicitado/autorizado e qual o prestador?", com dados do beneficiário (CIB, nome,
conveniada) e do item (nome, indicador de OPME).

---

## 2. Fluxo geral (CTEs)

Sem CTEs — uma subquery com `ROW_NUMBER` e filtro externo:

```
bronze.ts_autorizacao A
   ├─ LEFT JOIN ts_autorizacao_item I            (A.num_pedido = I.num_pedido)
   ├─ LEFT JOIN ts_grupo_estatistico E           (I.cod_grupo_estatistico — MORT0, não usado)
   ├─ LEFT JOIN geap_relacao_de_beneficiarios_raw B (CAST(nvcarteira AS VARCHAR) = A.num_associado)
   └─ LEFT JOIN prata.ts_v1_autorizacao V1      (A.num_pedido = V1.num_pedido)
        ▼
   CASE TpoEventoWith (~1.000 códigos item_medico → 7 categorias / 'OUTROS')
        ▼
   WHERE TpoEventoWith <> 'OUTROS'
     AND A.data_solicitacao >= current_date − 90 dias
     AND B.nroconveniada IN (518)
        ▼
   ROW_NUMBER() OVER (PARTITION BY nome_associado, TpoEventoWith
                      ORDER BY data_solicitacao DESC)
        ▼
   SELECT * ... WHERE rn = 1
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Pedidos de autorização (cabeçalho): datas, beneficiário, prestador, OPME | — |
| `ts_autorizacao_item` | bronze | Itens do pedido (`item_medico`, `nome_item`) — base da classificação de evento | — |
| `ts_grupo_estatistico` | bronze | **Join morto** — nenhuma coluna selecionada | — |
| `geap_relacao_de_beneficiarios_raw` | bronze | Beneficiário (CIB/nome, conveniada) — **vira INNER na prática** pelo filtro | — |
| `ts_v1_autorizacao` | prata | Situação do pedido e prestador (normalizados) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Pedido × item | `A.num_pedido = I.num_pedido` |
| Pedido × beneficiário | `CAST(B.nvcarteira AS VARCHAR) = A.num_associado` (CIB como texto) |
| Pedido × v1 | `A.num_pedido = V1.num_pedido` |
| Item × grupo estatístico | `I.cod_grupo_estatistico = E.cod_grupo_estatistico` (morto) |

---

## 5. Detalhamento (estágios)

1. **Junções**: `ts_autorizacao` com item (LEFT), grupo estatístico (LEFT — **morto**),
   beneficiário (LEFT, mas filtrado no WHERE) e `ts_v1_autorizacao` (LEFT — situação e prestador).
2. **Classificação `TpoEventoWith`** (CASE com ~1.000 códigos de `item_medico`):
   - `Oncologia` (~980 códigos);
   - `Imunobiologico` (6 códigos `20104391...20204230`);
   - `TEA` (12 códigos `50001213...98410741`);
   - `Internacao Domiciliar` (50 códigos `97xxxxxx/98xxxxxx`);
   - `Internacao Hospitalar` (~100 códigos `60xxxxxx/98xxxxxx`);
   - `Tratamento Seriados - Domiciliar` (21 códigos `97xxxxxx/97xxxxxx`);
   - `PGC` (~70 códigos);
   - `OUTROS` (default).
3. **Filtros** (ver §6).
4. **`ROW_NUMBER`** por `nome_associado + TpoEventoWith`, `ORDER BY data_solicitacao DESC` — mantém o pedido mais recente de cada par.
5. **Filtro externo `rn = 1`** — 1 linha por beneficiário × evento.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `TpoEventoWith <> 'OUTROS'` | WHERE (subquery) | hardcoded — exclui itens fora das listas |
| `A.data_solicitacao >= date_add('day', -90, current_date)` | WHERE (subquery) | **janela dinâmica** de 90 dias corridos |
| `B.nroconveniada IN (518)` | WHERE (subquery) | **hardcoded** — conveniada 518 (única) |
| `rn = 1` | WHERE externo | hardcoded — deduplica por beneficiário × evento |
| ~1.000 códigos `item_medico` | CASE (3×: SELECT, PARTITION, WHERE) | hardcoded — ver divergência no §9 |

---

## 7. Regras de negócio

- A classificação por `item_medico` é **exaustiva por lista**; o `ELSE 'OUTROS'` captura tudo que não está nas listas.
- O pedido é do beneficiário (`nome_associado`/CIB) — a deduplicação é **por nome + evento**, não por CPF/inscrição; homônimos podem colidir.
- `rn = 1` com `ORDER BY data_solicitacao DESC` = "último pedido de cada categoria".
- `TRANSLATE` remove acentos de situação, tratamento, caráter de atendimento, item e prestador (normalização para exibição/junção).
- `CIB = concat(A.num_associado, '*')` (carteira com sufixo).
- `Ind_carater`, `anexo_quimio`, `ind_opme` são expostos sem transformação (flags do pedido).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `num_pedido` | Número do pedido de autorização |
| `nom_situacao_pedido`, `NMETRATAMENTO`, `carater_atendimento` | Situação/tratamento/caráter (sem acentos) |
| `data_solicitacao`, `data_autorizacao` | Datas do pedido |
| `Nroinscricao`, `Seqcliente`, `CIB`, `nome_associado` | Beneficiário |
| `nroconveniada`, `sglconveniada` | Convênio (518) |
| `item_medico`, `nome_item` | Item autorizado |
| `data_provavel_internacao`, `data_internacao`, `data_alta` | Datas de internação |
| `cod_prestador`, `nome_prestador` | Prestador |
| `ind_opme`, `anexo_quimio`, `Ind_carater` | Flags do pedido |
| `TpoEventoWith` | Categoria do evento (Oncologia, Imunobiologico, TEA, Internacao Domiciliar, Internacao Hospitalar, Tratamento Seriados - Domiciliar, PGC) |

---

## 9. Cuidados e limitações

1. **CASE gigante duplicado 3×** (SELECT, PARTITION e WHERE) — manutenção propensa a divergência. **Divergência já existente**: no `WHERE`, a lista TEA tem **11 códigos** (sem `98410741`), enquanto o `SELECT`/`PARTITION` têm 12 — pedidos cujo único item seja `98410741` não passam no WHERE (divergência real de resultado).
2. **`B` (LEFT JOIN) vira INNER na prática**: o filtro `B.nroconveniada IN (518)` descarta pedidos sem match no `geap_relacao_de_beneficiarios_raw` (beneficiário não localizado).
3. **Deduplicação por `nome_associado`**: homônimos podem mesclar pedidos de pessoas diferentes; usar `num_associado`/CIB exige trocar a PARTITION.
4. **`ts_grupo_estatistico` é join morto** — não influencia o resultado.
5. **`data_solicitacao` aparece 2×** no SELECT (coluna duplicada).
6. **Janela de 90 dias corridos** — recortes mensais não são alinhados a competência.
7. **Volume**: `ts_autorizacao` × itens × beneficiários pode gerar linhas em dobro (pedido com N itens = N linhas antes do `rn=1`).
8. **Listas de códigos fechadas**: novos itens de oncologia/PGC sem atualização caem em `OUTROS` e somem do resultado.

---

## 10. Como usar numa demanda

1. Rode como está para a base de 90 dias da conveniada 518.
2. Para outra conveniada, troque `B.nroconveniada IN (518)`; para outra janela, ajuste `-90`.
3. Leia o resultado: filtre/agrupe por `TpoEventoWith` (ex.: `Oncologia`), por situação
   (`nom_situacao_pedido`) ou por prestador; `CIB`/`num_pedido` cruzam com autorização/faturamento.
4. Ao corrigir as listas de códigos, atualize **as 3 ocorrências** do CASE (SELECT, PARTITION, WHERE).
5. Se precisar de todos os pedidos (não só o mais recente), remova `WHERE rn = 1`.

---

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — estrutura da view de autorização (`ts_v1_autorizacao`)
- `prata\ts_v1_autorizacao_itens.md` — itens de autorização (complemento da leitura de `item_medico`)
- `prata\beneficiario.md` — contexto de beneficiários/carteira (CIB)
