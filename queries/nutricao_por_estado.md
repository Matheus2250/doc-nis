# Query: Nutrição por Estado — Beneficiários por UF (faturamento)

> Arquivo: `queries\Query's\Nutrição por estado.txt`
> Uso: listar **beneficiários distintos** com atendimento desde 2025 em
> contratados específicos (nutrição), com a **UF de residência** do beneficiário
> (com fallback entre dois cadastros de endereço).

---

## 1. Objetivo

A query devolve uma lista única de beneficiários (`idcliente`) que tiveram
faturamento a partir de 2025 nos contratados `21101914` e `17114403`, com
sexo, idade, UA e a **UF de residência** do beneficiário — útil para distribuir
por estado a utilização dos serviços desses contratados (nutrição).

O resultado permite responder:
- "Quais beneficiários utilizaram os contratados de nutrição desde 2025?"
- "Em qual UF cada beneficiário reside?"

> Observação: o SQL **não filtra por serviço de nutrição** — o recorte de
> "nutrição" está nos contratados; o filtro por serviço/CID, se necessário, deve
> ser aplicado externamente.

---

## 2. Fluxo geral (CTEs)

```
Sem CTEs — um único SELECT DISTINCT:

faturamento_consolidado F
  ├─► geap_d030_cliente D030     ON nroinscricao + seqcliente
  ├─► geap_cl81_endereco_cliente CL81_1  ON nroinscricao + seqcliente + endereço vigente
  └─► geap_cl81_endereco_cliente CL81_2  ON nroinscricao (sem seqcliente) + endereço vigente

ufbeneficiario = COALESCE(NULLIF(CL81_1.uf,''), NULLIF(CL81_2.uf,''))

WHERE nrocontratado IN (21101914, 17114403) AND year(dtaatendimento) >= 2025
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Utilização (filtro de contratado e data) | ~226M |
| `geap_d030_cliente` | bronze | Cadastro do cliente (nome) | — |
| `geap_cl81_endereco_cliente` | bronze | Endereço do beneficiário (UF) — duas tentativas de join | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Faturamento × cliente | `nroinscricao` + `seqcliente` |
| Cliente × endereço (1ª tentativa) | `nroinscricao` + `seqcliente` + endereço vigente |
| Cliente × endereço (2ª tentativa) | `nroinscricao` (sem seqcliente) + endereço vigente |

---

## 5. Detalhamento (estágios)

- `SELECT DISTINCT` sobre `faturamento_consolidado` (uma linha por beneficiário
  distinto — perde a informação de múltiplos atendimentos).
- `D030` traz o nome do cliente; `CL81_1` e `CL81_2` são **duas tentativas** de
  obter o endereço:
  - `CL81_1`: por `nroinscricao` + `seqcliente` (join mais restrito);
  - `CL81_2`: apenas por `nroinscricao` (fallback quando o seqcliente não casa).
- Ambos exigem endereço vigente (`dtainibicao IS NULL OR dtainibicao > CURRENT_DATE`).
- `ufbeneficiario` = `COALESCE(NULLIF(CL81_1.uf,''), NULLIF(CL81_2.uf,''))` —
  prefere a 1ª tentativa e ignora strings vazias.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nrocontratado IN (21101914, 17114403)` | WHERE | **hardcoded** — contratados da demanda (nutrição) |
| `year(dtaatendimento) >= 2025` | WHERE | **hardcoded** — janela mínima |
| `dtainibicao IS NULL OR dtainibicao > CURRENT_DATE` | joins CL81 | endereço vigente |
| Filtro por serviço de nutrição | não existe | aplicado externamente, se necessário |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| UF do beneficiário | `COALESCE(NULLIF(CL81_1.uf,''), NULLIF(CL81_2.uf,''))` — fallback entre endereços |
| Endereço vigente | `dtainibicao IS NULL OR dtainibicao > CURRENT_DATE` |
| Deduplicação | `SELECT DISTINCT` (uma linha por combinação de colunas) |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `idcliente` | Identificador do beneficiário |
| `nrocartao` | Carteira do beneficiário |
| `sglsexo` | Sexo |
| `nmecliente` | Nome do cliente (D030) |
| `IDADE` | Idade (coluna de `faturamento_consolidado`) |
| `UA` | Unidade de atendimento (órgão local) |
| `ufbeneficiario` | UF de residência (com fallback) |

---

## 9. Cuidados e limitações

1. **Sem filtro de serviço**: a query devolve **todo** faturamento dos dois
   contratados desde 2025 — o recorte de nutrição fica para a consulta externa.
2. **`SELECT DISTINCT` por linha completa**: se `nrocartao` ou outras colunas
   variarem para o mesmo `idcliente`, podem surgir linhas repetidas para o
   mesmo beneficiário.
3. **Fallback de endereço sem seqcliente** (`CL81_2`): pode trazer endereço de
   outro dependente com o mesmo `nroinscricao` — a 1ª tentativa tem prioridade.
4. **`IDADE` é a coluna da tabela** (pode ser a idade do registro, não calculada).
5. **Sem `LIMIT` nem filtro de data superior** — `year >= 2025` varre 1+ ano do
   `faturamento_consolidado` (226M).

---

## 10. Como usar numa demanda

1. Confirme os contratados da demanda (os dois `IN` são hardcoded).
2. Se quiser só nutrição: acrescente filtro externo por `NroServico`/grupo de
   serviços de nutrição (não existe no SQL).
3. Leia o resultado: agrupe por `ufbeneficiario` para distribuir por estado;
   `ufbeneficiario` NULL indica beneficiário sem endereço vigente cadastrado.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela de utilização
- `relações\cadastro.md` — cliente e endereços (D030/CL81)
- `prata\beneficiario.md` — cadastro de beneficiários (contexto de carteira/idade)
