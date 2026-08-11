# receita_historico_calculo

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Histórico de cálculo de receita por beneficiário × competência: contribuição,
per capita e participação cobradas e integrais, com remuneração, faixa,
vínculo, plano, custeio, liminar e convênio. Par de `arrecadacao_historico_calculo_cliente` — mesma semântica, com vínculo/beneficiário detalhado.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroinscricao | int | Inscrição do beneficiário |
| 2 | seqcliente | int | Sequencial do cliente |
| 3 | matricula | string | Matrícula |
| 4 | codupag | varchar | Código da unidade de pagamento |
| 5 | tipobeneficiario | string | Tipo (TITULAR, DEPENDENTE) |
| 6 | nome_beneficiario | string | Nome do beneficiário |
| 7 | sglsexo | string | Sexo (M/F) |
| 8 | nrovinculo | int | Código do vínculo |
| 9 | vinculo | string | Vínculo (TITULAR, CONJUGE...) |
| 10 | fonteremuneracao | string | Fonte da remuneração (CLIE...) |
| 11 | vlrremuneracao | decimal | Valor da remuneração |
| 12 | desfxaremuneracao | string | Faixa de remuneração (ex.: "2.500,00 A 2.999,99") |
| 13 | idade | int | Idade |
| 14 | desfxaidade | string | Faixa etária (ex.: ">= 59") |
| 15 | ano | int | Ano da competência |
| 16 | mes | int | Mês da competência |
| 17 | competencia | date | Competência (primeiro dia do mês) |
| 18 | nrosituacao | int | Código da situação |
| 19 | dessituacao | string | Situação (APOSENTADO...) |
| 20 | nroplano | int | Código do plano |
| 21 | desplano | string | Nome do plano |
| 22 | nmetipohstbeneficiario | string | Tipo de histórico (MENSAL...) |
| 23 | descusteio | string | Tipo de custeio (CO-PATROCINADO...) |
| 24 | nroliminarcliente | int | Código da liminar do cliente |
| 25 | nrovldcusteioliminiar | int | Vigência do custeio com liminar |
| 26 | destpocusteiocobrado | string | Tipo de custeio cobrado |
| 27 | nrovldcusteio | int | Vigência do custeio |
| 28 | destpocusteiointegral | string | Custeio integral (ex.: "Resolução CONAD 342/2018...") |
| 29 | nrouaproprietario | int | Código da UA proprietária |
| 30 | ua_proprietaria | string | Sigla da UA proprietária |
| 31 | nroconveniada | int | Código da conveniada |
| 32 | sglconveniada | string | Sigla da conveniada |
| 33 | nmeconveniada | string | Nome da conveniada |
| 34 | nrogrpconveniada | int | Código do grupo de conveniada |
| 35 | sglgrpconveniada | string | Sigla do grupo |
| 36 | nmegrpconveniada | string | Nome do grupo |
| 37 | mescobranca | int | Mês de cobrança |
| 38 | anocobranca | int | Ano de cobrança |
| 39 | mesanocobranca | string | "MM/AAAA" da cobrança |
| 40 | contrib_cobrada | decimal(18,2) | Contribuição cobrada |
| 41 | contrib_integral | decimal(18,2) | Contribuição integral |
| 42 | percapita_cobrada | decimal(18,2) | Per capita cobrado |
| 43 | percapita_integral | decimal(18,2) | Per capita integral |
| 44 | participacao_cobrada | decimal(18,2) | Participação cobrada |
| 45 | participacao_integral | decimal(18,2) | Participação integral |
| 46 | total_cobrado | decimal(18,2) | Total cobrado |
| 47 | vlrplano | decimal(18,2) | Valor do plano |
| 48 | data_atualizacao | timestamp | Data de atualização |
| 49 | usuario | string | Usuário da atualização |

## Amostra de dados (2 linhas)

| competencia | nome_beneficiario | dessituacao | desfxaremuneracao | contrib_cobrada | percapita_cobrada | total_cobrado | sglconveniada |
|---|---|---|---|---|---|---|---|
| 2020-04-01 | CARLOS ALBERTO SCHUMANN | APOSENTADO | 2.500,00 A 2.999,99 | 1092.3900 | 221.1800 | 1313.5700 | EXDATAPREV |
| 2020-04-01 | ELIZETE GUIMARAES SCHUMANN | APOSENTADO | 2.500,00 A 2.999,99 | 1092.3900 | 221.1800 | 1313.5700 | EXDATAPREV |

## Observações

- Uma linha por beneficiário (inclui dependentes) — enquanto
  `arrecadacao_historico_calculo_cliente` agrega por cliente.
- `competencia` é date (primeiro dia do mês).
- Tabela grande (~290 MB scan na amostra) — filtrar por competência.
- `nrovldcusteio` = vigência da resolução de custeio (ex.: 131 = CONAD 342/2018).

## Consultas de referência

```sql
-- Receita total por competência e plano
SELECT competencia, desplano, SUM(total_cobrado) AS receita
FROM prata.receita_historico_calculo
WHERE competencia >= DATE '2026-01-01'
GROUP BY competencia, desplano
ORDER BY competencia, receita DESC;

-- Distribuição por situação
SELECT dessituacao, COUNT(DISTINCT nroinscricao || '-' || seqcliente) AS beneficiarios
FROM prata.receita_historico_calculo
WHERE competencia = DATE '2026-06-01'
GROUP BY dessituacao
ORDER BY beneficiarios DESC;
```
