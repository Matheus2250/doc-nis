# Query: Tabela OPME — consolidação SISGEAP (leilões) × Inpart (cotações)

> Arquivo: `queries\Query's\Tabela_OPME.txt`
> Uso: montar uma base única de **pedidos/cotações de OPME** comparando o mundo
> **SISGEAP** (leilões `geap_co0xx` + autorizações `ts_autorizacao`) e o mundo
> **Inpart** (cotações da plataforma), com dados de beneficiário, fornecedor,
> produto, valores e situação, marcados pela coluna `Fonte`.

---

## 1. Objetivo

A query consolida duas origens de OPME numa mesma estrutura de 24 colunas,
permitindo análise conjunta (e detecção de lacunas entre os mundos):

| Fonte | Origem | O que representa |
|---|---|---|
| `'SISGEAP'` | `geap_co001_leilao` (leilões/registo de preço) + `ts_autorizacao*` | Pedido de OPME registrado no SISGEAP (modalidade do leilão, situação, valores de lance) |
| `'Inpart'` | `inpart_vw_geap_cotacao*` (cotações) | Cotação/pedido de OPME na plataforma Inpart (valores negociados, status) |

O resultado permite responder, por exemplo:

- "Quantos pedidos de OPME por modalidade (Reverso, Registro Preço, OPME, Odonto) e situação?"
- "O pedido X (senha convenio) existe nos dois mundos? Em qual deles foi autorizado?"
- "Qual o valor negociado vs valor de lance, por distribuidor/UF?"
- "Quais cotações Inpart ainda estão 'Em andamento' a partir de 2025-12?"

---

## 2. Fluxo geral (CTEs)

```
geap_co001_leilao ──► S ──► SISGEAP (junta ts_autorizacao_sequencia/item,
   (+co003/co005/co007/co051/d024)      beneficiario, d024) ──┐
                                                              ├─► SELECT (Fonte 'SISGEAP')
inpart_vw_geap_hospital ─► HOSPITAL ──────────────────────┐   │
inpart_vw_geap_medico ──► MED → MEDICO (1º por cdexterno) ─┤   │
inpart_vw_geap_cotacao ─► COTACAO → COTACAO_1 (ordem=1) ───┤   │
inpart_vw_geap_cotacao_item ─► ITEM (ordem=1) ─────────────┴─► COTACAO_FINAL ─► SELECT (Fonte 'Inpart')
                                                                      │
                                     UNION ALL (24 colunas alinhadas)  ▼
                              BASE OPME (AnoMes, datas, senha, produto, valores, Fonte)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_co001_leilao` | bronze | Leilões de OPME (cabeçalho: modalidade, situação, datas) | — |
| `geap_co003_leilao_item` | bronze | Itens do leilão: produto, valores, qtd, fornecedor, ANVISA | — |
| `geap_co005_cotacao_registro_preco` | bronze | Nome do procedimento do registro de preço (`NmeProcedimento`) | — |
| `geap_co007_cotacao_item` | bronze | **Join morto** (LEFT JOIN sem coluna usada) | — |
| `geap_co051_situacao_leilao` | bronze | Dicionário de situação do leilão (`DescSituacao`) | — |
| `geap_d024_contratado` | bronze | Nome/UF do fornecedor (joiado 2×: em `S` e em `SISGEAP`) | — |
| `ts_autorizacao_sequencia` | bronze | Sequências de autorização: ponte `num_pedido`+`num_seq_pedido` | — |
| `ts_autorizacao_item` | bronze | Item principal da autorização (`ind_principal = 'S'` → `nome_item`) | — |
| `ts_autorizacao` | bronze | Pedido de autorização (lado Inpart: `NUM_pedido` = senha) | — |
| `beneficiario` | prata | Dados do beneficiário (plano, UF residência, inscrição/seq) | — |
| `inpart_vw_geap_hospital` | bronze | Hospital/cliente da cotação (`cdexterno` = nrocontratado) | — |
| `inpart_vw_geap_medico` | bronze | Médico solicitante (1º por `cdexterno`) | — |
| `inpart_vw_geap_cotacao` | bronze | Cotações (cabeçalho) | — |
| `inpart_vw_geap_cotacao_historico` | bronze | Histórico da cotação (autorização, encerramento) | — |
| `inpart_vw_geap_cotacao_item` | bronze | Itens da cotação (valores negociados, qtd) | — |
| `inpart_vw_geap_item` | bronze | Catálogo de itens Inpart (fornece `cdexterno2` → `NroServico`) | — |
| `inpart_vw_geap_distribuidor` | bronze | Distribuidor/fornecedor (nome, razão social) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Leilão × item | `C3.NroLeilao = C1.NroLeilao` |
| Leilão × situação | `C8.NroSituacao = C1.NroSituacao` |
| Fornecedor | `D024.NroContratado = CAST(C3.NroFornecedor AS INT)` |
| Pedido derivado | `NumeroPedido = nrogsptrue sem os 3 últimos dígitos`; `sequencia = últimos 3 dígitos` (TRY_CAST) |
| Senha convênio | `SenhaConvenio = CONCAT(NumeroPedido, '-', sequencia)` |
| Autorização SISGEAP | `ts_autorizacao_sequencia.num_pedido = NumeroPedido` e `num_seq_pedido = sequencia`; item com `ind_principal = 'S'` |
| Beneficiário | `CAST(nrocartao AS VARCHAR) = num_associado` |
| Cotação × histórico | `chavecotacao = CONCAT(idcotacao, '-', idcliente, '-', idseguradora)` |
| Autorização Inpart | `ts_autorizacao.NUM_pedido = split_part(senhaconvenio, '-', 1)` |
| Catálogo item | `I.cdprodutofabricante + iddistribuidor + idfabricante` no `inpart_vw_geap_item` (rn=1) |

