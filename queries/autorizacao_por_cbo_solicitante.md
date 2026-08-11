# Query: Autorização por CBO do Solicitante (Especialidade)

> Arquivo: `queries\Query's\Autorização por CBO Solicitante.txt`
> Uso: listar autorizações TMS de **consulta eletiva e consulta SP/SADT** com a
> especialidade do solicitante derivada do CBO, dados do pedido/item e do
> prestador (contratado).

---

## 1. Objetivo

A query cruza pedidos de autorização da TMS (`ts_autorizacao`) com seus itens
(`ts_autorizacao_item`) e o prestador (via `ts_v1_autorizacao` → `geap_d024_contratado`)
para:

- Listar autorizações de `CONSULTA ELETIVA` e `CONSULTA SP/SADT`.
- Traduzir `cod_cbo_solicitante` em **Especialidade** (CASE com ~30 CBOs).
- Expor quantidades solicitadas × liberadas por item, caráter, tratamento,
  datas de solicitação/autorização/internação e dados do prestador.

Permite responder: "quantas autorizações de consulta foram solicitadas por
especialidade/prestador? Quais CBOs mais solicitam e quanto foi liberado?"

---

## 2. Fluxo geral

```
ts_autorizacao A ──► LEFT JOIN prata.ts_v1_autorizacao V1 (num_pedido)
     │                 (situação do pedido; cod_prestador → contratado)
     ├──► LEFT JOIN ts_autorizacao_item I (num_pedido)
     │        └──► LEFT JOIN ts_grupo_estatistico E (cod_grupo_estatistico) — join morto
     └──► LEFT JOIN geap_d024_contratado P (CAST(V1.cod_prestador AS INT) = p.nrocontratado)

     WHERE nome_tratamento IN ('CONSULTA ELETIVA', 'CONSULTA SP/SADT')
     → 1 linha por item de autorização (pedido com N itens = N linhas)
```

Não há CTEs — um único SELECT com joins.

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Pedidos de autorização (solicitante, CBO, datas, tratamento, caráter) | — |
| `ts_v1_autorizacao` | prata | Situação do pedido (`nom_situacao_pedido`) e `cod_prestador` | — |
| `ts_autorizacao_item` | bronze | Itens do pedido (serviço, qtd solicitada/liberada, especialidade) | — |
| `ts_grupo_estatistico` | bronze | **Join morto** — juntado mas nunca selecionado | — |
| `geap_d024_contratado` | bronze | Prestador: `nrocontratado`, `nmefantasia`, cidade/UF | — |
| `beneficiario` (prata) | — | **Comentado** (joins desativados) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Pedido × situação | `A.num_pedido = V1.num_pedido` |
| Pedido × itens | `A.num_pedido = I.num_pedido` |
| Item × grupo estatístico | `I.cod_grupo_estatistico = E.cod_grupo_estatistico` (morto) |
| Prestador | `CAST(V1.cod_prestador AS INTEGER) = p.nrocontratado` |
| Beneficiário | `CAST(B.nrocarteira AS VARCHAR) = v1.num_associado` (**comentado**) |

---

## 5. Detalhamento

### SELECT principal
- Colunas do pedido (`A`): `num_pedido`, `data_solicitacao`, `data_autorizacao`,
  `nome_associado`, `CIB = CONCAT('*', num_associado)`, `nome_tratamento`,
  `carater_atendimento`, `Ind_carater`, `anexo_quimio`, `cod_cbo_solicitante`,
  `data_provavel_internacao`, `data_internacao`.
- Colunas do item (`I`): `num_seq_pedido`, `item_medico`, `nome_item`,
  `cod_especialidade`, `qtd_solicitada`/`qtd_liberada` (`CAST AS INTEGER`).
- Colunas do prestador (`P`): `nrocontratado`, `nmefantasia`, `nrocidade`,
  `cidade`, `uf` (como `ufprestador`).
- `Especialidade` por CASE do CBO (§7).
- Colunas comentadas (desativadas): `nroinscricao`, `seqcliente`, `dtanascimento`,
  `IdadeDiaAtendimento`, `nroconveniada`, `sglconveniada` — ligadas ao join com
  `prata.beneficiario`.

