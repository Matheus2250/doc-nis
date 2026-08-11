# dim_calendario

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão calendário (data warehouse): uma linha por dia, com decomposição em
ano, mês, dia, trimestre, semestre, semana do ano, feriados, fim de semana e
dias úteis (incluindo acumulados). Série inicia em 2015-01-01. Usada para
agregações por período e marcação de dias úteis/feriados.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | data | date | A data (coluna 1, não retornada pelo DESCRIBE) |
| 2 | ano | int | Ano da data |
| 3 | mes | int | Número do mês da data (1 a 12) |
| 4 | dia | int | Número do dia do mês (1 a 31) |
| 5 | dia_semana | int | Número do dia da semana (1=Domingo, 2=Segunda, ..., 7=Sábado) |
| 6 | dia_semana_nome | string | Nome completo do dia da semana |
| 7 | dia_semana_abrev | string | Abreviação do dia da semana |
| 8 | mes_nome | string | Nome completo do mês |
| 9 | mes_abrev | string | Abreviação do mês |
| 10 | trimestre | int | Número do trimestre (1 a 4) |
| 11 | semestre | int | Número do semestre (1 ou 2) |
| 12 | semana_ano | int | Número da semana do ano (1 a 53) |
| 13 | dia_ano | int | Número do dia corrido no ano (1 a 366) |
| 14 | ano_mes | string | Formato 'AAAA-MM' |
| 15 | mes_ano | string | Formato 'MM/AAAA' |
| 16 | ano_semestre | string | Formato 'AAAA-Sn' |
| 17 | ano_trimestre | string | Formato 'AAAA-Tn' |
| 18 | primeiro_dia_mes | date | Primeiro dia do mês |
| 19 | ultimo_dia_mes | date | Último dia do mês |
| 20 | is_feriado | boolean | true se a data é feriado |
| 21 | is_fim_semana | boolean | true se é sábado ou domingo |
| 22 | is_dia_util | boolean | true se não é fim de semana nem feriado |
| 23 | nr_dia_util_acumulado | bigint | Dias úteis acumulados desde o início da série |
| 24 | nr_dia_util_no_mes | bigint | Dias úteis acumulados dentro do mês |
| 25 | proximo_dia_util | date | Próximo dia útil (a própria data se já for útil) |

## Amostra de dados (3 linhas)

| data | dia_semana_nome | ano_mes | trimestre | is_feriado | is_fim_semana | is_dia_util | proximo_dia_util |
|---|---|---|---|---|---|---|---|
| 2015-01-01 | Quinta-feira | 2015-01 | 1 | true | false | false | 2015-01-02 |
| 2015-01-02 | Sexta-feira | 2015-01 | 1 | false | false | true | 2015-01-02 |
| 2015-01-03 | Sabado | 2015-01 | 1 | true | true | false | 2015-01-05 |

## Observações

- `data` (coluna 1) não aparece no DESCRIBE, mas está nos dados.
- `dia_semana_nome` usa "Sabado" (sem acento) na amostra.
- Feriados considerados para o `is_feriado`/`is_dia_util`; `nr_dia_util_acumulado`
  começa em 0 no primeiro dia útil da série.
- Série parece iniciar em 2015; verificar cobertura até a data corrente.

## Consultas de referência

```sql
-- Dias úteis por mês
SELECT ano_mes, COUNT(*) AS dias_uteis
FROM prata.dim_calendario
WHERE is_dia_util = true
GROUP BY ano_mes
ORDER BY ano_mes;

-- Último dia útil do mês anterior
SELECT MAX(data) AS ultimo_dia_util
FROM prata.dim_calendario
WHERE is_dia_util = true
  AND data < DATE '2026-08-01';
```
