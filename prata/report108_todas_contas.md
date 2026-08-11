# report108_todas_contas

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Relatório 108 (todas as contas): versão reduzida do controle gerencial de
contas, sem ids de guia, com valores de apropriação, glosa, participação,
impostos retidos, data de pagamento e idade do saldo. Layout de exportação de
relatório (colunas com espaços/acentos).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | ano | int | Ano |
| 2 | mes | int | Mês |
| 3 | grupo natureza juridica | string | Grupo de natureza jurídica |
| 4 | identificacao contratante | string | Identificação do contratante |
| 5 | nome razao social prestador | string | Razão social do prestador |
| 6 | numero do protocolo | bigint | Número do protocolo |
| 7 | tipo de documento | int | Tipo de documento |
| 8 | numero do documento | decimal(12,0) | Número do documento (GSP) |
| 9 | data emissao | timestamp | Data de emissão |
| 10 | data aviso | timestamp | Data do aviso |
| 11 | data do vencimento | date | Data do vencimento |
| 12 | valor apropriacao | decimal(19,4) | Valor de apropriação |
| 13 | valor glosa | decimal(20,4) | Valor da glosa |
| 14 | valor participacao | decimal(19,4) | Valor da participação |
| 15 | valor dos impostos retidos | decimal(19,4) | Impostos retidos |
| 16 | data do pagamento | real | Data do pagamento |
| 17 | numero do prestador | int | Código do prestador |
| 18 | nome do titular | string | Nome do titular |
| 19 | nome do usuario | string | Nome do usuário |
| 20 | pessoa fisica ou juridica | string | Física/Jurídica |
| 21 | tipo cobertura do plano | int | Tipo de cobertura do plano |
| 22 | idade do saldo | string | Idade do saldo (A Vencer...) |
| 23 | numero da ua | int | Código da UA |
| 24 | sglestado | string | UF |
| 25 | numero do plano | int | Código do plano |

## Amostra de dados (2 linhas)

| numero do documento | nome razao social prestador | valor apropriacao | valor participacao | data do pagamento | idade do saldo |
|---|---|---|---|---|---|
| 2346536463 | FLEURY S.A. | 3.4100 | 1.0200 | (nula) | A Vencer |
| 2346536463 | FLEURY S.A. | 24.3700 | 7.3100 | (nula) | A Vencer |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Colunas com espaços — usar aspas duplas nos selects.
- Uma GSP pode ter várias linhas (item de conta).

## Consultas de referência

```sql
-- Apropriação por prestador e mês
SELECT ano, mes, "nome razao social prestador", SUM("valor apropriacao") AS total
FROM prata.report108_todas_contas
WHERE ano = 2026
GROUP BY ano, mes, "nome razao social prestador"
ORDER BY ano, mes, total DESC
LIMIT 20;
```