---

## 5. CTE a CTE

### `S` — leilões SISGEAP
- `geap_co001_leilao C1` com LEFT JOINs: `co003` (itens), `co005` (registro de preço),
  `co007` (**não usado — join morto**), `co051` (situação) e `d024` (fornecedor).
- Deriva: `Modalidade` (0 Reverso, 1 Registro Preço, 2 OPME, 3 QTO, 4 Odonto),
  `SitTratamento` (1 Início / 2 Continuidade / 3 Mudança),
  `VlrUnitarioDescontado = VlrLance − COALESCE(VlrDesconto,0)`,
  `VlrLanceTotal` recalculado = `VlrLanceTotal − (VlrDesconto × QtdAutorizada)`,
  `NumeroPedido` e `sequencia` a partir de `nrogsptrue`.

### `SISGEAP` — enriquecimento do lado SISGEAP
- Parte do CTE `S` e junta: `ts_autorizacao_sequencia` (senha), `ts_autorizacao_item`
  (`ind_principal = 'S'` → `Procedimento_Principal = nome_item`), `prata.beneficiario`
  (fornece `nroinscricao`, `seqcliente`, `nmeplano`, `ufresidencia`) e `geap_d024_contratado`
  (nome/UF do contratado — redundante com o join do CTE `S`).
- `SenhaConvenio` = `CONCAT(NumeroPedido,'-',sequencia)`; `chavepedido` = `Nroleilao`;
  `Fonte = 'SISGEAP'`.

### `HOSPITAL`
- `inpart_vw_geap_hospital` + `d024` por `cdexterno`; adiciona `uf_extenso`
  (UF abreviada → nome por extenso, ELSE `'UF não identificada'`) e `nmecontratado`.

### `MED` / `MEDICO`
- `inpart_vw_geap_medico` com `CONCAT(crm,'-',uf)` e `row_number()` por `cdexterno`;
  `MEDICO` mantém só `ordem = 1` (1 médico por cliente).

### `COTACAO`
- `inpart_vw_geap_cotacao C` + `inpart_vw_geap_cotacao_historico hc` por `chavecotacao`
  (com `senhaconvenio <> '(duplicado)'`).
- `DtaAutorizacao` derivada do histórico: quando `dsobservacao = 'Encerramento cotação'`
  ou `cdacao = 411`.
- `Ordem` = `row_number()` por `senhaconvenio` ordenando por `dataultimaalteracao DESC`.

### `COTACAO_1`
- Só `Ordem = 1` e `senhaconvenio IS NOT NULL`; `Status_Final` =
  `'Encerrada'` (Encerrada/Cancelada/Cotação Finalizada/Sem Continuidade) ou `'Em andamento'`.
- **Filtro inócuo**: `(Senhaconvenio <> '7927336-1' OR chavecotacao <> '1-49976-2262'
  OR chavecotacao <> '8-50728-2262')` é sempre verdadeiro (as duas comparações de
  `chavecotacao` são mutuamente exclusivas) — provável intenção de excluir 2 cotações
  com `AND`.

