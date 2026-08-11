# tb_custeio_planos_geap

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela de custeio de planos por conveniada × faixa etária × plano: valor do
plano (mensalidade) por conveniada/órgão, grupo de conveniada, tipo de custeio
(COPATROCINADO...), faixa etária, plano e resolução de custeio vigente.
Base para apuração de mensalidades por faixa etária.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroconveniada | int | Código da conveniada |
| 2 | nmeconveniada | string | Nome da conveniada |
| 3 | sglcodorgao | string | Sigla do órgão |
| 4 | nrogrpconveniada | int | Código do grupo de conveniada |
| 5 | nmegrpconveniada | string | Nome do grupo (UNIÃO...) |
| 6 | sglgrpconveniada | string | Sigla do grupo |
| 7 | nrocusteio | int | Código do tipo de custeio |
| 8 | nmecusteio | string | Tipo de custeio (COPATROCINADO...) |
| 9 | desfxaidade | string | Faixa etária (ex.: ">= 59", "44 a 48") |
| 10 | nroplano | int | Código do plano |
| 11 | desplano | string | Nome do plano |
| 12 | sglplano | string | Sigla do plano |
| 13 | vlrplano | decimal(19,4) | Valor do plano (mensalidade) |
| 14 | nrovldcusteio | int | Vigência do custeio (resolução) |
| 15 | destpocusteio | string | Tipo de custeio (ex.: "RESOLUÇÃO/GEAP/CONAD/Nº 602/2023 - Convênio Único") |
| 16 | dtainivalidade | timestamp | Início da validade |
| 17 | dtafimvalidade | timestamp | Fim da validade |

## Amostra de dados (3 linhas)

| nroconveniada | nmeconveniada | desfxaidade | desplano | vlrplano | destpocusteio | dtainivalidade |
|---|---|---|---|---|---|---|
| 480 | SECRETARIA GERAL DA PRESIDENCIA DA REPUBLICA - SECRETARIA GERAL | >= 59 | GEAP CLASS II MA | 1527.5200 | RESOLUÇÃO/GEAP/CONAD/Nº 602/2023 - Convênio Único | 2023-06-01 |
| 480 | SECRETARIA GERAL DA PRESIDENCIA DA REPUBLICA - SECRETARIA GERAL | 44 a 48 | GEAP CLASS II MA | 665.7200 | RESOLUÇÃO/GEAP/CONAD/Nº 602/2023 - Convênio Único | 2023-06-01 |
| 480 | SECRETARIA GERAL DA PRESIDENCIA DA REPUBLICA - SECRETARIA GERAL | 24 a 28 | GEAP CLASS II MA | 398.6800 | RESOLUÇÃO/GEAP/CONAD/Nº 602/2023 - Convênio Único | 2023-06-01 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 3` (DESCRIBE não executado).
- `nrovldcusteio` referencia a resolução (ex.: 370 = CONAD 602/2023).
- Valor do plano varia por faixa etária dentro da mesma conveniada/plano.
- Cruzar com `faixa_etaria` (`desfxaidade`) e `receita_historico_calculo`
  (`vlrplano`) para conferência de cobrança.

## Consultas de referência

```sql
-- Valores por plano e faixa etária (mais recente)
SELECT desplano, desfxaidade, vlrplano, nrovldcusteio
FROM prata.tb_custeio_planos_geap
WHERE dtafimvalidade IS NULL
  AND nroconveniada = 480
ORDER BY desplano, desfxaidade;
```
