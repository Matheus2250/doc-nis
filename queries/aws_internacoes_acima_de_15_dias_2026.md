# Query: Internações Acima de 15 Dias (2026, ativas e encerradas)

> Arquivo: `queries\Query's\AWS - INTERNAÇÕES ACIMA DE 15 DIAS 2026.txt`
> Uso: listar as internações com **mais de 15 dias de permanência** relacionadas a 2026 —
> bloco 1: internações iniciadas em 2026; bloco 2: internações iniciadas antes de 2026
> mas ainda em curso ou com alta em 2026 — com dados do beneficiário (endereço completo)
> e tipo de internação.

---

## 1. Objetivo

A query responde: "quais beneficiários estão (ou estiveram) internados por mais de
15 dias em 2026?" Para cada internação:

- identifica o pedido de autorização (`NUM_PEDIDO`), a UA e o CIB;
- traz dados completos do beneficiário (nome, idade, plano, tipo, **endereço de
  residência e do titular**);
- classifica o tipo de internação (`TIPO_INTERNACAO` via `ts_tipo_tratamento`);
- calcula `DATA_INTERNACAO`, `DATA_ALTA` (com fontes alternativas de alta) e
  `DIAS_INTERNADO` (dias corridos, usando `current_date` para quem ainda está internado).

Útil para auditoria de permanência hospitalar, acompanhamento de casos longos
(autorizações > 15 dias) e apoio a demandas de regulação.

---

## 2. Fluxo geral (CTEs)

Dois blocos `UNION ALL` com a mesma estrutura, diferenciando apenas o recorte temporal:

