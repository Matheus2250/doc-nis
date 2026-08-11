# faturamento_consolidado

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Faturamento consolidado no nível de **item de GSP** (Guia de Solicitação de
Pagamento) quitatada: despesas pagas com dados completos de atendimento,
procedimento, beneficiário, plano, prestador, conveniada e autorização.
Tabela principal de análise de custos assistenciais. ~100 mil linhas (2026).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrogsp | decimal(12,0) | Número da GSP |
| 2 | nrofolha | int | Número da folha |
| 3 | nroitem | int | Número do item |
| 4 | nrotpoitem | decimal(12,0) | Tipo do item |
| 5 | nroitemexterno | int | Número do item externo |
| 6 | nrolotecontratado | decimal(12,0) | Lote do contratado |
| 7 | nroprotocolo | int | Número do protocolo |
| 8 | nrolote | bigint | Número do lote |
| 9 | nrogspcontratado | varchar | GSP do contratado |
| 10 | nrogspvinculada | decimal(10,0) | GSP vinculada |
| 11 | codviaacesso | string | Código da via de acesso |
| 12 | codusox | string | Código de uso (ex.: V) |
| 13 | nroguiafinalizada | bigint | Número da guia finalizada |
| 14 | dtaquitada | timestamp | Data de quitação do item |
| 15 | dtabasecalculo | timestamp | Data base do cálculo |
| 16 | dtaatendimento | timestamp | Data do atendimento |
| 17 | dtaentrada | timestamp | Data de entrada da remessa |
| 18 | anomes | int | Ano-mês (AAAAMM) de referência |
| 19 | nroservico | bigint | Código do serviço/procedimento |
| 20 | nrotpogsp | int | Tipo da GSP |
| 21 | nmeservico | string | Nome do serviço/procedimento |
| 22 | nrogrpsip | int | Código do grupo SIP |
| 23 | nmegrpsip | string | Grupo SIP (ex.: OPME, Terapias) |
| 24 | nrosubgrpsip | int | Código do subgrupo SIP |
| 25 | nmesubgrpsip | string | Subgrupo SIP (ex.: OPME_Diversos, Psicologia) |
| 26 | qtdinformada | integer | Quantidade informada |
| 27 | qtdpaga | integer | Quantidade paga |
| 28 | vlrtotalinformadoprestador | decimal(19,4) | Valor total informado pelo prestador |
| 29 | vlrcalculado | decimal(19,4) | Valor calculado/pago |
| 30 | vlrglosa | decimal(20,4) | Valor da glosa |
| 31 | vlrparticipacao | decimal(19,4) | Valor da participação (coparticipação) |
| 32 | nroinscricao | int | Inscrição do beneficiário |
| 33 | seqcliente | int | Sequencial do cliente na família |
| 34 | idcliente | string | Id composto "nroinscricao-seqcliente" |
| 35 | nrocartao | decimal(16,0) | Número da carteira |
| 36 | sglsexo | string | Sexo (M/F) |
| 37 | faixaetaria | string | Faixa etária (ex.: "DE 59 ANOS OU MAIS") |
| 38 | idade | int | Idade na data de referência |
| 39 | nroua | int | Código da Unidade de Atendimento |
| 40 | ua | string | Sigla/UF da Unidade de Atendimento |
| 41 | nroplano | int | Código do plano |
| 42 | nmeplano | string | Nome do plano |
| 43 | ufbeneficiario | string | UF do beneficiário |
| 44 | nrocidadebeneficiario | int | Código da cidade do beneficiário |
| 45 | cidadebeneficiario | string | Cidade do beneficiário |
| 46 | nrocontratado | int | Código do prestador contratado |
| 47 | nmecontratado | string | Nome do prestador |
| 48 | nroconveniada | int | Código da conveniada |
| 49 | sglconveniada | string | Sigla da conveniada |
| 50 | ufprestador | string | UF do prestador |
| 51 | nrocidadeprestador | int | Código da cidade do prestador |
| 52 | cidadeprestador | string | Cidade do prestador |
| 53 | idmf | string | CNPJ/CPF do prestador (id da matriz/filial) |
| 54 | nmefantasia | string | Nome fantasia do prestador |
| 55 | desclasse | string | Classe do prestador |
| 56 | nmegrpeconomico | string | Grupo econômico do prestador |
| 57 | autorizacao | decimal(11,0) | Número da autorização |
| 58 | tpoaut | string | Tipo da autorização (Mãe, Filha...) |
| 59 | nrosenhaautorizacao | decimal(11,0) | Senha da autorização |
| 60 | nrosenhaautorizacaomae | decimal(11,0) | Senha da autorização mãe |
| 61 | nrotpointernacao_reg | int | Tipo de internação (registro) |
| 62 | tpointernacao_reg | string | Tipo de internação descrição (Clinica, Cirúrgica...) |
| 63 | nrotpointernacao_fat | int | Tipo de internação (faturamento) |
| 64 | tpointernacao_fat | string | Tipo de internação descrição (faturamento) |
| 65 | nroregimeinternacao_reg | int | Regime de internação (registro) |
| 66 | regimeinternacao_reg | string | Regime de internação descrição |
| 67 | nroregimeinternacao_fat | int | Regime de internação (faturamento) |
| 68 | regimeinternacao_fat | string | Regime de internação descrição (faturamento) |
| 69 | nrocarateratedimento_reg | int | Caráter do atendimento (registro) |
| 70 | carateratendimento_reg | string | Caráter (ATENDIMENTO ELETIVO, URGÊNCIA...) |
| 71 | nrocarateratedimento_fat | varchar | Caráter do atendimento (faturamento) |
| 72 | carateratendimento_fat | string | Caráter do atendimento descrição (faturamento) |
| 73 | nrotpoacomodacao_reg | int | Tipo de acomodação (registro) |
| 74 | acomodacao_reg | string | Acomodação (Apartamento Simples, Enfermaria...) |
| 75 | nrotpoacomodacao_fat | int | Tipo de acomodação (faturamento) |
| 76 | acomodacao_fat | string | Acomodação descrição (faturamento) |
| 77 | codcid1 | string | CID primário |
| 78 | codcid2 | string | CID secundário |
| 79 | nrocbosolicitante | int | CBO do solicitante |
| 80 | descbosolicitante | string | Descrição do CBO do solicitante |
| 81 | nrocboexecutante | int | CBO do executante |
| 82 | descboexecutante | string | Descrição do CBO do executante |
| 83 | tabela | string | Origem (GUIA_QUITADA, PPE_GUIA_QUITADA...) |
| 84 | year | int | Ano do faturamento |

