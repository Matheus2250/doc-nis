# Query: Visualização de Beneficiários (Viw Beneficiário)

> Arquivo: `queries\Query's\AWS - Viw Beneficiário.txt`
> Uso: amostra rápida (10 linhas) da view `geap_vw_beneficiario` para conferir
> dados básicos do beneficiário (matrícula, nome, idade, sexo, convênio, cidade).

---

## 1. Objetivo

Consulta exploratória que devolve os primeiros 10 registros de
`bronze.geap_vw_beneficiario` com as colunas essenciais do cadastro:

- identificação (`nroinscricao`/`seqcliente`/`IDCliente`);
- perfil (nome, idade, faixa etária, sexo, tipo);
- vínculo (convênio, cidade) e `situacao`.

Serve para validar a view, conferir valores de domínio (ex.: valores de
`situacao`, `faixaetaria`, `sglsexo`) antes de usar a view em outras queries
(veja as queries de APS e de tipos de evento, que a utilizam).

---

## 2. Fluxo geral (CTEs)

Sem CTEs:

```
bronze.geap_vw_beneficiario ──► SELECT (13 colunas) ──► LIMIT 10
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_vw_beneficiario` | bronze | View de beneficiários (fonte única) | — |

> `geap_vw_beneficiario` não possui documentação própria; é uma view do bronze
> usada como dimensão de beneficiário em várias queries (APS, tipos de evento).
> Relacionadas documentadas: `prata\beneficiario.md`, `prata\carteira_beneficiario.md`.

---

## 4. Chaves de junção

N/A — SELECT simples sem joins.

---

## 5. Detalhamento (estágios)

1. `SELECT` direto das 13 colunas da view.
2. `IDCliente` é montado na query: `nroinscricao-seqcliente` (mesma convenção
   das demais queries).
3. `LIMIT 10` encerra a consulta — apenas amostra.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `LIMIT 10` | fim da query | **hardcoded** — limita a amostra; sem filtro de `situacao` ou data |

---

## 7. Regras de negócio

- `IDCliente` = `CAST(nroinscricao AS VARCHAR)` + `'-'` + `CAST(SeqCliente AS VARCHAR)`.
- Nenhuma outra transformação: as demais colunas saem como estão na view.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nroinscricao`, `seqcliente` | Matrícula legada SISGEAP (inscrição + sequencial) |
| `IDCliente` | Matrícula concatenada `nroinscricao-seqcliente` |
| `nmecliente` | Nome do beneficiário |
| `idadeatual`, `faixaetaria` | Idade e faixa etária |
| `sglsexo` | Sexo (M/F) |
| `tipobeneficiario` | Tipo (titular/dependente...) |
| `nroconveniada`, `sglconveniada`, `nmeconveniada` | Convênio do beneficiário |
| `nrocidade` | Código da cidade |
| `situacao` | Situação do vínculo (Ativo/Inativo...) |

---

## 9. Cuidados e limitações

1. **`LIMIT 10` arbitrário**: mostra apenas os 10 primeiros registros (sem
   ordenação, não é uma amostra aleatória).
2. **Sem filtros**: sem `situacao = 'Ativo'`, sem data — resultado pode conter
   beneficiários inativos.
3. **View como fonte**: comportamento de duplicidade/atualização depende da
   definição da view (não documentada no bronze).

---

## 10. Como usar numa demanda

1. Execute para conferir domínios (ex.: valores de `situacao`, `faixaetaria`).
2. Para uma população específica, substitua `LIMIT 10` por filtros
   (`WHERE situacao = 'Ativo'`, `nrocidade IN (...)`) e remova o `LIMIT`.
3. Para juntar com faturamento/APS, use `nroinscricao`/`seqcliente` ou o
   `NroCpfCliente` (view usada nas queries de APS e tipos de evento).

---

## 11. Referências relacionadas

- `queries\aws_total_beneficiarios_aps.md` — usa `geap_vw_beneficiario` como base
- `prata\beneficiario.md`, `prata\carteira_beneficiario.md` — visões equivalentes na prata
- `relações\cadastro.md` — junções de cadastro de beneficiários
