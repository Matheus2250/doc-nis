# Query: Total de Beneficiários Corporativo Aberto (por Cidade e Plano)

> Arquivo: `queries\Query's\AWS - Total Beneficiário corporativo aberto.txt`
> Uso: contar beneficiários da carteira **ouro** (`ouro.carteira_beneficiario`)
> por cidade e plano, a partir da competência `202401` — sem a lógica de fallback
> de mês (está comentada) e sem UF.

---

## 1. Objetivo

Versão da query "Total de Beneficiário por Cidade" que usa a carteira da camada
`ouro` em vez da `bronze.ft001`: agrega beneficiários válidos por
`IDCliente`, cidade e **plano** (`nroplano`), para todos os meses de carga desde
`202401`.

O resultado permite responder:
- "Quantos beneficiários por cidade e plano em cada competência desde 202401?"
- "Qual o tamanho da carteira por plano (corporativo aberto, etc.)?"
- "Quais cidades estão com cadastro geográfico pendente?"

> Atenção: apesar do nome, o SQL **não filtra** tipo de plano — o recorte
> "corporativo aberto" deve ser feito na leitura de `nroplano`.

---

## 2. Fluxo geral (CTEs)

```
ouro.carteira_beneficiario (CB)                  geap_viw001_cliente_informacao_geral (V)
   NroStaReciprocidade=0, NroDetSitBeneficiario  │  DISTINCT por IDCliente (NroCidade, nroplano)
   IN (1,2,3,4), AnoMesCarga >= 202401           ▼
   │                                     Viw001 (subquery)
   └── LEFT JOIN geap_d038_orgao_local (morto)  LEFT JOIN por IDCliente
                    │
                    ▼
          CTE_BASE (IDCliente, Total=COUNT(*), nroplano, NroCidade, AnoMesCarga)
                    │
                    ▼
          SELECT DISTINCT ... SUM(Total) GROUP BY IDCliente, AnoMesCarga, NroCidade, nroplano
```

> Os CTEs `cte_dates`, `CTE_FILTRADA` e `CTE_FINAL` (fallback de mês) estão
> **comentados** — não fazem parte do resultado atual.

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `carteira_beneficiario` | **ouro** | Carteira de beneficiários (origem); `AnoMesCarga` = competência | — |
| `geap_viw001_cliente_informacao_geral` | bronze | Cidade e plano do beneficiário (subquery DISTINCT por ID) | — |
| `geap_d038_orgao_local` | bronze | LEFT JOIN por `NroUA` — **join morto** (nenhuma coluna usada) | — |

> `ouro.carteira_beneficiario` não possui documentação própria; a versão prata é
> `prata\carteira_beneficiario.md`. `geap_viw001`/`geap_d038` sem doc no bronze.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| CB × D038 | `D038.NroOl` = `CB.NroUA` (join morto) |
| CB × Viw001 | `CONCAT(NroInscricao,'-',SeqCliente)` = `Viw001.IDCliente` |

---

## 5. Detalhamento (CTE a CTE)

### `CTE_BASE`
- Filtros: `NroStaReciprocidade = 0`, `NroDetSitBeneficiario IN (1,2,3,4)` e
  `CB.AnoMesCarga >= 202401` (histórico desde jan/2024).
- `Total = COUNT(*)` por beneficiário × cidade × plano × mês.
- `COALESCE(NroCidade, 0)` — cidade desconhecida vira `0`.
- **Sem UF** (`Viw001.Uf` comentado) e **sem nome da cidade**
  (`NmeCidade` comentado).
- `LEFT JOIN D038` morto.

### CTEs comentados (`cte_dates`, `CTE_FILTRADA`, `CTE_FINAL`)
- Cópia da lógica de fallback de mês da query `aws_total_beneficiario_por_cidade`
  — **desativados**: o resultado atual traz todas as competências desde 202401.

### `SELECT` final
- `SELECT DISTINCT` com `SUM(Total)` agrupado por `IDCliente`, `AnoMesCarga`,
  `NroCidade`, `nroplano` — uma linha por beneficiário/mês/cidade/plano (o
  `DISTINCT` é redundante frente ao `GROUP BY`).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `CB.NroStaReciprocidade = 0` | `CTE_BASE` | **hardcoded** — exclui recíprocos |
| `CB.NroDetSitBeneficiario IN (1,2,3,4)` | `CTE_BASE` | **hardcoded** — situações válidas |
| `CB.AnoMesCarga >= 202401` | `CTE_BASE` | **hardcoded** — competência inicial |
| (fallback de mês) | CTEs comentados | **desativado** — reativar se quiser só o mês corrente/anterior |

---

## 7. Regras de negócio

- Contagem no nível beneficiário × competência: cada linha do resultado soma o
  `Total` de um `IDCliente` naquele mês/cidade/plano.
- Cidade desconhecida → `NroCidade = 0`.
- Sem regra de "mês vigente": todas as competências ≥ 202401 aparecem.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `IDCliente` | Matrícula `NroInscricao-SeqCliente` |
| `AnoMesCarga` | Competência da carteira (AAAAMM) |
| `NroCidade` | Código da cidade (`0` se desconhecida) |
| `nroplano` | Plano do beneficiário |
| `Total` | `COUNT(*)` de linhas da carteira para aquele par |

---

## 9. Cuidados e limitações

1. **Nome × conteúdo**: "corporativo aberto" não corresponde a nenhum filtro do
   SQL — o recorte por tipo de plano fica por conta da coluna `nroplano` na leitura.
2. **Join morto `D038`**: não altera o resultado.
3. **`Total` pode inflar**: `COUNT(*)` conta linhas da carteira; beneficiário com
   mais de uma linha no mesmo mês é contado mais de uma vez.
4. **Sem UF e sem nome da cidade** (comentados): só é possível agregar por
   `NroCidade` numérico — juntar com `dim_geografica`/`viw001` externamente para
   nome/UF.
5. **`SELECT DISTINCT` + `GROUP BY` redundantes**: inofensivo, mas sugere
   edições anteriores.
6. **Sem fallback de mês**: o resultado mistura todas as competências; para um
   quadro do mês vigente, reativar os CTEs comentados ou filtrar `AnoMesCarga`.
7. **Sem volume real conhecido** (carteira ouro).

---

## 10. Como usar numa demanda

1. Rode direto para a série de competências desde 202401 por cidade e plano.
2. Para o mês vigente: descomente `cte_dates`/`CTE_FILTRADA`/`CTE_FINAL` e
   troque a fonte do `SELECT` final, ou adicione `WHERE AnoMesCarga = 202606`.
3. Para total por cidade: agrupe externamente por `NroCidade` somando `Total`
   (cuidado com a duplicação por plano).
4. Para UF/nome de cidade: join com `prata\dim_geografica` ou `geap_viw001`.

---

## 11. Referências relacionadas

- `queries\aws_total_beneficiario_por_cidade.md` — variante bronze/FT001 com UF e fallback de mês
- `prata\carteira_beneficiario.md`, `prata\carteira_beneficiario_snapshot.md` — carteira prata
- `prata\dim_plano.md` — dimensão de planos
- `prata\dim_geografica.md` — dimensão geográfica
- `relações\cadastro.md` — junções de cadastro
