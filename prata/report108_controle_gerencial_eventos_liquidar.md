# report108_controle_gerencial_eventos_liquidar

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Relatório 108 — controle gerencial de eventos a liquidar: eventos (GSP) em
aberto com valores de apropriação, glosa, participação e a pagar, prazos de
pagamento (data máxima de pagamento), idade do saldo e segregação de
beneficiários. Usada para acompanhar o passivo de eventos a liquidar.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | ano | int | Ano do aviso |
| 2 | mes | int | Mês do aviso |
| 3 | grupo natureza juridica | string | Grupo de natureza jurídica |
| 4 | identificacao contratante | string | Identificação do contratante |
| 5 | nome razao social prestador | string | Razão social do prestador |
| 6 | tipo prestador | string | Tipo (J/F) |
| 7 | numero do protocolo | bigint | Número do protocolo |
| 8 | tipo de documento | int | Tipo de documento |
| 9 | numero do documento | decimal(12,0) | Número do documento (GSP) |
| 10 | grupo conta contábil | string | Grupo de conta contábil |
| 11 | data emissao | timestamp | Data de emissão |
| 12 | data aviso | timestamp | Data do aviso |
| 13 | data do vencimento | date | Data do vencimento |
| 14 | valor apropriacao | decimal(19,4) | Valor de apropriação |
| 15 | valor glosa | decimal(20,4) | Valor da glosa |
| 16 | valor participacao | decimal(19,4) | Valor da participação |
| 17 | valor pagar | decimal(19,4) | Valor a pagar |
| 18 | valor dos impostos retidos | bigint | Impostos retidos |
| 19 | data do pagamento | bigint | Data do pagamento |
| 20 | numero do prestador | int | Código do prestador |
| 21 | nome do titular | string | Nome do titular |
| 22 | nome do usuario | string | Nome do usuário |
| 23 | pessoa fisica ou juridica | string | Física/Jurídica |
| 24 | tipo cobertura do plano | int | Tipo de cobertura do plano |
| 25 | idade de saldo vinculação | string | Idade do saldo (A Vencer, Vencido 31 a 60...) |
| 26 | numero da ua - prestador | int | Código da UA do prestador |
| 27 | sglestado - prestador | string | UF do prestador |
| 28 | numero do plano | int | Código do plano |
| 29 | data inicio importacao | timestamp | Início da importação |
| 30 | data fim importacao | timestamp | Fim da importação |
| 31 | data entrega guia fisica | timestamp | Entrega da guia física |
| 32 | contratadocontratoid | bigint | Id do contratado |
| 33 | nrotpoguia | int | Tipo de guia (código) |
| 34 | descricaotipoguia | string | Tipo de guia (12-SP/SADT...) |
| 35 | idguia_g | bigint | Id da guia G |
| 36 | idguia_gx | bigint | Id da guia GX |
| 37 | idguia_ga | bigint | Id da guia GA |
| 38 | segregação de beneficiários | string | Segregação (BENEFICIÁRIOS PRÓPRIOS...) |
| 39 | idguiax | bigint | Id da guia X |
| 40 | estado beneficiario | string | UF do beneficiário |
| 41 | dataimp | timestamp | Data de importação |
| 42 | nroprazopagamento | int | Prazo de pagamento (dias) |
| 43 | data máxima pgto | date | Data máxima de pagamento |
| 44 | idade de saldo financeiro | string | Idade do saldo financeiro (vlrVencidoMais120...) |

## Amostra de dados (2 linhas)

| numero do documento | nome razao social prestador | valor apropriacao | valor pagar | nroprazopagamento | data máxima pgto | idade de saldo financeiro |
|---|---|---|---|---|---|---|
| 2131981695 | ANDREA CARLA DOS SANTOS PESSOA | 110.0000 | 110.0000 | 90 | 2021-04-08 | vlrVencidoMais120 |
| 2133518214 | FLEURY S.A. | 349.3200 | 349.3200 | 90 | 2021-04-18 | vlrVencidoMais120 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Colunas com espaços/acentos (layout de relatório) — usar aspas duplas nos
  selects.
- `idade de saldo financeiro` é um rótulo em formato de código
  (ex.: "vlrVencidoMais120") — validar dicionário.

## Consultas de referência

```sql
-- Passivo a liquidar por grupo contábil
SELECT "grupo conta contábil", COUNT(*) AS eventos, SUM("valor pagar") AS total
FROM prata.report108_controle_gerencial_eventos_liquidar
WHERE "data do pagamento" IS NULL
GROUP BY 1
ORDER BY total DESC;
```