### Filtro
- `WHERE nome_tratamento IN ('CONSULTA ELETIVA', 'CONSULTA SP/SADT')` — **hardcoded**,
  define o escopo da consulta.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nome_tratamento IN ('CONSULTA ELETIVA', 'CONSULTA SP/SADT')` | WHERE final | **hardcoded** — trocar pela lista de tratamentos desejada |
| Join com `prata.beneficiario` (B) | comentado | desativado — reativar se precisar de dados do beneficiário |
| Colunas de idade/conveniada | comentadas no SELECT | dependem do join B |

---

## 7. Regras de negócio

- **Especialidade por CBO** (CASE, primeira condição verdadeira vence):
  `225270` → Ortopediasta; `225165` → Gastroenterologista; `225280` →
  Coloproctologista; `225250` → Ginegologista; `225255` → Mastologista; `225210` →
  Cirurgião Cardiovascular; `225215` → Cirurgião Cabeça e Pescoço; `225225` →
  Cirurgião Geral; `225230` → Cirurgião Pediátrico; `225235` → Cirurgião Plástico;
  `225240` → Cirurgião Torárico; `225203` → Cirurgião Vascular; `225115` →
  Angiologista; `225260` → Neurocirurgião; `225285` → Urologista; `225275` →
  Otorrinolaringologista; `225125` → Clínico; `225130` → Médico da Família;
  `225120` → Cardiologista; `225135` → Dermatologista; `225109` → Nefrologista;
  `225112` → Neurologista; `225265` → Oftalmologista; `225124` → Pediatra;
  `225133` → Psiquiatra; `223868` → Bucomaxilo; senão `Outros`.
- **`CIB`** é mascarado: `CONCAT('*', num_associado)`.
- Observações do CASE: CBOs repetidos no código (`225275` 2×, `225120` 3×) e
  rótulos com erros de digitação (`Ginegologista`, `Torárico`, `Bucomaxilo`) —
  mantidos como no original; só o primeiro match conta (idênticos).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `num_pedido`, `num_seq_pedido` | Pedido de autorização e sequência do item |
| `data_solicitacao`, `data_autorizacao` | Datas do pedido/autorização |
| `nom_situacao_pedido` | Situação do pedido (via `ts_v1_autorizacao`) |
| `CIB`, `nome_associado` | Beneficiário (carteira mascarada com `*`) |
| `nome_tratamento`, `carater_atendimento`, `Ind_carater`, `anexo_quimio` | Tratamento e caráter |
| `item_medico`, `nome_item`, `cod_especialidade` | Item solicitado |
| `cod_cbo_solicitante`, `Especialidade` | CBO bruto e especialidade traduzida |
| `qtd_solicitada`, `qtd_liberada` | Quantidades por item (INT) |
| `data_provavel_internacao`, `data_internacao` | Datas de internação prevista/real |
| `nrocontratado`, `nmefantasia`, `nrocidade`, `cidade`, `ufprestador` | Prestador |

---

## 9. Cuidados e limitações

1. **1 linha por item**: pedido com N itens gera N linhas (`num_seq_pedido` varia);
   agregar por `num_pedido` para nível de pedido.
2. **Join morto**: `ts_grupo_estatistico` (E) é LEFT JOINada mas nenhuma coluna é
   usada — pode ser removida.
3. **Join com beneficiário desativado** (B comentado): colunas de idade/conveniada
   ficam vazias — reativar se necessário.
4. **CASE de CBO com duplicatas** (`225120`, `225275`) e erros de digitação nos
   rótulos — não alterar o resultado, mas revisar antes de usar em relatórios finais.
5. **`nom_situacao_pedido`** pode vir NULL se o `num_pedido` não existir em
   `ts_v1_autorizacao` (LEFT JOIN).
6. Sem filtro de data — o escopo é controlado apenas por `nome_tratamento`.

---

## 10. Como usar numa demanda

1. Ajuste o `WHERE nome_tratamento IN (...)` para o tipo de autorização da demanda.
2. Para dados do beneficiário (idade, convênio), descomente o join com
   `prata.beneficiario` e as colunas correspondentes.
3. Leia o resultado: `Especialidade` agrupa por CBO; `qtd_solicitada` ×
   `qtd_liberada` mostram o gap de liberação; `ufprestador`/`nmefantasia` localizam
   o prestador.

---

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — autorizações em prata (situação do pedido)
- `prata\ts_v1_autorizacao_itens.md` — itens de autorização em prata (contexto)
- `prata\autorizacao.md` — modelo de autorização
- `bronze\geap_d024_contratado.md` — cadastro de contratados (prestador)
