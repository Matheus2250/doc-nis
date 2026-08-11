# Query: Itens de Autorização para Serviços Específicos (AWS Autorizacao)

> Arquivo: `queries\Query's\AWS Autorizacao.txt`
> Uso: listar itens de pedidos de autorização (TMS) para um conjunto **fixo** de
> itens médicos, com dados do associado, prestador, tratamento e quantidades
> solicitadas/liberadas — base para levantamentos de demanda de procedimentos.

---

## 1. Objetivo

Extrai, de forma distinta, os itens (`ts_autorizacao_item`) de autorizações
(`ts_autorizacao`) cujo `item_medico` pertence a uma lista fixa de 19 códigos,
enriquecidos com:

- dados do associado (carteira `CIB`, `IDCliente` via D021/D030);
- prestador (nome fantasia, cidade, UF);
- contexto da autorização (`ts_v1_autorizacao`: grupo de tratamento, situação do
  pedido/sequência, caráter de atendimento, anexos de quimio/OPME).

O resultado permite responder:
- "Quantos pedidos/itens existem para cada um desses procedimentos?"
- "Qual o volume solicitado × liberado, por prestador e por mês?"
- "Onde (UF/cidade) estão os prestadores que mais solicitam?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs — pipeline de **1 SELECT DISTINCT** com 7 LEFT JOINs:

```
ts_autorizacao_item (Item) ──┬── ts_autorizacao (Aut)         ON num_pedido
                             ├── geap_d021 (D021)             ON num_associado
                             ├── geap_d030 (D030)             ON nroinscricao+seqcliente
                             ├── ts_v1_autorizacao (V1)       ON num_pedido
                             ├── geap_ps01_servico (PS01)     ON item_medico (join morto)
                             └── geap_d024_contratado (P)     ON cod_prestador
                                      │
                                      ▼
                          WHERE item_medico IN (19 códigos fixos)
                                      │
                                      ▼
                          SELECT DISTINCT (24 colunas)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao_item` | bronze | Itens dos pedidos (origem); `item_medico`, quantidades, datas | — |
| `ts_autorizacao` | bronze | Cabeçalho do pedido: `num_pedido`, `num_associado`, `ind_carater` | — |
| `geap_d021_carteira_cliente` | bronze | Ponte carteira (`NroCarteira`) → cliente (`nroinscricao`/`SeqCliente`) | — |
| `geap_d030_cliente` | bronze | Cadastro do cliente (para montar `IDCliente`) | — |
| `ts_v1_autorizacao` | prata | Contexto da autorização: grupo de tratamento, situações, caráter, anexos | — |
| `geap_ps01_servico` | bronze | LEFT JOIN por `item_medico` — **join morto** (nenhuma coluna usada) | — |
| `geap_d024_contratado` | bronze | Nome fantasia, cidade e UF do prestador | — |

> `ts_autorizacao`/`ts_autorizacao_item` (bronze) e `geap_d021`/`geap_d030`/
> `geap_ps01` não possuem documentação própria; descrição mínima acima.
> `ts_v1_autorizacao` tem doc em `prata\ts_v1_autorizacao.md`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Item × autorização | `ts_autorizacao_item.Num_pedido` → `ts_autorizacao.Num_pedido` |
| Autorização × cliente | `Aut.Num_associado` → `D021.NroCarteira` (ambos cast para VARCHAR) |
| D021 × D030 | `D021.nroinscricao` = `D030.nroinscricao` **e** `D021.SeqCliente` = `D030.SeqCliente` |
| Autorização × prata | `V1.num_pedido` = `Aut.num_pedido` |
| Prestador | `CAST(V1.cod_prestador AS INTEGER)` = `P.nrocontratado` |

---

## 5. Detalhamento (estágios)

1. **Origem**: `ts_autorizacao_item` — cada linha é um item de pedido.
2. **Enriquecimento** via 7 LEFT JOINs:
   - `Aut` traz o cabeçalho (carteira, caráter);
   - `D021`→`D030` montam o `IDCliente` (`nroinscricao-seqcliente`);
   - `V1` (prata) traz grupo de tratamento, situação do pedido/sequência, caráter,
     anexos de quimio/OPME;
   - `P` (D024) traz nome fantasia/cidade/UF do prestador;
   - `PS01` é LEFT JOINado mas **não tem nenhuma coluna selecionada** — não
     altera o resultado.
