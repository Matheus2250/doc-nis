# conveniada

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela de referência de **conveniadas/patrocinadoras** (órgãos públicos e empresas
conveniadas ao plano): parâmetros do convênio como percentuais de participação
(conveniada/empregado), pisos e tetos de contribuição (incluindo variações para
pensionistas e modalidade "auto"), máscaras de matrícula, indicadores operacionais
e dados de contato. Referenciada pelas demais tabelas via `nroconveniada`/`sglconveniada`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroconveniada | integer | Código da conveniada (coluna 1, não retornada pelo DESCRIBE) |
| 2 | nroconvenio | int | Número do convênio |
| 3 | nrocontabilconveniada | int | Número contábil da conveniada |
| 4 | nmeconveniada | string | Nome completo da conveniada |
| 5 | codorgao | string | Código do órgão vinculado |
| 6 | pctconveniada | decimal(19,4) | Percentual de participação da conveniada |
| 7 | pctempregado | decimal(19,4) | Percentual de participação do empregado |
| 8 | piso | decimal(19,4) | Valor do piso aplicável |
| 9 | teto | decimal(19,4) | Valor do teto aplicável |
| 10 | pisofamiliar | decimal(19,4) | Valor do piso familiar |
| 11 | tetofamiliar | decimal(19,4) | Valor do teto familiar |
| 12 | stafolhapropria | int | Indicador de folha própria |
| 13 | sglcodorgao | string | Sigla do código do órgão |
| 14 | sglconveniada | string | Sigla da conveniada (ex.: EXDATAPREV, MS, INSS) |
| 15 | dtainibicao | timestamp | Data de inibição |
| 16 | dtaatualizacao | timestamp | Data da última atualização |
| 17 | userid | string | Usuário responsável |
| 18 | dtaconvenio | timestamp | Data de assinatura/início do convênio |
| 19 | tetofamiliarpensionista | decimal(19,4) | Teto familiar específico para pensionistas |
| 20 | pisofamiliarpensionista | decimal(19,4) | Piso familiar específico para pensionistas |
| 21 | pisopensionista | decimal(19,4) | Piso específico para pensionistas |
| 22 | tetopensionista | decimal(19,4) | Teto específico para pensionistas |
| 23 | percapitapensionista | decimal(19,4) | Valor per capita para pensionistas |
| 24 | pctpensionista | decimal(19,4) | Percentual para pensionistas |
| 25 | pisoauto | decimal(19,4) | Piso para modalidade auto |
| 26 | tetoauto | decimal(19,4) | Teto para modalidade auto |
| 27 | pisofamiliarauto | decimal(19,4) | Piso familiar para modalidade auto |
| 28 | tetofamiliarauto | decimal(19,4) | Teto familiar para modalidade auto |
| 29 | percapitaauto | decimal(19,4) | Valor per capita para modalidade auto |
| 30 | pctauto | decimal(19,4) | Percentual para modalidade auto |
| 31 | stapercapitaconv | int | Indicador de per capita por convênio |
| 32 | nrocgc | string | CNPJ da conveniada |
| 33 | stacontribuicao | int | Indicador de situação da contribuição |
| 34 | masmatricula | string | Máscara de matrícula padrão |
| 35 | masmatrpensionista | string | Máscara de matrícula para pensionistas |
| 36 | sglcontabilconveniada | string | Sigla contábil da conveniada |
| 37 | nrogrpconveniada | int | Número do grupo da conveniada |
| 38 | staespecial | int | Indicador de conveniada especial |
| 39 | stareciprocidade | int | Indicador de reciprocidade |
| 40 | stapossuipeculio | int | Indicador se possui pecúlio |
| 41 | nrotporegimejuridico | int | Código do tipo de regime jurídico |
| 42 | nrocntcontabildebito | string | Número da conta contábil de débito |
| 43 | masmatriculadependente | string | Máscara de matrícula para dependentes |
| 44 | stasomenteexameocupacional | int | Considera somente exame ocupacional |
| 45 | nrogrupoconvenio | int | Número do grupo de convênio |
| 46 | stadescentralizacaoplano | int | Indicador de descentralização de plano |
| 47 | staexibirprecadastro | boolean | Indicador de exibição de pré-cadastro |
| 48 | qtddiasaproveitamentocarencia | int | Dias para aproveitamento de carência |
| 49 | desemail | string | E-mail de contato da conveniada |
| 50 | database_pred | string | Data base preditiva ou de referência |

## Amostra de dados (2 linhas)

| nroconveniada | nmeconveniada | sglconveniada | nrogrpconveniada | nrocgc | staespecial | dtaconvenio |
|---|---|---|---|---|---|---|
| 0 | INAMPS | INAMPS | 198 | 29979143000330 | 1 | 1995-05-04 |
| 1 | EMPRESA DE TECNOLOGIA E INFORMAÇÕES DA PREVIDÊNCIA SOCIAL | EXDATAPREV | 1 | 42422253000101 | 0 | 1994-12-28 |

## Observações

- `nroconveniada` não é retornado pelo DESCRIBE, mas é a **chave de join** usada
  nas tabelas de beneficiário/carteira (ex.: `nroconveniada = 22` → MS).
- Pisos/tetos e percentuais variam por tipo de beneficiário (normal, pensionista,
  auto) — usar os campos específicos conforme a análise.
- Conveniadas antigas/inibidas (ex.: INAMPS com `dtainibicao` preenchida) ainda
  constam na tabela.

## Consultas de referência

```sql
-- Conveniadas ativas com parâmetros de contribuição
SELECT nroconveniada, nmeconveniada, sglconveniada,
       pctconveniada, pctempregado, piso, teto
FROM prata.conveniada
WHERE dtainibicao IS NULL
ORDER BY nmeconveniada;

-- Detalhe de uma conveniada (ex.: MS)
SELECT * FROM prata.conveniada WHERE sglconveniada = 'MS';
```
