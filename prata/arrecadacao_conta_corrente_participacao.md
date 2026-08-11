# arrecadacao_conta_corrente_participacao

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Lançamentos de participação em conta corrente (rubricas da Conta Corrente do
Participante/CCP) na arrecadação: valores por beneficiário, rubrica e mês de
referência (ex.: saldo anterior, contribuições, participações). Relaciona-se com
`arrecadacao_ficha_financeira_cliente` e `arrecadacao_historico_calculo_cliente`
pela chave `nroinscricao` + `seqcliente`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrocpfcliente | bigint | CPF do beneficiário |
| 2 | desplano | string | Nome do plano |
| 3 | descricao | string | Descrição do lançamento (ex.: SALDO ANTERIOR) |
| 4 | nrolancamento | int | Número do lançamento |
| 5 | ano | int | Ano do lançamento |
| 6 | mes | int | Mês do lançamento |
| 7 | nroinscricao | int | Inscrição do beneficiário (família) |
| 8 | seqcliente | int | Sequencial do cliente (0 = titular) |
| 9 | dtaprocessamento | timestamp | Data de processamento do lançamento |
| 10 | nrorubricaccp | int | Código da rubrica da CCP |
| 11 | codoperacao | string | Código da operação (ex.: D = débito) |
| 12 | hstcomplementar | string | Histórico complementar |
| 13 | vlrlancamento | decimal(19,4) | Valor do lançamento |
| 14 | nrodocumento | decimal(10,0) | Número do documento |
| 15 | nroprocessamento | int | Número do processamento |
| 16 | nroplano | int | Código do plano |
| 17 | nroconveniada | int | Código da conveniada |
| 18 | mesreferencia | int | Mês de referência |
| 19 | anoreferencia | int | Ano de referência |

## Amostra de dados (2 linhas)

| nrocpfcliente | desplano | descricao | nrolancamento | ano | mes | nroinscricao | seqcliente | nrorubricaccp | codoperacao | vlrlancamento | nroconveniada | mesreferencia | anoreferencia |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 41827554720 | GEAP CLASSICO | SALDO ANTERIOR | 293959756 | 2020 | 12 | 235225 | 0 | 1 | D | 0.0000 | 3 | 12 | 2020 |
| 41827554720 | GEAP SAUDE II | SALDO ANTERIOR | 293883189 | 2020 | 12 | 235225 | 0 | 1 | D | 191.1500 | 3 | 12 | 2020 |

## Observações

- Aproximadamente 244 milhões de linhas (contagem sem filtro).
- `nroinscricao` + `seqcliente` identificam o beneficiário; `mesreferencia` +
  `anoreferencia` identificam a competência.
- `codoperacao` usa códigos de 1 caractere (ex.: 'D' = débito) — validar
  dicionário antes de filtrar.

## Consultas de referência

```sql
-- Total por rubrica e competência
SELECT anoreferencia, mesreferencia, nrorubricaccp, COUNT(*) AS lancamentos,
       SUM(vlrlancamento) AS total
FROM prata.arrecadacao_conta_corrente_participacao
WHERE anoreferencia = 2020 AND mesreferencia = 12
GROUP BY anoreferencia, mesreferencia, nrorubricaccp
ORDER BY total DESC;
```
