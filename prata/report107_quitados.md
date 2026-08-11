# report107_quitados

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Relatório 107 (contas quitadas) por GSP: valores de apropriação, glosa,
participação e a pagar, com meses de pagamento, entrada e atendimento, e grupo
de conta contábil. Base de contas efetivamente quitadas.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrogsp | decimal(12,0) | Número da GSP |
| 2 | nrogrpcntcontabil | int | Código do grupo de conta contábil |
| 3 | nmegrpcntcontabil | string | Grupo de conta contábil (Assistência à Saúde, Programa de Promoção a Saúde...) |
| 4 | anopagamento | int | Ano do pagamento |
| 5 | mespagamento | int | Mês do pagamento |
| 6 | anoentrada | int | Ano de entrada |
| 7 | mesentrada | int | Mês de entrada |
| 8 | anoatendimento | int | Ano do atendimento |
| 9 | mesatendimento | int | Mês do atendimento |
| 10 | vlrtotapropriacao | decimal(19,4) | Valor total de apropriação |
| 11 | vlrtotglosa | decimal(20,4) | Valor total de glosa |
| 12 | vlrtotparticipacao | decimal(19,4) | Valor total de participação |
| 13 | vlrtotpagar | decimal(19,4) | Valor total a pagar |

## Amostra de dados (2 linhas)

| nrogsp | nmegrpcntcontabil | mespagamento | mesatendimento | vlrtotapropriacao | vlrtotpagar |
|---|---|---|---|---|---|
| 2352143716 | Assistência à Saúde | 7 | 3 | 1220.6200 | 1220.6200 |
| 2306841182 | Programa de Promoção a Saúde | 10 | 8 | 634.8000 | 634.8000 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `vlrtotpagar` = apropriação − glosa − participação (aproximadamente).

## Consultas de referência

```sql
-- Quitados por grupo contábil e mês de pagamento
SELECT anopagamento, mespagamento, nmegrpcntcontabil, SUM(vlrtotpagar) AS total
FROM prata.report107_quitados
WHERE anopagamento = 2026
GROUP BY anopagamento, mespagamento, nmegrpcntcontabil
ORDER BY anopagamento, mespagamento, total DESC;
```
