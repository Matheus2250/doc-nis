# potencial_conveniadas

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Potencial de beneficiários por conveniada: quantidade de titulares e de
dependentes/agregados informados no convênio, com data de referência. Usada
para avaliar o potencial de adesão/portabilidade de cada conveniada.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | id_conveniada | int | Código da conveniada |
| 2 | nro_convenio | string | Número do convênio (ex.: "Nº 01/2021") |
| 3 | potencial_titular | bigint | Potencial de titulares |
| 4 | potencial_dep_agr | bigint | Potencial de dependentes/agregados |
| 5 | dt_referencia | varchar | Data de referência da medição |

## Amostra de dados (3 linhas)

| id_conveniada | nro_convenio | potencial_titular | potencial_dep_agr | dt_referencia |
|---|---|---|---|---|
| 420 | Nº 01/2021 | 1822 | 4320 | 2022-08-29 |
| 492 | Nº 165/2022 | 565 | 436 | 2022-12-14 |
| 508 | Nº 006/2023 | 160 | 203 | 2022-06-08 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 3` (DESCRIBE não executado).
- `id_conveniada` referencia `dim_conveniada.nroconveniada`.

## Consultas de referência

```sql
-- Maior potencial de titulares
SELECT c.nmeconveniada, p.potencial_titular, p.potencial_dep_agr, p.dt_referencia
FROM prata.potencial_conveniadas p
LEFT JOIN prata.dim_conveniada c ON c.nroconveniada = p.id_conveniada
ORDER BY p.potencial_titular DESC;
```
