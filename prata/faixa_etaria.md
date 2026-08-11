# faixa_etaria

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela de conversão idade → faixa etária: uma linha por idade (nroidade), com
descrição da idade e faixas etárias ANS e GEAP correspondentes. Usada para
agregar análises por faixa etária (sinistralidade, carteira, prêmios).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroidade | int | Idade (uma linha por idade; -1 = não disponível) |
| 2 | desidade | string | Descrição da idade (ex.: "1 ANO", "MENORES DE 1 ANO") |
| 3 | nrofaixaetariaans | int | Número da faixa etária ANS |
| 4 | desfaixaetariaans | string | Descrição da faixa etária ANS (ex.: "DE 0 A 18 ANOS") |
| 5 | nrofaixaetariageap | int | Número da faixa etária GEAP |
| 6 | desfaixaetariageap | string | Descrição da faixa etária GEAP (ex.: "DE 0 A 17 ANOS") |

## Amostra de dados (5 linhas)

| nroidade | desidade | nrofaixaetariaans | desfaixaetariaans | nrofaixaetariageap | desfaixaetariageap |
|---|---|---|---|---|---|
| -1 | INF. NÃO DISPONÍVEL | -1 | INF. NÃO DISPONÍVEL | -1 | INF. NÃO DISPONÍVEL |
| 0 | MENORES DE 1 ANO | 1 | DE 0 A 18 ANOS | 1 | DE 0 A 17 ANOS |
| 1 | 1 ANO | 1 | DE 0 A 18 ANOS | 1 | DE 0 A 17 ANOS |
| 2 | 2 ANOS | 1 | DE 0 A 18 ANOS | 1 | DE 0 A 17 ANOS |
| 3 | 3 ANOS | 1 | DE 0 A 18 ANOS | 1 | DE 0 A 17 ANOS |

## Observações

- Estrutura obtida via `SELECT * LIMIT 5` (DESCRIBE não executado).
- Faixas GEAP e ANS diferem (ex.: GEAP 0-17 vs ANS 0-18) — escolher a faixa
  conforme o objetivo (regulatório ANS vs interno GEAP).
- `nroidade = -1` representa idade não informada.

## Consultas de referência

```sql
-- Distribuição por faixa etária GEAP
SELECT nrofaixaetariageap, desfaixaetariageap, COUNT(*) AS qtd_idades
FROM prata.faixa_etaria
GROUP BY nrofaixaetariageap, desfaixaetariageap
ORDER BY nrofaixaetariageap;
```
