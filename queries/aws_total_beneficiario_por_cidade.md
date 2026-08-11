# Query: Total de Beneficiários por Cidade

> Arquivo: `queries\Query's\AWS - Total Beneficiário por Cidade.txt`
> Uso: contar beneficiários ativos por **UF e cidade**, priorizando o mês de
> carga corrente da carteira `geap_ft001_bi_carteira_beneficiario` e caindo para
> o mês anterior quando o corrente não existe.

---

## 1. Objetivo

A partir da carteira mensal `geap_ft001_bi_carteira_beneficiario`, agrega os
beneficiários válidos (não-recíprocos e em situação 1–4) por cidade, usando a
view `geap_viw001_cliente_informacao_geral` para UF/cidade (com fallback
`'Verificar'` quando a cidade não é encontrada).

A lógica de meses (CTE `cte_dates`/`CTE_FILTRADA`/`CTE_FINAL`) garante que o
resultado sempre reflita **o mês mais recente disponível**: usa a carga do mês
corrente; se não existir, usa a do mês anterior.

O resultado permite responder:
- "Quantos beneficiários ativos por cidade/UF no mês vigente?"
- "Quais cidades estão sem informação cadastral (`NmeCidade = 'Verificar'`)?"
- "Qual a distribuição geográfica da carteira?"

---

## 2. Fluxo geral (CTEs)

```
geap_ft001_bi_carteira_beneficiario (FT001)      geap_viw001_cliente_informacao_geral (V)
   NroStaReciprocidade=0, NroDetSitBeneficiario  │  DISTINCT por IDCliente (NroCidade, NmeCidade, Uf)
   IN (1,2,3,4)                                  ▼
   │                                     Viw001 (subquery)
   └── LEFT JOIN geap_d038_orgao_local (morto)  LEFT JOIN por IDCliente
                    │
                    ▼
          CTE_BASE (ID, Total=COUNT(*), UF, NroCidade, NmeCidade, AnoMesCarga)
                    │
        cte_dates → mês corrente (yyyymm_curr) e anterior (yyyymm_prev)
                    │
        CTE_FILTRADA = CTE_BASE no mês corrente
                    │
        CTE_FINAL = CTE_FILTRADA
                    UNION ALL
                    CTE_BASE do mês anterior (só se CTE_FILTRADA vazia)
                    │
                    ▼
        SELECT SUM(Total) GROUP BY UF, NroCidade, NmeCidade
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_ft001_bi_carteira_beneficiario` | bronze | Carteira mensal de beneficiários (origem; `AnoMesCarga` = competência) | — |
| `geap_viw001_cliente_informacao_geral` | bronze | UF, cidade e nome da cidade do beneficiário (subquery DISTINCT por ID) | — |
| `geap_d038_orgao_local` | bronze | LEFT JOIN por `NroUA` — **join morto** (nenhuma coluna usada) | — |

> Tabelas sem documentação própria; ver `prata\carteira_beneficiario.md`
> (visão prata equivalente da carteira) e `prata\dim_geografica.md` (geografia).

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| FT001 × D038 | `D038.NroOl` = `FT001.NroUA` (join morto) |
| FT001 × Viw001 | `CONCAT(NroInscricao,'-',SeqCliente)` = `Viw001.IDCliente` |

---

## 5. Detalhamento (CTE a CTE)

### `CTE_BASE`
- Filtros da carteira: `NroStaReciprocidade = 0` (beneficiário sem reciprocidade)
  e `NroDetSitBeneficiario IN (1,2,3,4)` (situações válidas).
- `Total = COUNT(*)` por beneficiário (`ID` = `NroInscricao-SeqCliente`),
  agrupado também por UF, cidade e `AnoMesCarga`.
- `COALESCE(NroCidade, 0)` e `COALESCE(NmeCidade, 'Verificar')` — cidade
  desconhecida vira `0`/`'Verificar'`.
- `LEFT JOIN D038` existe mas **não é usado** (join morto).

### `cte_dates`
- Calcula `yyyymm_curr` (primeiro dia do mês corrente, formato `%Y%m` como inteiro)
  e `yyyymm_prev` (mês anterior).