### `ITEM`
- `inpart_vw_geap_cotacao_item` com `row_number()` por `chavecotacao + cdprodutofabricante`
  ordenando por `dataultimaalteracao DESC` (última versão do item).

### `COTACAO_FINAL`
- `ITEM` juntado a `COTACAO_1` (chavecotacao), `HOSPITAL` (idcliente), `MEDICO`
  (idmedico), `inpart_vw_geap_item` (catálogo, `rn = 1` → fornece `cdexterno2` como
  `NroServico` e `cdanvisa`) e `inpart_vw_geap_distribuidor` (nome/razão social).
- Contém filtro **comentado** de teste: `WHERE C.senhaconvenio = '9130860-1'`.

### `SELECT` final — `UNION ALL`
- **Ramo 1 (Fonte `'SISGEAP'`)**: 24 colunas vindas do CTE `SISGEAP`.
- **Ramo 2 (Fonte `'Inpart'`)**: 24 colunas do `COTACAO_FINAL`, com:
  - `DtaAutorizacao = COALESCE(C.DtaAutorizacao, T.dthist)` (subconsulta `T` = histórico
    de encerramento/`cdacao=411`);
  - `NroCartao = A.Num_associado` (via `ts_autorizacao` por `split_part(senhaconvenio,'-',1)`);
  - beneficiário `B` via `A.num_associado` (inscrição, seq, plano, UF residência);
  - `vlrlance = Valornegociado`; `VlrLanceTotal = QtdAutorizada × Valornegociado`;
  - `NroItem = NULL`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `YEAR(C1.DtaSolicitacao) >= 2023` | CTE `S` | **hardcoded** — leilões desde 2023 |
| `C1.NroModalidade IN (0,1,2,4)` | CTE `S` | exclui modalidade 3 (QTO) |
| `(YEAR(dtacotacao)*100+MONTH(dtacotacao)) >= 202512` | CTE `COTACAO_1` | **hardcoded** — cotações só a partir de 2025-12 |
| `senhaconvenio <> '(duplicado)'` | `COTACAO` e subconsulta `T` | exclusão de duplicados de histórico |
| `WHERE C.senhaconvenio = '9130860-1'` | CTE `COTACAO_FINAL` | **comentado** — filtro de teste p/ pedido específico |
| `(Senhaconvenio <> '7927336-1' OR ...)` | CTE `COTACAO_1` | **inócuo** (sempre verdadeiro) — ver §7 |

---

## 7. Regras de negócio

- **Modalidade** (CASE de `NroModalidade`): 0 `'Reverso'`, 1 `'Registro Preço'`,
  2 `'OPME'`, 3 `'QTO'`, 4 `'Odonto'`.
- **SitTratamento** (CASE de `NroSitTratamento`): 1 `'Inicio de tratamento'`,
  2 `'Continuidade de tratamento'`, 3 `'Mudança de tratamento'`.
- **Valores**: `VlrUnitarioDescontado = VlrLance − COALESCE(VlrDesconto,0)`;
  `VlrLanceTotal` recalculado no CTE `S` = `VlrLanceTotal − (VlrDesconto × QtdAutorizada)`;
  no lado Inpart, `VlrLanceTotal = QtdAutorizada × Valornegociado`.
- **`NumeroPedido`/`sequencia`**: derivados de `nrogsptrue`
  (corta os 3 últimos dígitos; `nrogsptrue = 0` → `'0'`); `SenhaConvenio = "pedido-sequencia"`.
- **`Status_Final`** (Inpart): `'Encerrada'` para Situacao em
  `('Encerrada','Cancelada','Cotação Finalizada','Sem Continuidade')`; senão `'Em andamento'`.
- **Deduplicações por `row_number()`**: médico (1º por `cdexterno`), cotação
  (última alteração por `senhaconvenio`), item de cotação (última alteração por
  `chavecotacao+produto`), catálogo (`rn=1`).
