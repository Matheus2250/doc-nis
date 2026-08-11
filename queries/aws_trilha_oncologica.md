# Query: Trilha Oncológica

> Arquivo: `queries\Query's\AWS - Trilha oncologica.txt`
> Uso: classificar solicitações de autorização de itens médicos em **trilhas
> diagnósticas oncológicas** (Colorretal, Mama, Próstata, Pulmão, Colo do Útero)
> a partir da lista de procedimentos solicitados.

---

## 1. Objetivo

Pega a mesma base da query `aws_autorizacao` (itens de autorização + contexto
via prata) e adiciona a classificação `Trilha_Diagnostica` por um **CASE sobre o
`item_medico`**, agrupando os códigos de procedimento em cinco trilhas de câncer.

O resultado permite responder:
- "Quantas solicitações de cada trilha oncológica por período?"
- "Qual o perfil (idade/sexo via D030, prestador, caráter) das solicitações de
  cada trilha?"
- "Onde (UF/cidade do prestador) concentram-se os tratamentos?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs — 1 `SELECT DISTINCT` com 5 LEFT JOINs:

```
ts_autorizacao_item (Item) ──┬── ts_autorizacao (Aut)         ON num_pedido
                             ├── geap_d021 (D021)             ON num_associado
                             ├── geap_d030 (D030)             ON nroinscricao+seqcliente (sexo p/ Próstata)
                             ├── ts_v1_autorizacao (V1)       ON num_pedido
                             └── (geap_ps01_servico)          comentado
                                      │
                                      ▼
        WHERE dt_solicitacao >= 2024-01-01
              AND item_medico IN (códigos das 5 trilhas)
                                      │
                                      ▼
        CASE → Trilha_Diagnostica (Colorretal | Mama | Próstata | Pulmão | Colo do Útero | '')
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao_item` | bronze | Itens dos pedidos (origem) | — |
| `ts_autorizacao` | bronze | Cabeçalho do pedido (carteira, caráter) | — |
| `geap_d021_carteira_cliente` | bronze | Ponte carteira → cliente | — |
| `geap_d030_cliente` | bronze | Cadastro do cliente (usa `sglsexo` na trilha Próstata) | — |
| `ts_v1_autorizacao` | prata | Contexto: grupo de tratamento, situações, caráter | — |
| `geap_ps01_servico` | bronze | Join **comentado** (desativado) | — |

> `ts_autorizacao`/`ts_autorizacao_item`/`geap_d021`/`geap_d030`/`geap_ps01` sem
> documentação própria; descrição mínima acima. `ts_v1_autorizacao`: `prata\ts_v1_autorizacao.md`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Item × autorização | `Item.Num_pedido` → `Aut.Num_pedido` |
| Autorização × cliente | `Aut.Num_associado` → `D021.NroCarteira` (cast VARCHAR) |
| D021 × D030 | `nroinscricao` + `SeqCliente` |
| Autorização × prata | `V1.num_pedido` = `Aut.num_pedido` |

---

## 5. Detalhamento (estágios)

1. **Origem**: `ts_autorizacao_item` (Item).
2. **Joins**: `Aut` (cabeçalho), `D021`/`D030` (cliente — `sglsexo` usado na
   trilha Próstata), `V1` (prata). O join com `geap_ps01_servico` está
   **comentado**.
3. **Filtros**:
   - `DATE(Item.dt_solicitacao) >= DATE '2024-01-01'`;
   - `item_medico IN (...)` — união de todos os códigos das 5 trilhas (~155 códigos).
4. **Classificação**: CASE `Trilha_Diagnostica` com prioridade fixa
   (Colorretal → Mama → Próstata → Pulmão → Colo do Útero → `''`).
5. **Saída**: `SELECT DISTINCT`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `DATE(Item.dt_solicitacao) >= DATE '2024-01-01'` | `WHERE` | **hardcoded** — janela de solicitação; ajustar por demanda |
| `Item.item_medico in ('31003010', ..., '31303161')` | `WHERE` | **hardcoded** — ~155 códigos = união das listas do CASE; adicionar/remover códigos nas duas pontas (CASE e WHERE) |
| `D030.sglsexo = 'M'` | CASE Próstata | **hardcoded** — restrição de sexo na trilha Próstata |