```
BLOCO 1 — início em 2026 (YM >= 202601):
BLOCO 2 — início < 2026 E (alta >= 2026-01-01 OU sem alta):

bronze.ts_autorizacao Aut
   ├─ LEFT ts_autorizacao_item Item          (Num_pedido) — filtros de item
   ├─ LEFT ts_autorizacao_situacao Sit       (Cod_situacao — MORT0)
   ├─ LEFT ts_tipo_tratamento Trat           (cod_tratamento) — ind_internado, tipo
   ├─ INNER ts_ctm_nr_contas Contas          (Num_pedido + ind_tipo_alta IN 22 códigos)
   ├─ LEFT prata.faturamento_consolidado F   (GSP = cod_ts_conta + 6000000000 — MORT0)
   ├─ LEFT ts_tipo_alta Alta                 (cod_tipo_alta = ind_tipo_alta — MORT0)
   ├─ LEFT geap_rt002_auditoria_internacao_direta AltaApp (num_pedido = nrogspsolicitacao)
   ├─ LEFT ts_tipo_alta Alta2                (AltaApp.nrotipomotivoaltamedica — MORT0)
   └─ LEFT prata.beneficiario B              (num_associado) — endereço completo
        ▼
WHERE Item.ind_situacao = 'A' AND Item.num_seq_pedido = 1
  AND data_internacao IS NOT NULL AND Trat.ind_internado = 'S'
  AND YM >= 202601 (bloco 1) / < 202601 + alta em 2026 (bloco 2)
  AND Trat.cod_tipo_regime <> 3
  AND DIAS_INTERNADO >= 15
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Pedidos de autorização (datas de internação/alta, CIB) | — |
| `ts_autorizacao_item` | bronze | Itens do pedido (filtro de item ativo/1º item) | — |
| `ts_autorizacao_situacao` | bronze | **Join morto** — nenhuma coluna usada | — |
| `ts_tipo_tratamento` | bronze | Tipo de tratamento (`ind_internado`, `cod_tipo_regime`, nome) | — |
| `ts_ctm_nr_contas` | bronze | Contas médicas TMS (INNER com filtro de `ind_tipo_alta`; fonte de `dat_alta_hospitalar`) | 21.167.447 |
| `geap_rt002_auditoria_internacao_direta` | bronze | Alta registrada na auditoria de internação direta (`dtaalta`) | — |
| `ts_tipo_alta` | bronze | **Joins mortos** (Alta, Alta2) — nenhuma coluna usada | — |
| `faturamento_consolidado` | prata | **Join morto** — GSP do SISGEAP não usada em nenhuma coluna | ~226M |
| `beneficiario` | prata | Dados do beneficiário (nome, plano, endereço, idade) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Autorização × item | `Aut.num_pedido = Item.Num_pedido` |
| Autorização × tratamento | `Aut.cod_tratamento = Trat.cod_tratamento` |
| Autorização × conta TMS | `Aut.Num_pedido = Contas.Num_pedido` **+** `Contas.ind_tipo_alta IN (14, 41, 63, 64, 72, 12, 16, 42, 43, 65, 66, 74, 11, 32, 62, 67, 15, 19, 51, 61, 77, 81)` (INNER) |
| Autorização × alta app | `Aut.num_pedido = CAST(AltaApp.nrogspsolicitacao AS varchar)` |
| Autorização × beneficiário | `Aut.num_associado = B.num_associado` |
| GSP (morto) | `CAST(F.nrogsp AS DOUBLE) = (Contas.cod_ts_conta + 6000000000)` |

---

## 5. Detalhamento (estágios)

### Bloco 1 — internações iniciadas em 2026
- Filtro: `(YEAR(Aut.data_internacao)*100 + MONTH(Aut.data_internacao)) >= 202601`.
- `DATA_ALTA = COALESCE(Aut.data_alta, Contas.dat_alta_hospitalar, AltaApp.dtaalta)` (sem `current_date` na coluna).
- `DIAS_INTERNADO` inclui `current_date` no `COALESCE` interno — internados ainda ativos contam até hoje.

### Bloco 2 — iniciadas antes de 2026, ainda relevantes em 2026
- Filtro: `(YEAR*100+MONTH) < 202601` **e** (`alta >= 2026-01-01` **ou** alta `NULL`).
- Mesma estrutura de colunas/junções do bloco 1 (difere apenas na condição temporal e no `COALESCE` da `DATA_ALTA`, que não inclui `current_date` na coluna de exibição).

### Filtros comuns
- `Item.ind_situacao = 'A'` e `Item.num_seq_pedido = 1` (item ativo, 1º item do pedido);
- `Aut.data_internacao IS NOT NULL`;
- `Trat.ind_internado = 'S'` (tratamento do tipo internação);
- `Trat.cod_tipo_regime <> 3` (exclui um regime de internação específico);
- `DIAS_INTERNADO >= 15` (permanência mínima);
- `INNER JOIN` com `ts_ctm_nr_contas` limitado a 22 códigos de `ind_tipo_alta`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `Item.ind_situacao = 'A'` e `Item.num_seq_pedido = 1` | WHERE (ambos os blocos) | hardcoded |
| `Trat.ind_internado = 'S'` e `Trat.cod_tipo_regime <> 3` | WHERE | hardcoded — tipo de tratamento/regime |
| `(YEAR(data_internacao)*100 + MONTH(...)) >= 202601` | Bloco 1 | **hardcoded** — início em 2026 (atualizar para 2027+ nas próximas demandas) |
| `(YEAR(...)*100 + MONTH(...)) < 202601` + alta ≥ 2026-01-01 ou NULL | Bloco 2 | **hardcoded** — continuidade de 2025 para 2026 |
| `Contas.ind_tipo_alta IN (14, 41, 63, 64, 72, 12, 16, 42, 43, 65, 66, 74, 11, 32, 62, 67, 15, 19, 51, 61, 77, 81)` | INNER JOIN (ambos) | hardcoded — 22 tipos de alta considerados |
| `DIAS_INTERNADO >= 15` | WHERE | hardcoded — permanência mínima |
| `--AND Aut.NUM_PEDIDO = '8100776'` | comentado | teste de caso único |
| `--LEFT JOIN prata.ts_v1_autorizacao` | comentado | join desativado (normalização da autorização) |

---

## 7. Regras de negócio

- **Alta com 3 fontes**: `Aut.data_alta` → `Contas.dat_alta_hospitalar` → `AltaApp.dtaalta` (primeira preenchida vence).
- **Internados ativos**: como `current_date` entra no cálculo, `DIAS_INTERNADO` cresce a cada dia — a lista muda ao longo do tempo.
- **Bloco 2** captura internações antigas que **transpassam** para 2026 (alta em 2026 ou sem alta).
- `UNION ALL` (não `UNION`) — não há deduplicação entre blocos; um pedido não pode estar nos dois (as janelas de `data_internacao` são disjuntas), mas valide se houver linhas repetidas.
- Endereço do **titular** (campos `*titular`) é exposto junto com o do beneficiário — útil para localização em ações presenciais.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NUM_PEDIDO` | Pedido de autorização da internação |
| `UA` (`ua_proprietaria`), `CIB` (`num_associado`) | Unidade e carteira do beneficiário |
| `BENEFICIARIO`, `IDADE`, `PLANO`, `TIPO_BENEFICIARIO` | Perfil do beneficiário |
| `LOGRADOURO`, `NUMERO`, `BAIRRO`, `COMPLEMENTO`, `CIDADE`, `UF` | Endereço de residência |
| `LOGRADOURO_TITULAR`, `NUMERO_TITULAR`, `BAIRRO_TITULAR`, `COMPLEMENTO_TITULAR`, `CIDADE_TITULAR`, `UF_TITULAR` | Endereço do titular |
| `TIPO_INTERNACAO` (`nome_tratamento`) | Tipo de internação |
| `DATA_INTERNACAO`, `DATA_ALTA` | Datas (alta vinda de 3 fontes) |
| `DIAS_INTERNADO` | Dias corridos de permanência (≥ 15; usa `current_date` se sem alta) |

