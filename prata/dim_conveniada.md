# dim_conveniada

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de conveniadas (patrocinadoras/contratantes, ex.: órgãos públicos,
Forças Armadas): cadastro com códigos, percentuais de contribuição, pisos e
tetos, folha própria, per capita, regime jurídico e datas de vigência.
Referência para joins por `nroconveniada`/`sglconveniada`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | skconveniada | int | Surrogate key da dimensão (coluna 1) |
| 2 | nroconveniada | int | Código numérico da conveniada |
| 3 | nroconvenio | int | Número do convênio |
| 4 | nrocontabilconveniada | int | Número contábil da conveniada |
| 5 | nmeconveniada | string | Nome da conveniada |
| 6 | codorgao | varchar | Código do órgão |
| 7 | pctconveniada | double | Percentual de contribuição da conveniada |
| 8 | pctempregado | double | Percentual de contribuição do empregado |
| 9 | piso | double | Piso de contribuição |
| 10 | teto | double | Teto de contribuição |
| 11 | pisofamiliar | double | Piso da faixa familiar |
| 12 | tetofamiliar | double | Teto da faixa familiar |
| 13 | stafolhapropria | int | Flag: folha própria (0/1) |
| 14 | sglcodorgao | string | Sigla do código do órgão |
| 15 | sglconveniada | string | Sigla da conveniada |
| 16 | dtainibicao | timestamp | Data de início da vigência |
| 17 | dtaatualizacao | timestamp | Data da última atualização |
| 18 | userid | string | Usuário da última atualização |
| 19 | dtaconvenio | timestamp | Data do convênio |
| 20 | tetofamiliarpensionista | double | Teto familiar do pensionista |
| 21 | pisofamiliarpensionista | double | Piso familiar do pensionista |
| 22 | pisopensionista | double | Piso do pensionista |
| 23 | tetopensionista | double | Teto do pensionista |
| 24 | percapitapensionista | double | Per capita do pensionista |
| 25 | pctpensionista | double | Percentual do pensionista |
| 26 | pisoauto | double | Piso de autofinanciado |
| 27 | tetoauto | double | Teto de autofinanciado |
| 28 | pisofamiliarauto | double | Piso familiar de autofinanciado |
| 29 | tetofamiliarauto | double | Teto familiar de autofinanciado |
| 30 | percapitaauto | double | Per capita de autofinanciado |
| 31 | pctauto | double | Percentual de autofinanciado |
| 32 | stapercapitaconv | int | Flag/status de per capita por convênio |
| 33 | nrocgc | string | CNPJ da conveniada |
| 34 | stacontribuicao | int | Flag: contribuição ativa |
| 35 | masmatricula | string | Máscara de matrícula |
| 36 | masmatrpensionista | string | Máscara de matrícula do pensionista |
| 37 | sglcontabilconveniada | string | Sigla contábil da conveniada |
| 38 | nrogrpconveniada | int | Número do grupo de conveniada |
| 39 | staespecial | int | Flag: conveniada especial |
| 40 | stareciprocidade | int | Flag: possui reciprocidade |
| 41 | stapossuipeculio | int | Flag: possui pecúlio |
| 42 | nrotporegimejuridico | int | Tipo de regime jurídico |
| 43 | nrocntcontabildebito | varchar | Número da conta contábil de débito |
| 44 | masmatriculadependente | string | Máscara de matrícula do dependente |
| 45 | stasomenteexameocupacional | int | Flag: somente exame ocupacional |
| 46 | nrogrupoconvenio | int | Número do grupo de convênio |
| 47 | stadescentralizacaoplano | int | Flag: descentralização de plano |
| 48 | staexibirprecadastro | boolean | Flag: exibir pré-cadastro |
| 49 | dtacargasilver | timestamp | Data da carga na camada silver/prata |

## Amostra de dados (3 linhas)

| nroconveniada | nmeconveniada | sglconveniada | codorgao | nrocgc | stacontribuicao | dtainibicao |
|---|---|---|---|---|---|---|
| 377 | COMANDO DAS OPERAÇÕES NAVAIS | COMOPNAV | 70000 | 00394502008714 | 1 | 2024-02-07 |
| 498 | MINISTÉRIO DO TRABALHO E PREVIDÊNCIA | MTP | 33000 | 23612685000122 | 1 | (nula) |
| 227 | BASE ALMIRANTE CASTRO E SILVA | BACS | 70000 | 00394502001701 | 1 | (nula) |

## Observações

- `DESCRIBE` retornou erro de acesso ao S3; estrutura obtida via `SELECT * LIMIT 3`
  (tipos estimados; strings provavelmente `string`, numéricos `int`/`double`).
- `dtacargasilver` = timestamp da carga na camada prata — útil para saber a
  atualização dos dados.
- `skconveniada` é a surrogate key; joins costumam usar `nroconveniada`
  (referência em `desempenho_carteira`, `despesa_item`, etc.).

## Consultas de referência

```sql
-- Conveniadas ativas
SELECT nroconveniada, nmeconveniada, sglconveniada, nrocgc
FROM prata.dim_conveniada
WHERE stacontribuicao = 1
ORDER BY nmeconveniada;

-- Percentuais de contribuição por conveniada
SELECT nmeconveniada, pctconveniada, pctempregado, piso, teto
FROM prata.dim_conveniada
ORDER BY nmeconveniada;
```
