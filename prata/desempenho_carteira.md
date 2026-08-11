# desempenho_carteira

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Desempenho financeiro da carteira por beneficiário × competência: contribuições
geradas/pagas, per capita, participação (coparticipação), parcelamentos/encargos,
despesas assistenciais avisadas (sinistralidade) e glosas, com dados demográficos
do beneficiário (idade, faixa etária, UF, plano). Base para análises de
sinistralidade, receita vs. despesa e resultado por vida.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroinscricao | bigint | Número de inscrição (coluna 1, não retornada pelo DESCRIBE) |
| 2 | seqcliente | int | Sequencial do cliente na família (legado) |
| 3 | cod_ts | double | Código interno do beneficiário no TopSaúde |
| 4 | cod_entidade_ts | double | Código unificado da entidade no TopSaúde |
| 5 | situacao | string | Situação cadastral na competência (ATIVO, APOSENTADO...) |
| 6 | vinculo | string | Descrição do vínculo contratual |
| 7 | nroconveniada | bigint | Código da conveniada/patrocinadora |
| 8 | sglconveniada | string | Sigla da conveniada |
| 9 | ufua | string | UF da Unidade de Atendimento |
| 10 | ufbeneficiarioatual | string | UF de residência atual do beneficiário |
| 11 | nroinscoresponsavel | bigint | Inscrição do responsável (quando aplicável) |
| 12 | tipo_vinculo | string | Tipo de vínculo (TITULAR, DEPENDENTE, AGREGADO) |
| 13 | nroplano | int | Código do plano contratado |
| 14 | nmeplano | string | Nome do plano |
| 15 | sexo | string | Sexo do beneficiário |
| 16 | idade | double | Idade na competência |
| 17 | desfxaidade | string | Descrição da faixa etária (ex.: "44 a 48", ">= 59") |
| 18 | competencia | date | Primeiro dia do mês de referência |
| 19 | total_contrib_geradas | decimal(18,2) | Contribuições geradas |
| 20 | total_contrib_paga | decimal(18,2) | Contribuições pagas |
| 21 | total_parcelamento_encargos | decimal(18,2) | Parcelamentos e encargos |
| 22 | total_percapita_geradas | decimal(18,2) | Per capita gerado |
| 23 | total_percapita_pago | decimal(18,2) | Per capita pago |
| 24 | total_participacao_geradas | decimal(18,2) | Participação (coparticipação) gerada |
| 25 | total_participacao_paga | decimal(18,2) | Participação paga |
| 26 | total_despesas_avisada | decimal(18,2) | Despesas assistenciais avisadas (sinistralidade) |
| 27 | total_glosas | decimal(18,2) | Glosas aplicadas |
| 28 | total_participacao_despesas | decimal(18,2) | Participação nas despesas |
| 29 | vidas | int | Quantidade de vidas associadas (métrica/indicador) |
| 30 | dtacancelamento | timestamp | Data de cancelamento do beneficiário (quando houver) |

## Amostra de dados (2 linhas)

| nroinscricao | situacao | nmeplano | sexo | idade | competencia | total_contrib_geradas | total_contrib_paga | total_despesas_avisada | total_glosas |
|---|---|---|---|---|---|---|---|---|---|
| 1358668 | ATIVO | GEAP BASIC I PA | MASCULINO | 48.0 | 2026-06-01 | 222.47 | 222.47 | (nulo) | (nulo) |
| 1365248 | APOSENTADO | GEAP BASIC I PE AGREGADO | FEMININO | 69.0 | 2026-03-01 | 1190.26 | 1190.26 | 202.85 | 0.00 |

## Observações

- `nroinscricao` (coluna 1) não aparece no DESCRIBE, mas está nos dados.
- `competencia` é date (primeiro dia do mês) — filtrar por intervalo de meses.
- Despesas/glosas vêm nulas para beneficiários sem utilização na competência.
- `vidas` apareceu como 0 na amostra — validar uso antes de confiar no indicador.
- Sinistralidade por vida = `total_despesas_avisada` ÷ contribuições pagas.

## Consultas de referência

```sql
-- Sinistralidade por plano e competência
SELECT competencia, nmeplano,
       SUM(total_contrib_paga) AS receita,
       SUM(total_despesas_avisada) AS despesa,
       ROUND(SUM(total_despesas_avisada) / NULLIF(SUM(total_contrib_paga), 0) * 100, 2) AS sinistralidade_pct
FROM prata.desempenho_carteira
WHERE competencia >= DATE '2026-01-01'
GROUP BY competencia, nmeplano
ORDER BY competencia, nmeplano;

-- Resultado por beneficiário na competência
SELECT nroinscricao, nmeplano,
       total_contrib_paga + total_percapita_pago + total_participacao_paga AS receita_total,
       total_despesas_avisada AS despesa
FROM prata.desempenho_carteira
WHERE competencia = DATE '2026-03-01';
```
