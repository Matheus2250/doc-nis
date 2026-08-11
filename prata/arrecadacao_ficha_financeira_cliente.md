# arrecadacao_ficha_financeira_cliente

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Ficha financeira de arrecadação por cliente/beneficiário: registra as cobranças de
contribuições (mensalidades) por plano, mês e receita, com situação da cobrança,
valores cobrados/recebidos, vencimento e dados de lançamento. É a base para
análises de arrecadação, inadimplência e recebimento da operadora.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroinscricao | integer | Número de inscrição do beneficiário/cliente |
| 2 | ano | int | Ano de referência da cobrança |
| 3 | mes | int | Mês de referência da cobrança |
| 4 | nroplano | int | Código identificador do plano de saúde |
| 5 | nmeplano | string | Nome oficial do plano de saúde |
| 6 | nroreceita | int | Código identificador da receita |
| 7 | desreceita | string | Descrição textual da receita |
| 8 | nrositcobranca | int | Número da situação da cobrança |
| 9 | nmesitcobranca | string | Nome ou descrição da situação da cobrança |
| 10 | nroconveniada | int | Número da conveniada associada |
| 11 | nrocusteio | int | Número ou código do custeio |
| 12 | descusteio | string | Descrição do custeio |
| 13 | nrotipocobranca | int | Número do tipo de cobrança |
| 14 | vlrcobranca | decimal(19,4) | Valor original da cobrança |
| 15 | vlrrecebido | decimal(19,4) | Valor efetivamente recebido |
| 16 | dtapagamento | timestamp | Data em que o pagamento foi realizado |
| 17 | nrocobranca | decimal(17,0) | Número identificador da cobrança |
| 18 | anocobranca | int | Ano em que a cobrança foi gerada |
| 19 | mescobranca | int | Mês em que a cobrança foi gerada |
| 20 | nroocorrencia | int | Número da ocorrência da cobrança |
| 21 | dtavencimento | timestamp | Data de vencimento da cobrança |
| 22 | dtaatualizacao | timestamp | Data da última atualização do registro |
| 23 | userid | decimal(11,0) | Identificador ou CPF do usuário responsável pela transação |
| 24 | usuario | string | Nome do usuário responsável |
| 25 | dtalancamento | timestamp | Data de lançamento da cobrança |

## Amostra de dados (3 linhas)

| nroinscricao | ano | mes | nmeplano | desreceita | nmesitcobranca | vlrcobranca | vlrrecebido | dtapagamento |
|---|---|---|---|---|---|---|---|---|
| 365117 | 2020 | 9 | GEAPSAUDE II | Contribuição | CONSIGNADO | 166.0000 | 166.0000 | 2020-10-10 00:00:00.000 |
| 365117 | 2020 | 9 | GEAPSAUDE II | Diferença de Contribuição | CANCELADO | 1143.3200 | (nulo) | (nulo) |
| 365117 | 2020 | 9 | GEAPSAUDE II | Per Capita Copatrocinado | CONSIGNADO | 168.9700 | 168.9700 | 2020-10-10 00:00:00.000 |

## Observações

- A coluna `nroinscricao` (primeira da tabela) não é retornada pelo comando
  `DESCRIBE`, mas está presente nos dados consultados.
- Cobranças canceladas (ex.: `CANCELADO`) ficam com `vlrrecebido`, `dtapagamento`
  nulos.
- Exemplos de valores: `nmeplano = GEAPSAUDE II`, `descusteio = CO-PATROCINADO`,
  `nmesitcobranca = CONSIGNADO / CANCELADO`.
- Registros de exemplo datam de 2020 (período de cobertura da base a confirmar).

## Consultas de referência

```sql
-- Resumo de arrecadação por mês/plano
SELECT ano, mes, nmeplano,
       SUM(vlrcobranca) AS total_cobrado,
       SUM(vlrrecebido) AS total_recebido
FROM prata.arrecadacao_ficha_financeira_cliente
GROUP BY ano, mes, nmeplano
ORDER BY ano, mes;

-- Inadimplência: cobranças vencidas sem recebimento
SELECT * FROM prata.arrecadacao_ficha_financeira_cliente
WHERE vlrrecebido IS NULL AND dtavencimento < CURRENT_TIMESTAMP;
```
