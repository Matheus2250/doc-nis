# faixa_etaria_snapshot

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Snapshot de `faixa_etaria` (mesmas colunas + partição `data_snapshot`):
conversão idade → faixa etária ANS/GEAP com a data da fotografia mensal.

## Estrutura (colunas)

Mesmas 6 colunas de `faixa_etaria` (ver `faixa_etaria.md`), acrescidas de:

| Coluna | Tipo | Descrição |
|---|---|---|
| data_snapshot | varchar | Partição: data do snapshot (ex.: 2026-08-01) |

## Amostra de dados (3 linhas)

| data_snapshot | nroidade | desidade | nrofaixaetariageap | desfaixaetariageap |
|---|---|---|---|---|
| 2026-08-01 | -1 | INF. NÃO DISPONÍVEL | -1 | INF. NÃO DISPONÍVEL |
| 2026-08-01 | 0 | MENORES DE 1 ANO | 1 | DE 0 A 17 ANOS |
| 2026-08-01 | 1 | 1 ANO | 1 | DE 0 A 17 ANOS |

## Consultas de referência

```sql
SELECT nroidade, desidade, nrofaixaetariageap, desfaixaetariageap
FROM prata.faixa_etaria_snapshot
WHERE data_snapshot = (SELECT MAX(data_snapshot) FROM prata.faixa_etaria_snapshot);
```