---

## 7. Regras de negócio

- **Trilha_Diagnostica** (por prioridade do CASE):
  - `Colorretal`: 55 códigos (ex.: `31003010`, `31003346`, `98430475`);
  - `Mama`: 26 códigos (ex.: `30602017`, `40808190`);
  - `Próstata`: 7 códigos (`30914078`, `30914140`, `31201016`, `31201032`,
    `31201040`, `31201113`, `31201148`) **somente se `D030.sglsexo = 'M'`** — fora
    disso cai no `ELSE ''`;
  - `Pulmão`: 43 códigos (ex.: `30601134`, `30801044`, `98300059`);
  - `Colo do Útero`: 9 códigos (`31303021`, `31303102`, `31303110`, `31303129`,
    `31303218`, `31303226`, `31303234`, `31303153`, `31303161`);
  - senão: `''` (vazio).
- **Código morto/comentado**: colunas de tabelas `tm`, `s`, `i` (`dt_hora_cancelamento`,
  `dt_hora_negativa`, `data_autorizacao_seq`, `ind_quimio`, `ind_radio`, `ind_opme`,
  `cod_grupo_estatistico`, `tipo_item`, `nome_item` com TRANSLATE) não participam
  do resultado — evolução futura (datas de cancelamento/negativa e flags de modalidade).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `num_pedido`, `num_seq_pedido` | Pedido e sequencial do item |
| `data_inclusao`, `dt_solicitacao`, `dt_autorizacao` | Datas |
| `num_associado`, `IDCliente` | Carteira e matrícula (`nroinscricao-seqcliente`) |
| `cod_prestador`, `ind_carater` | Prestador e caráter |
| `nom_grupo_tratamento`, `nom_situacao`, `nom_situacao_seq` | Grupo e situações |
| `item_medico`, `nome_item` | Procedimento |
| `Trilha_Diagnostica` | Classificação oncológica (CASE) |
| `nome_tratamento`, `carater_atendimento` | Tratamento e caráter |

---

## 9. Cuidados e limitações

1. **CASE e WHERE precisam andar juntos**: se um código for adicionado ao CASE
   mas não ao `WHERE` (ou vice-versa), a classificação fica incompleta ou linhas
   vazias (`''`) aparecem — manter as duas listas sincronizadas.
2. **Próstata × sexo**: código de próstata solicitado para beneficiária do sexo
   feminino (ou sexo NULL) cai no `ELSE ''` e conta como "sem trilha".
3. **Sem data de autorização filtrada**: o filtro é sobre `dt_solicitacao`;
   autorizações de procedimentos antigos solicitados antes de 2024 ficam de fora.
4. **Join `geap_ps01_servico` comentado** e colunas `tm/s/i` comentadas: código
   morto — não influenciam o resultado.
5. **`SELECT DISTINCT` sem agregação**: para contagens, agregar por
   `Trilha_Diagnostica`/período em consulta externa.
6. **Sem volume real conhecido** das tabelas de origem.

---

## 10. Como usar numa demanda

1. Substitua a data `'2024-01-01'` pela janela da demanda.
2. Para incluir nova trilha: adicione um `WHEN item_medico IN (...)` ao CASE e os
   mesmos códigos no `WHERE`.
3. Leia o resultado: agrupe por `Trilha_Diagnostica` + `Ano/Mes` (derivar de
   `dt_solicitacao` na consulta externa) para contar solicitações por trilha.
4. Compare com `aws_autorizacao` (mesma base, sem classificação) quando precisar
   da lista completa de códigos sem trilha.

---

## 11. Referências relacionadas

- `queries\aws_autorizacao.md` — mesma base de origem, sem a classificação por trilha
- `prata\ts_v1_autorizacao.md` — contexto da autorização
- `bronze\geap_d024_contratado.md` — cadastro do prestador
- `relações\cadastro.md` — junções de cadastro (D021/D030)
