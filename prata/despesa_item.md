# despesa_item

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Despesas assistenciais no nível de **item de procedimento** (remessa/GSP):
procedimentos realizados por prestador e beneficiário, com quantidades e valores
solicitados/pagos/glosados, CBO/CRM do solicitante e dados demográficos.
É a base para análises de utilização, custos assistenciais e glosas por
procedimento/prestador.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | uf | string | UF (coluna 1, não retornada pelo DESCRIBE) |
| 2 | nroremessa | int | Número da remessa ou lote de faturamento |
| 3 | situacao_remessa | string | Descrição da situação atual da remessa |
| 4 | nrocontratado | int | Código numérico do prestador contratado |
| 5 | nmecontratado | string | Nome oficial do contratado/prestador |
| 6 | nmefantasia | string | Nome fantasia do prestador |
| 7 | classe | string | Classe do contratado (ex.: LABORATORIO) |
| 8 | dtaentrada | string | Data de entrada da remessa ou documento |
| 9 | data_emissao | timestamp | Data de emissão da guia ou remessa |
| 10 | nrotpogsp | int | Tipo da Guia de Solicitação de Pagamento (GSP) |
| 11 | ind_uso | string | Indicador de uso da remessa (ex.: Apresentação, Recurso) |
| 12 | nrogsp | decimal(20,0) | Número da Guia de Solicitação de Pagamento (GSP) |
| 13 | cod_ts_conta | decimal(38,18) | Código interno da conta no TopSaúde |
| 14 | num_associado | string | Número da carteira do associado |
| 15 | cod_grupo_estatistico | string | Código do grupo estatístico do procedimento |
| 16 | cod_procedimento | string | Código do procedimento realizado |
| 17 | nmeservico | string | Nome descritivo do serviço ou procedimento |
| 18 | dat_realizacao | timestamp | Data em que o procedimento foi realizado |
| 19 | qtdsolicitada | decimal(14,4) | Quantidade solicitada do item |
| 20 | qtdpaga | decimal(14,4) | Quantidade aprovada/paga do item |
| 21 | qtd_glosa | decimal(14,4) | Quantidade glosada (solicitada − paga) |
| 22 | vlrtotalinformadoprestador | decimal(19,4) | Valor total informado pelo prestador |
| 23 | vlrcalculado | decimal(19,4) | Valor calculado pelo sistema |
| 24 | vlrglosa | decimal(20,4) | Valor da glosa aplicada |
| 25 | sglconveniada | string | Sigla da conveniada associada |
| 26 | nrocbosolicitante | int | Código CBO do profissional solicitante |
| 27 | crm_solicitante | string | Número do CRM e UF do profissional solicitante |
| 28 | nroinscricao | int | Número de inscrição legado do titular associado |
| 29 | seqcliente | int | Sequencial do cliente na família |
| 30 | idade | bigint | Idade calculada na data de realização |
| 31 | sglsexo | string | Sigla do sexo (M/F) |

## Amostra de dados (2 linhas)

| uf | nroremessa | nmecontratado | num_associado | cod_procedimento | nmeservico | qtdsolicitada | qtdpaga | vlrcalculado | vlrglosa |
|---|---|---|---|---|---|---|---|---|---|
| RR | 7191022 | HEMOLAB LABORATORIO DE ANALISES CLINICAS LTDA | 901012394120070 | 40305465 | PARATORMÔNIO - PTH OU FRAÇÃO (CADA) | 1.0000 | 1.0000 | 83.2700 | 0.0000 |
| RR | 7191022 | HEMOLAB LABORATORIO DE ANALISES CLINICAS LTDA | 901012394120070 | 40301087 | ÁCIDO FÓLICO, PESQUISA E/OU DOSAGEM NOS ERITRÓCITOS | 1.0000 | 1.0000 | 34.7400 | 0.0000 |

## Observações

- `uf` (coluna 1) não aparece no DESCRIBE, mas está nos dados — pode ser partição.
- `qtd_glosa` = `qtdsolicitada` − `qtdpaga`; `vlrglosa` = valor correspondente.
- `cod_procedimento` é o código do procedimento (tabela de procedimentos
  médicos/hospitalares); `nmeservico` traz a descrição.
- `dtaentrada` é string — converter quando necessário.

## Consultas de referência

```sql
-- Top procedimentos por valor pago (mês)
SELECT cod_procedimento, nmeservico, COUNT(*) AS qtd_itens,
       SUM(vlrcalculado) AS total_pago
FROM prata.despesa_item
WHERE dat_realizacao >= TIMESTAMP '2026-07-01'
GROUP BY cod_procedimento, nmeservico
ORDER BY total_pago DESC
LIMIT 20;

-- Glosa por prestador
SELECT nrocontratado, nmecontratado,
       SUM(qtdsolicitada) AS qtd_solicitada,
       SUM(qtdpaga) AS qtd_paga,
       SUM(vlrglosa) AS total_glosa
FROM prata.despesa_item
GROUP BY nrocontratado, nmecontratado
ORDER BY total_glosa DESC
LIMIT 20;
```
