# Query: Idosos com CIDs de Demência — Utilização e Serviços Específicos

> Arquivo: `queries\Query's\Idosos - cids demencia.txt`
> Uso: acompanhar **beneficiários idosos (60+)** com CID de demência (F00–F09)
> que tiveram atendimento desde 2024, com flags de TC de crânio e do medicamento
> KISUNLA, agregado por beneficiário × ano.

---

## 1. Objetivo

A query seleciona atendimentos de **beneficiários com 60 anos ou mais** a partir
de 2024, marca serviços específicos (`TC - CRANIO` = `NroServico 41001010` e
`KISUNLA` = `NroServico 90611543`) e CIDs de demência (F00 = Alzheimer; F01–F09
= demências), e agrega em dois níveis: (1) por beneficiário × autorização × mês e
(2) por beneficiário × ano.

O resultado permite responder:
- "Quantos idosos com Alzheimer/demência utilizaram serviços por ano?"
- "Quantos fizeram TC de crânio ou usaram KISUNLA?"
- "Qual o volume (qtd) e valor calculado de utilização por beneficiário/ano?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado (F) + geap_vw_beneficiario (VW)
│  join por NroInscricao + SeqCliente
│  filtros: DtaAtendimento >= 2024-01-01 e <= current_date; VW.IdadeAtual >= 60
│  flags: fl_TC_CRANIO, fl_KISUNLA, fl_cid_Alzheimer (^F00), fl_cid_Demencias (^F0[1-9])
▼
BASE (1 linha por item de faturamento)
│  GROUP BY (Idcliente, Autorizacao, AnoMes)
▼
AGG (1 linha por beneficiário × autorização × mês)
│  GROUP BY (Idcliente, Ano)
▼
SELECT final (1 linha por beneficiário × ano)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Atendimentos (itens), com `NroServico`, `CodCid1`, `Autorizacao`, valores | ~226M |
| `geap_vw_beneficiario` | bronze | Dados atuais do beneficiário: `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | — |

> `geap_vw_beneficiario` não possui documentação própria no repositório.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Faturamento × beneficiário | `NroInscricao` + `SeqCliente` |

---

## 5. CTE a CTE

### `BASE`
- Junta `faturamento_consolidado` com `geap_vw_beneficiario` por inscrição/sequência.
- Filtra `DtaAtendimento` entre `2024-01-01` e `current_date` e `IdadeAtual >= 60`.
- `AnoMes` = `yyyy-MM` do atendimento; `TpoInt` = `tpointernacao_fat`.
- Flags binárias: `fl_TC_CRANIO` (NroServico 41001010), `fl_KISUNLA` (90611543),
  `fl_cid_Alzheimer` (`CodCid1` casa com `^F00`), `fl_cid_Demencias` (`^F0[1-9]`).
- `TpoEvento_Base`: rótulo `'TC - CRANIO'` / `'KISUNLA'` / `'Outros'`.

### `AGG`
- `GROUP BY Idcliente, Autorizacao, AnoMes`; `SUM` das flags e de `Qtdpaga`/`VlrCalculado`
  (cast para INTEGER); `MAX` das dimensões (idade, sexo, UF, faixa, CID).

### `SELECT` final
- `GROUP BY Idcliente, Ano` (ano extraído do mês); `SUM` dos agregados — colapsa
  autorizações e meses em **uma linha por beneficiário × ano**.
- `Ano` = `CAST(substr(AnoMes,1,4) AS INTEGER)`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `F.DtaAtendimento >= DATE '2024-01-01' AND F.DtaAtendimento <= current_date` | CTE `BASE` | janela fixa desde 2024 (hardcoded) |
| `vw.IdadeAtual >= 60` | CTE `BASE` | população idosa (hardcoded) |
| `NroServico IN (41001010, 90611543)` | flags | serviços de interesse (hardcoded) |
| CID `^F00` / `^F0[1-9]` | flags | só `CodCid1` (CID primário) |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Flag TC de crânio | `NroServico IN (41001010)` → 1 |
| Flag KISUNLA | `NroServico IN (90611543)` → 1 |
| Alzheimer | `regexp_like(CodCid1, '^F00')` → 1 |
| Demências (geral) | `regexp_like(CodCid1, '^F0[1-9]')` → 1 |
| Quantidade/valor por nível | `SUM` de `Qtdpaga` / `VlrCalculado` (cast INTEGER) |
| Demais flags | `SUM` dos binários = contagem de itens/eventos com a condição |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Idcliente` | Identificador do beneficiário |
| `Ano` | Ano do atendimento (extraído de `AnoMes`) |
| `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | Dados atuais do beneficiário (MAX) |
| `QtdTotal` | Soma de quantidades pagas no ano |
| `ValorTotal` | Soma de valor calculado no ano |
| `fl_TC_CRANIO`, `fl_KISUNLA` | Nº de itens com TC de crânio / KISUNLA no ano |
| `fl_cid_Alzheimer`, `fl_cid_Demencias` | Nº de itens com CID de Alzheimer / demência |

---

## 9. Cuidados e limitações

1. **Idade fixada no presente**: `IdadeAtual` é a idade do beneficiário **hoje**
   (via `geap_vw_beneficiario`), não a idade no atendimento — idosos que tinham
   60+ na época mas saíram da carteira podem não aparecer.
2. **Flags somadas, não deduplicadas**: a flag é por item de faturamento; um mesmo
   atendimento com vários itens TC soma mais de 1.
3. **CID só do `CodCid1`**: demência informada apenas em `CodCid2` não é capturada.
4. **Casts para INTEGER**: `QtdTotal`/`ValorTotal` truncam casas decimais.
5. **Nº de autorizações por ano**: a chave de `AGG` inclui `Autorizacao` — autorizações
   duplicadas (ex.: mesma senha em meses diferentes) geram linhas distintas antes
   do `SUM` final.
6. **Sem filtro de contratado/UF**: base é nacional; filtrar externamente se preciso.

---

## 10. Como usar numa demanda

1. Ajuste a janela (`DtaAtendimento >= ...`) ou o corte de idade, se necessário.
2. Adicione filtros externos por `UFResidencia`, `NroContratado` ou `TpoEvento_Base`.
3. Leia o resultado:
   - `fl_cid_Demencias > 0` → beneficiário com CID F01–F09 no ano.
   - `fl_TC_CRANIO > 0` e/ou `fl_KISUNLA > 0` → utilização dos serviços de interesse.
   - `ValorTotal`/`QtdTotal` → volume de despesa/utilização anual.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela de utilização (F)
- `prata\beneficiario.md` — cadastro de beneficiários (contexto de `IdadeAtual`/faixa)
- `relações\despesa.md` — junções do domínio de faturamento
- `bronze\README.md` — convenções do banco bronze (`geap_vw_beneficiario` sem doc própria)