3. **Filtro**: `item_medico` na lista fixa de 19 códigos.
4. **Saída**: `SELECT DISTINCT` — remove pedidos repetidos por itens duplicados.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `item.item_medico in ('30101271','30101972','31002218','31002390','30301220','30401054','30401070','30501342','30501369','30602033','30602114','30602327','30602351','31009050','30301165','30301181','30907136','30907144','30907152')` | `WHERE` | **hardcoded** — lista fixa de 19 códigos de itens médicos; sem filtro de data ou contratado |

---

## 7. Regras de negócio

- `CIB` = `num_associado` + `'*'` (sufixo fixo da carteira).
- `IDCliente` = `nroinscricao` + `'-'` + `SeqCliente` (matrícula GEAP).
- `num_seq_pedido`, `qtd_solicitada` e `qtd_liberada` são **castados para INTEGER**
  (removem zeros à esquerda / parte decimal).
- `Ano_solicitacao`/`Mes_solicitacao` derivados de `dt_solicitacao`.
- Nenhuma coluna de quantidade é agregada (não há GROUP BY).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `num_pedido`, `num_seq_pedido` | Pedido e sequencial do item (inteiro) |
| `data_inclusao`, `dt_solicitacao`, `dt_autorizacao` | Datas do item/pedido |
| `Ano_solicitacao`, `Mes_solicitacao` | Período da solicitação |
| `CIB` | Carteira do associado (`num_associado*`) |
| `IDCliente` | Matrícula `nroinscricao-seqcliente` |
| `cod_prestador`, `nmefantasia`, `nrocidade`, `cidade`, `ufprestador` | Prestador e localização |
| `ind_carater` | Caráter do pedido (Eletivo/Urgência...) |
| `nom_grupo_tratamento`, `nom_situacao`, `nom_situacao_seq` | Grupo e situações (via V1) |
| `item_medico`, `nome_item` | Procedimento solicitado |
| `qtd_solicitada`, `qtd_liberada` | Quantidades (inteiro) |
| `nome_tratamento`, `carater_atendimento` | Tratamento e caráter (via V1) |
| `anexo_opme`, `anexo_quimio` | Flags de anexos (S/N) |

---

## 9. Cuidados e limitações

1. **Sem filtro de data** — varre o histórico completo de itens; adicionar
   `dt_solicitacao` no `WHERE` em demandas por período.
2. **`SELECT DISTINCT`** sem agregação: itens iguais em pedidos diferentes
   permanecem; a deduplicação é por linha completa.
3. **Join morto `PS01`** (`geap_ps01_servico`): não influencia o resultado;
   possivelmente era para validar/traduzir o `item_medico` (a prata `ts_v1_autorizacao`
   já traz o nome do item).
4. **Lista de 19 códigos hardcoded**: renovar/revisar a cada demanda — novos
   procedimentos exigem alteração manual da query.
5. **Joins por cast**: `num_associado` e `NroCarteira` são castados para VARCHAR
   (risco de `'0123'` ≠ `'123'` — máscara inconsistente); `cod_prestador` castado
   para INTEGER (falhas viram NULL e o prestador fica sem nome).
6. **Sem volume real conhecido** das tabelas `ts_autorizacao*`/`geap_d0*`/`geap_ps01`.

---

## 10. Como usar numa demanda

1. Ajuste a lista `item_medico IN (...)` para os códigos da demanda.
2. Se o período importar, adicione `AND Item.dt_solicitacao >= DATE 'AAAA-MM-DD'`.
3. Para totais, envolva a query em um SELECT com `COUNT(*)`/`SUM(qtd_liberada)`
   ou troque o `SELECT DISTINCT` por `GROUP BY` no nível desejado (prestador, UF, mês).
4. Leia o resultado: cada linha é um item autorizado; compare `qtd_solicitada` ×
   `qtd_liberada` para ver glosa/negação parcial.

---

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — contexto da autorização (grupo, situações, anexos)
- `bronze\geap_d024_contratado.md` — cadastro do prestador
- `prata\autorizacao.md` — visão geral do fluxo de autorização no SISGEAP
- `relações\cadastro.md` — junções de cadastro (D021/D030, carteira × cliente)