### `CTE_FILTRADA`
- `CTE_BASE` restrita a `AnoMesCarga = yyyymm_curr` (mês corrente).

### `CTE_FINAL`
- Mês corrente **sempre que existir**; caso contrário (`NOT EXISTS`), usa o mês
  anterior (`UNION ALL` garante que um nunca se soma ao outro).

### `SELECT` final
- `SUM(Total)` por `UF_Beneficiario`, `NroCidade`, `NmeCidade` — sem
  `AnoMesCarga` no agrupamento (resultado é de um único mês por construção).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `FT001.NroStaReciprocidade = 0` | `CTE_BASE` | **hardcoded** — exclui recíprocos |
| `FT001.NroDetSitBeneficiario IN (1,2,3,4)` | `CTE_BASE` | **hardcoded** — situações válidas (ativa...) |
| `AnoMesCarga = mês corrente/anterior` | `CTE_FILTRADA`/`CTE_FINAL` | **dinâmico** (`current_date`) — nenhuma data hardcoded |

---

## 7. Regras de negócio

- **Fallback de mês**: resultado sempre do mês corrente; se a carga do mês
  corrente ainda não existe, usa o mês anterior automaticamente.
- **Cidade desconhecida**: `NroCidade = 0` e `NmeCidade = 'Verificar'`.
- `Total` é `COUNT(*)` no nível beneficiário × mês (uma linha por
  inscrição/UF/cidade/mês na `CTE_BASE`); se a FT001 tiver mais de uma linha por
  beneficiário no mês (ex.: mais de uma UA), o `Total` supera o número de
  beneficiários — ver cuidados.
- Sem `DISTINCT` no final: `CTE_BASE` já agrega por ID.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `UF_Beneficiario` | UF do beneficiário |
| `NroCidade` | Código da cidade (`0` se desconhecida) |
| `NmeCidade` | Nome da cidade (`'Verificar'` se desconhecida) |
| `Total` | Soma de beneficiários do mês selecionado |

---

## 9. Cuidados e limitações

1. **Join morto `D038`** (`geap_d038_orgao_local`): não influencia o resultado;
   indica intenção futura de usar o órgão local (UA).
2. **`Total` pode inflar**: `COUNT(*)` conta linhas da FT001 — beneficiário com
   múltiplas linhas no mesmo mês (múltiplas UAs/planos) é contado mais de uma
   vez. Para contagem exata, deduplicar por `ID` antes de contar.
3. **Fallback de mês**: se nem o mês corrente nem o anterior tiverem carga, o
   resultado é vazio (sem aviso).
4. **Cidade via `viw001`**: beneficiário sem registro na view fica com
   `NroCidade = 0`/`'Verificar'` e **UF NULL** (o `COALESCE` cobre cidade, não UF).
5. **Mês corrente pela data do servidor** (`current_date`): ao executar no
   primeiro dia do mês antes da carga, usa o mês anterior — comportamento
   esperado, mas confira o `AnoMesCarga` no resultado.
6. **Sem volume real conhecido** das tabelas (a FT001 é mensal).

---

## 10. Como usar numa demanda

1. Execute direto para a distribuição por cidade do mês vigente.
2. Para um mês específico (sem fallback), troque `CTE_FINAL` por
   `SELECT ... FROM CTE_BASE WHERE AnoMesCarga = 202606`.
3. Para identificar "Verificar": filtre `NmeCidade = 'Verificar'` — sinal de
   cadastro geográfico pendente.
4. Para contagem exata de beneficiários: substitua `COUNT(*)` por
   `COUNT(DISTINCT ID)` na `CTE_BASE`.

---

## 11. Referências relacionadas

- `queries\aws_total_beneficiario_corporativo_aberto.md` — variante com plano (ouro)
- `prata\carteira_beneficiario.md`, `prata\carteira_beneficiario_snapshot.md` — carteira prata
- `prata\dim_geografica.md` — dimensão geográfica (UF/cidade)
- `relações\cadastro.md` — junções de cadastro
