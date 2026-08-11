# Query: Internados Hoje (Alta App + Diárias)

> Arquivo: `queries\Query's\AWS - Internados hoje (alta app + diárias).txt`
> Uso: listar beneficiários **internados hoje** (internação ativa, sem alta), cruzando a
> autorização da TMS (`ts_autorizacao`) com três fontes de alta — alta hospitalar de
> contas (`ts_ctm_nr_contas`), alta registrada no app (`geap_rt002`) e limite de diárias —
> além do cadastro do tratamento.

---

## 1. Objetivo

Monta a fotografia de quem está internado no momento, a partir da autorização
(`ts_autorizacao`) com internação ativa (`ind_internado = 'S'`), e só considera o
paciente "com alta" se **nenhuma** das fontes indicar o fim da internação:

| Fonte de alta | Coluna |
|---|---|
| Autorização (TMS) | `Aut.data_alta` |
| Contas médicas | `Contas.dat_alta_hospitalar` |
| Alta registrada no app | `AltaApp.dtaalta` |
| Limite de diárias | `AA.data_limite_diarias` |

O resultado permite responder: "quem está internado hoje?", "em que prestador/UF",
"qual tratamento e caráter", "desde quando" (`data_hora_internacao`) e "qual a data
provável de internação/alta".

---

## 2. Fluxo geral (estágios)

Sem CTEs; pipeline de enriquecimento a partir da autorização:

```
ts_autorizacao (Aut) ── driver (data_internacao IS NOT NULL)
   │ LEFT JOIN
   ├── ts_autorizacao_item (Item)      → item ativo (ind_situacao='A', num_seq_pedido=1)
   ├── ts_autorizacao_situacao (Sit)   → situação (não usada no SELECT final)
   ├── ts_tipo_tratamento (Trat)       → ind_internado='S', regime ≠ 3, sem psiquiatria
   ├── prata.ts_v1_autorizacao (Prata) → UF e cod_prestador
   ├── ts_ctm_nr_contas (Contas)       → dat_alta_hospitalar (ind_tipo_alta IN 22 códigos)
   ├── ts_tipo_alta (Alta)             → nome da alta (dicionário)
   ├── geap_rt002_auditoria_internacao_direta (AltaApp) → dtaalta (alta no app)
   └── ts_autorizacao (AA, self)       → data_limite_diarias (zerada se limite ainda
                                         não venceu; vencida = "alta presumida")
SELECT DISTINCT (colunas + CASEs)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Driver: autorizações de internação (2 ocorrências: `Aut` e self `AA` para limite de diárias) | — |
| `ts_autorizacao_item` | bronze | Filtra item ativo (`ind_situacao='A'`, `num_seq_pedido=1`); não traz colunas ao SELECT | — |
| `ts_autorizacao_situacao` | bronze | Dicionário de situação; **join morto** (nenhuma coluna usada) | — |
| `ts_tipo_tratamento` | bronze | `ind_internado`, `cod_tipo_regime`, `nome_tratamento` (elegibilidade) | — |
| `ts_v1_autorizacao` | prata | `Uf`, `cod_prestador` do beneficiário | — |
| `ts_ctm_nr_contas` | bronze | `dat_alta_hospitalar` (alta nas contas), filtrada por `ind_tipo_alta` | 21.167.447 |
| `ts_tipo_alta` | bronze | Dicionário `cod_tipo_alta` → `nome_alta` | — |
| `geap_rt002_auditoria_internacao_direta` | bronze | Alta registrada pelo app (`dtaalta`) | — |

---

## 4. Chaves de junção

| Relação | Chave |
|---|---|
| Autorização × item | `Aut.Num_pedido = Item.Num_pedido` |
| Autorização × tratamento | `Aut.cod_tratamento = Trat.cod_tratamento` |
| Autorização × prata | `Item.Num_pedido = Prata.Num_pedido` |
| Autorização × contas | `Aut.Num_pedido = Contas.Num_pedido` + `ind_tipo_alta IN (...)` |
| Autorização × alta app | `Aut.Num_pedido = CAST(AltaApp.nrogspsolicitacao AS VARCHAR)` |
| Autorização × limite de diárias | `Aut.Num_pedido = AA.num_pedido` (self) |

---

## 5. Detalhamento (estágios)

- **Driver `Aut`**: `ts_autorizacao` com `data_internacao IS NOT NULL`.
- **`Item`**: restringe ao item ativo de seq 1; usado só como filtro (via WHERE).
- **`Trat`**: garante tratamento de internação (`ind_internado='S'`), regime não-ambulatorial
  (`cod_tipo_regime <> 3`) e exclui psiquiatria (internação e hospital dia).
- **`Contas`**: traz a alta hospitalar registrada nas contas médicas; o join já carrega a
  lista de tipos de alta considerados (22 códigos hardcoded no ON).
- **`AltaApp`**: alta pelo app; `nrogspsolicitacao` é `decimal`, convertido para `varchar`
  para casar com `Num_pedido`.
- **`AA`** (self): recalcula `data_limite_diarias` — se faltam mais de 30 dias para o
  limite vencer (`date_add('day',30,limite) >= current_date`) retorna `NULL` (diárias
  ainda em curso); caso contrário mantém a data (limite vencido conta como "alta").
- **SELECT**: `DISTINCT` sobre os campos + CASEs (ver §7).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `Item.ind_situacao = 'A'` | WHERE | hardcoded — item ativo |
| `Item.num_seq_pedido = 1` | WHERE | hardcoded — primeiro item |
| `Aut.data_internacao IS NOT NULL` | WHERE | hardcoded |
| `Trat.ind_internado = 'S'` | WHERE | hardcoded — tratamento de internação |
| `Trat.cod_tipo_regime <> 3` | WHERE | hardcoded — exclui regime 3 |
| `Trat.nome_tratamento <> 'INTERNAÇÃO - PSIQUIÁTRICA'` / `<> 'HOSPITAL DIA - PSIQUIÁTRICA'` | WHERE | hardcoded |
| `Contas.ind_tipo_alta IN (14,41,63,64,72,12,16,42,43,65,66,74,11,32,62,67,15,19,51,61,77,81)` | JOIN `Contas` | hardcoded — tipos de alta considerados |
| `Trat.cod_tipo_regime = 1` | comentado | ~73.657 linhas (comentário do autor) |
| `(YEAR(data_internacao)*100+MONTH(...)) >= 202501` | comentado | limite de data |
| `coalesce(data_alta, dat_alta_hospitalar, dtaalta) IS NULL` e versão com `AA.data_limite_diarias` | comentado | **filtro decisivo de "internado hoje"** — ativar |

---

## 7. Regras de negócio

- **`data_hora_internacao`**: concatena `data_internacao` + `hora_internacao:00` quando a
  hora existe; senão usa só a data (cast para `TIMESTAMP`).
- **`DtaAlta`**: `COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta,
  AA.data_limite_diarias)` — primeira alta encontrada nas 4 fontes.
- **`Nome_alta`**: se o dicionário `ts_tipo_alta` não tem nome (`nome_alta IS NULL`) mas a
  autorização marcou alta, rotula `'Alta no Sistema'`.
- **`AnoMes`**: `YEAR(data_internacao)*100 + MONTH(data_internacao)` (AAAAMM).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NUM_PEDIDO` | Número da autorização/pedido |
| `nome_tratamento` | Tratamento da internação |
| `data_provavel_internacao` | Data provável de internação |
| `data_hora_internacao` | Data/hora efetiva de internação (concat data + hora) |
| `DtaAlta` | Primeira data de alta entre as 4 fontes (pode ser NULL = ainda internado) |
| `data_limite_diarias` | Limite de diárias (NULL se ainda em curso) |
| `Nome_alta` | Nome do tipo de alta ou `'Alta no Sistema'` |
| `num_associado`, `nome_associado` | Beneficiário |
| `nom_solicitante` | Solicitante da internação |
| `prata.Uf`, `prata.cod_prestador` | UF e prestador (prata) |
| `AnoMes`, `ind_carater`, `Ind_sexo` | Período, caráter e sexo |