- **`uf_extenso`**: CASE de UF abreviada → nome por extenso (27 UFs), ELSE `'UF não identificada'`.
- **`Fonte`**: `'SISGEAP'` ou `'Inpart'` — identifica a origem de cada linha.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `AnoMes` | Competência do pedido (`YYYYMM`) |
| `DtaInicio`, `DtaAutorizacao` | Data da solicitação e da autorização (Inpart: `COALESCE(C.DtaAutorizacao, T.dthist)`) |
| `ChaveCotacao` | `Nroleilao` (SISGEAP) / `chavecotacao` (Inpart) |
| `SenhaConvenio` | Senha `pedido-sequencia` — elo entre os dois mundos |
| `Situacao` | Descrição da situação (leilão ou cotação) |
| `nrocartao`, `Nroinscricao`, `seqcliente`, `nmeplano`, `UF_Beneficiario` | Dados do beneficiário |
| `Nrocontratado`, `nmecontratado`, `UF_Contratado` | Fornecedor/prestador |
| `Nroservico`, `nroregistroanvisa`, `DesProduto`, `NroItem` | Produto/OPME (lado Inpart: `cdexterno2`, `cdanvisa`, `dsprodutofabricante`) |
| `vlrlance`, `VlrLanceTotal`, `Qtd_Solicitada`, `QtdAutorizada` | Valores e quantidades |
| `Procedimento_Principal` | `nome_item` (SISGEAP) / `procedimentos` (Inpart) |
| `Fonte` | `'SISGEAP'` ou `'Inpart'` |

---

## 9. Cuidados e limitações

1. **Join morto `geap_co007_cotacao_item`** no CTE `S` — não altera o resultado.
2. **Filtro inócuo no `COTACAO_1`**: a condição com `OR` de `chavecotacao <>`
   nunca exclui linhas; se a intenção era excluir as cotações `1-49976-2262` e
   `8-50728-2262`, trocar por `AND` com `chavecotacao NOT IN (...)`.
3. **Janelas assimétricas**: leilões desde 2023, cotações só `>= 202512` — a comparação
   entre os mundos é válida apenas para o período comum.
4. **`D024` joiado duas vezes** (em `S` e novamente em `SISGEAP`) — redundância
   inofensiva, mas fontes divergentes de nome/UF podem coexistir.
5. **`nrogsptrue = 0`** → `NumeroPedido = '0'` e `sequencia = NULL` (TRY_CAST) →
   `SenhaConvenio = '0-'`; conferir ao cruzar com autorizações.
6. **`NroServico` não é a mesma semântica nos dois mundos**: lado SISGEAP = `NroProduto`
   do leilão; lado Inpart = `cdexterno2` do catálogo Inpart — comparar apenas como referência.
7. **Casts em massa** (`CAST(... AS VARCHAR/DOUBLE)`) — perda de tipo na saída
   (datas e valores viram texto/float); tratar na leitura.
8. **Custo**: varre leilões desde 2023 + histórico de cotações Inpart inteiro;
   o filtro de `senhaconvenio` está comentado e deve ser ativado em demandas pontuais.
9. `Ordem`/`rn` por `senhaconvenio` sem `(duplicado)` no item/histórico podem gerar
   linhas a mais — a exclusão só vale para o histórico.

---

## 10. Como usar numa demanda

1. Para um pedido específico: descomente `WHERE C.senhaconvenio = '9130860-1'`
   (ou filtre `SenhaConvenio` externamente) e compare as duas linhas de `Fonte`.
2. Para análises de carteira OPME: filtre `Fonte`, `Modalidade`/`Situacao` e some
   `vlrlance`/`VlrLanceTotal`.
3. Ajuste as janelas de data (`YEAR(DtaSolicitacao) >= ...` e `>= 202512`) ao período
   da demanda — mantendo as duas pontas coerentes.
4. Confira lacunas: pedidos só em `'SISGEAP'` ou só em `'Inpart'` indicam ausência
   de registro no outro sistema.
5. Considere corrigir o filtro inócuo do `COTACAO_1` antes de rodar análises de status.

---

## 11. Referências relacionadas

- `relações\autorizacao_opme.md` — junções de autorização/OPME (senha, ts_autorizacao)
- `relações\inpart.md` — modelo Inpart (chavecotacao/chavepedido)
- `bronze\inpart\inpart_vw_geap_cotacao.md`, `inpart_vw_geap_cotacao_historico.md`,
  `inpart_vw_geap_cotacao_item.md`, `inpart_vw_geap_item.md`, `inpart_vw_geap_hospital.md`,
  `inpart_vw_geap_medico.md`, `inpart_vw_geap_distribuidor.md`
- `prata\opme.md`, `prata\opme_pedido.md` — modelos prata de OPME
- `prata\faturamento_opme_sisgeap.md`, `prata\faturamento_opme_ppe.md` — faturamento OPME
- `prata\beneficiario.md` — dados do beneficiário usados nos dois ramos
- `bronze\geap_d024_contratado.md` — cadastro do contratado/fornecedor
