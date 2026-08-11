# arrecadacao_historico_calculo_cliente

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Histórico mensal do cálculo da arrecadação por cliente (titular/dependente): registra
a competência (AAAAMM), vínculo, plano, tipo e faixa de custeio, e os valores de
contribuição, per capita e participação — cobrados e integrais — que compõem o
cálculo do plano de cada beneficiário. Contém também informação de liminar (regras
judiciais que alteram o custeio cobrado) e faixa de remuneração do titular.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroinscricao | integer | Número de inscrição do beneficiário/cliente |
| 2 | seqcliente | int | Número sequencial do cliente (titular e dependente) |
| 3 | nmecliente | string | Nome completo da pessoa ou beneficiário |
| 4 | desvinculo | string | Descrição do vínculo do beneficiário |
| 5 | descusteio | string | Descrição do custeio |
| 6 | nmeplano | string | Nome oficial do plano de saúde |
| 7 | nmetipohstbeneficiario | string | Descrição do tipo de histórico do beneficiário |
| 8 | idade | int | Idade do beneficiário no momento do cálculo |
| 9 | mescobranca | int | Mês de cobrança |
| 10 | anocobranca | int | Ano de cobrança |
| 11 | nroliminarcliente | int | Número da liminar associada ao cliente, se houver |
| 12 | competencia | int | Competência calculada no formato AAAAMM |
| 13 | sglconveniada | string | Sigla da conveniada |
| 14 | destpocusteiocobrado | string | Descrição do tipo de custeio efetivamente cobrado (considerando regras de liminar) |
| 15 | destpocusteiointegral | string | Descrição completa do tipo de custeio integral com cargo, quando aplicável |
| 16 | desfxaremuneracao | string | Descrição da faixa de remuneração |
| 17 | vlrcontribuicao | decimal(19,4) | Valor da contribuição cobrada |
| 18 | vlrcontribuicaointegral | decimal(19,4) | Valor da contribuição integral |
| 19 | vlrpercapita | decimal(19,4) | Valor per capita cobrado |
| 20 | vlrpercapitaintegral | decimal(19,4) | Valor per capita integral |
| 21 | vlrparticipacao | decimal(19,4) | Valor de participação cobrado |
| 22 | vlrparticipacaointegral | decimal(19,4) | Valor de participação integral |
| 23 | vlrplano | decimal(20,4) | Valor total do plano calculado (contribuição integral + per capita integral) |
| 24 | usuario | string | Nome do usuário responsável pela atualização no sistema |
| 25 | dtaatualizacao | timestamp | Data da última atualização do registro |

## Amostra de dados (2 linhas)

| nroinscricao | nmecliente | desvinculo | idade | competencia | sglconveniada | desfxaremuneracao | vlrcontribuicao | vlrpercapita | vlrparticipacao | vlrplano |
|---|---|---|---|---|---|---|---|---|---|---|
| 11 | JOROZINA DA CONCEICAO | TITULAR | 77 | 202111 | MS | 4.000,00 A 5.499,99 | 1452.9600 | 137.0900 | 0.0000 | 1590.0500 |
| 12 | AURISTELA MARIA SILVA | TITULAR | 81 | 202007 | MS | 4.000,00 A 5.499,99 | 1341.2000 | 137.0900 | 429.0000 | 1478.2900 |

## Observações

- A coluna `nroinscricao` (primeira da tabela) não é retornada pelo comando
  `DESCRIBE`, mas está presente nos dados consultados.
- `destpocusteiocobrado` pode diferir de `destpocusteiointegral` quando há liminar —
  o cobrado segue a regra judicial, o integral é o valor cheio.
- `competencia` é a chave temporal no formato AAAAMM (ex.: 202105, 202111).
- O custeio é definido por resoluções anuais (ex.: "Resolução CONAD 483/2020 -
  CUSTEIO 2021"), visíveis em `destpocusteiointegral`.
- `vlrplano` = contribuição integral + per capita integral (não inclui participação).

## Consultas de referência

```sql
-- Evolução do custeio de um beneficiário
SELECT competencia, nmeplano, descusteio, desfxaremuneracao,
       vlrcontribuicao, vlrpercapita, vlrparticipacao, vlrplano
FROM prata.arrecadacao_historico_calculo_cliente
WHERE nroinscricao = '123456'
ORDER BY competencia;

-- Beneficiários com liminar (custeio cobrado difere do integral)
SELECT nroinscricao, nmecliente, competencia, nroliminarcliente,
       destpocusteiocobrado, destpocusteiointegral
FROM prata.arrecadacao_historico_calculo_cliente
WHERE nroliminarcliente IS NOT NULL AND nroliminarcliente <> 0;
```