## Amostra de dados (2 linhas)

| anomes | nmeservico | vlrcalculado | nroinscricao | nmeplano | sglconveniada | desclasse |
|---|---|---|---|---|---|---|
| 202707 | NUCLEOFLEX - 308L | 68750.0000 | 1193063 | GEAPSAUDE II | MT | FORNECEDORES DIVERSOS |
| 202707 | SESSÃO DE PSICOTERAPIA INDIVIDUAL POR PSICÓLOGO | 43.0000 | 1230966 | GEAPSAUDE II | FUB | CLINICA - P. JURÍDICA |

## Observações

- O `year`/`anomes` do registro refere-se ao mês de quitação/faturamento; a
  `dtaquitada` pode ser anterior (reprocessamentos).
- Campos `_reg` = informados no registro/autorização; `_fat` = no faturamento.
- `vlrparticipacao` = coparticipação do beneficiário sobre o valor.
- OPME presente com `nmegrpsip = OPME` e `nrogrpsip = 96`.
- Coluna 1 não retornada pelo DESCRIBE (neste caso a própria `nrogsp` aparece).

## Consultas de referência

```sql
-- Despesa por grupo SIP e mês
SELECT anomes, nmegrpsip, SUM(vlrcalculado) AS total
FROM prata.faturamento_consolidado
WHERE anomes >= 202601
GROUP BY anomes, nmegrpsip
ORDER BY anomes, total DESC;

-- Top prestadores por valor pago
SELECT nrocontratado, nmefantasia, SUM(vlrcalculado) AS total
FROM prata.faturamento_consolidado
WHERE year = 2026
GROUP BY nrocontratado, nmefantasia
ORDER BY total DESC
LIMIT 20;

-- Sinistralidade por faixa etária
SELECT faixaetaria, COUNT(*) AS eventos, SUM(vlrcalculado) AS despesa
FROM prata.faturamento_consolidado
WHERE year = 2026
GROUP BY faixaetaria
ORDER BY despesa DESC;
```