---

## 9. Cuidados e limitações

1. **Filtro de "internado hoje" está comentado** — sem ele a query retorna *todas* as
   internações (inclusive com alta), não só as ativas. Ativar
   `coalesce(...) IS NULL` para o propósito do nome da query.
2. **Join morto**: `ts_autorizacao_situacao` é LEFT JOINada mas nenhuma coluna é usada.
3. **Multiplicidade de linhas**: joins por `Num_pedido` (item, prata, contas, alta app)
   podem duplicar autorizações; o `DISTINCT` final mitiga, mas não elimina combinações
   distintas (ex.: mais de um `ind_tipo_alta` na mesma conta).
4. **Cast implícito**: `AltaApp.nrogspsolicitacao` (decimal) → `VARCHAR` para casar com
   `Num_pedido`; contas com GSP formatada (zeros à esquerda) podem não casar.
5. **Limite de diárias (`AA`)**: a lógica usa janela fixa de **30 dias** antes do vencimento
   — comportamento presumido, não regra formal.
6. **`Contas.ind_tipo_alta IN (...)`**: lista de 22 códigos hardcoded no JOIN; se o tipo de
   alta da conta não estiver na lista, a coluna `dat_alta_hospitalar` vem NULL.
7. **Custo**: sem limite de data (`AnoMes >= ...` comentado), varre `ts_autorizacao` inteira
   (206 tabelas `ts_*` não documentadas em `bronze\`).

---

## 10. Como usar numa demanda

1. Descomente o filtro `coalesce(Aut.data_alta, Contas.dat_alta_hospitalar,
   AltaApp.dtaalta, AA.data_limite_diarias) IS NULL` → lista **só internados ativos**.
2. Se a demanda é por período, descomente `(YEAR(...)*100+MONTH(...)) >= 202501`.
3. Para incluir/excluir psiquiatria ou hospital dia, ajuste os dois `nome_tratamento <>`.
4. Leia o resultado: `DtaAlta` NULL = ainda internado; `Nome_alta` indica alta sem
   dicionário; `data_hora_internacao` dá o tempo de internação (compare com `current_date`).

---

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — autorizações na prata (UF, prestador)
- `prata\ts_v1_autorizacao_itens.md` — itens de autorização
- `bronze\ts_ctm_nr_contas.md` — contas médicas TMS (`dat_alta_hospitalar`)
- `bronze\ts_ctm_nr.md` — remessas (contexto das contas)
- `prata\faturamento_consolidado.md` — visão faturada da internação (GSP 11)