---

## 9. Cuidados e limitações

1. **Joins mortos**: `Sit` (situação), `Alta`, `Alta2`, `F` (faturamento/GSP) — nenhuma coluna é usada; removê-los reduz custo (o `F` varre 226M linhas sem efeito).
2. **`INNER JOIN` com `ts_ctm_nr_contas`**: pedidos **sem conta TMS** ou com `ind_tipo_alta` fora dos 22 códigos são **excluídos** — a lista não é o universo completo de internações.
3. **`current_date` no cálculo**: o `DIAS_INTERNADO` de quem ainda não teve alta cresce diariamente; os blocos mudam conforme a data de execução.
4. **Recorte 2026 hardcoded** em 2 lugares (blocos 1 e 2) — atualizar os dois para o ano seguinte.
5. **Filtros temporais não-sargáveis** (`YEAR*100+MONTH`, `DATE_DIFF >= 15`) — avaliar custo em varreduras grandes de `ts_autorizacao`/`ts_ctm_nr_contas`.
6. **`AltaApp` por CAST**: `CAST(AltaApp.nrogspsolicitacao AS varchar) = Aut.num_pedido` — pode gerar múltiplas linhas por pedido (DISTINCT mitiga).
7. `ind_tipo_alta` é referenciado **sem qualificação** no join com `Alta` (join morto) — inofensivo, mas frágil.
8. **Beneficiário LEFT**: pedidos sem match em `prata.beneficiario` ficam com nome/endereço NULL.

---

## 10. Como usar numa demanda

1. Rode como está para a lista atual de internações ≥ 15 dias relacionadas a 2026.
2. Para outra janela: ajuste `>= 202601`/`< 202601` e a condição de alta do bloco 2 nos dois blocos.
3. Leia o resultado:
   - `DIAS_INTERNADO` ordenado desc → casos mais longos (prioridade de regulação);
   - `DATA_ALTA IS NULL` → internações **ainda ativas**;
   - `TIPO_INTERNACAO`/`PLANO` para segmentar;
   - endereço (próprio e do titular) para ações de localização.
4. Para testar um caso: descomente `AND Aut.NUM_PEDIDO = '...'` no bloco desejado.
5. Para reduzir custo, remova os 4 joins mortos (§9.1) — o resultado não muda.

---

## 11. Referências relacionadas

- `bronze\ts_ctm_nr_contas.md` — contas TMS (fonte de `dat_alta_hospitalar` e do offset `+6000000000`)
- `prata\faturamento_consolidado.md` — tabela do join morto (GSP) — referência da ponte TMS×SISGEAP
- `prata\beneficiario.md` — estrutura da tabela de beneficiários (endereço, plano)
- `relações\cadastro.md` — contexto de beneficiários/carteira
