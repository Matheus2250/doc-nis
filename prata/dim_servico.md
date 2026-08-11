# dim_servico

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de serviços/procedimentos: catálogo de serviços do TopSaúde com
classificação terapêutica, princípio ativo, tabelas (TUSS, SIA/SIH-SUS), grupo
estatístico, regras de uso (perfil, idades, sexo, quantidades máximas por
período, autorização, auditoria, TISS). Referência para joins por
`nroservico`/`nmeservico` com `despesa_item`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroservico | int | Código do serviço/procedimento |
| 2 | nmeservico | string | Nome descritivo do serviço |
| 3 | nmeclasseterapeutica | string | Classe terapêutica |
| 4 | nmeprincipioativo | string | Princípio ativo |
| 5 | nmetabservico | string | Tabela do serviço (ex.: "19 - TUSS MATERIAIS") |
| 6 | nmegrpservico | string | Grupo estatístico do serviço (ex.: "98-HOSPITALAR") |
| 7 | nmesubgrpsip | string | Subgrupo SIP (ex.: Material, OPME) |
| 8 | porteanestesico | string | Porte anestésico |
| 9 | starol | int | Flag: faz parte do rol |
| 10 | staprograma | int | Flag: programa |
| 11 | nmeperfil | string | Perfil do serviço |
| 12 | extrarol | int | Flag: extra rol |
| 13 | nutricaomatmed | int | Flag: nutrição/medicamento |
| 14 | tuss | int | Flag: código TUSS |
| 15 | permitecro | int | Flag: permite CRO |
| 16 | ps01_dtainivalidade | timestamp | Início de validade da tabela |
| 17 | dtafimvalidade | timestamp | Fim de validade |
| 18 | desjustificativa | string | Justificativa (ex.: OPME sem cobertura) |
| 19 | ps09_dtainivalidade | timestamp | Início de validade (regras específicas) |
| 20 | idademinima | int | Idade mínima para uso |
| 21 | idademaxima | int | Idade máxima para uso |
| 22 | sexo | string | Sexo permitido (AMBOS/M/F) |
| 23 | tmpminretorno | int | Tempo mínimo de retorno |
| 24 | pctparticipacao | int | Percentual de participação |
| 25 | tmpmedpermanencia | int | Tempo médio de permanência |
| 26 | desccomplexidade | string | Descrição da complexidade |
| 27 | descautorizacao | string | Nível de autorização (ex.: "3º NÍVEL") |
| 28 | checkservico | string | Tipo de check (SERVICO) |
| 29 | qtddiasuteis_rn259 | varchar | Dias úteis (RN 259) |
| 30 | telemedicina | int | Flag: telemedicina |
| 31 | qtdmaxano | int | Quantidade máxima por ano |
| 32 | qtdmaxmes | int | Quantidade máxima por mês |
| 33 | qtdmaxdia | int | Quantidade máxima por dia |
| 34 | qtdmaxevento | int | Quantidade máxima por evento |
| 35 | qtdmaxguiaamb | int | Quantidade máxima por guia ambulatorial |
| 36 | qtdmaxguiaint | int | Quantidade máxima por guia de internação |
| 37 | qtdmaxvida | int | Quantidade máxima por vida |
| 38 | obgtcid | int | Flag: obriga CID |
| 39 | pmtpgt2xvlrtab | int | Flag: permite pagamento 2x valor da tabela |
| 40 | usotabauxiliar | int | Flag: uso de tabela auxiliar |
| 41 | usograuparticipacao_tiss | int | Flag: uso grupo participação TISS |
| 42 | pmtpgtaddusoahe | int | Flag: pagamento adicional uso AHE |
| 43 | usoguia11 | int | Flag: uso guia 11 |
| 44 | usoguia12 | int | Flag: uso guia 12 |
| 45 | usoguia14 | int | Flag: uso guia 14 |
| 46 | usoguia15 | int | Flag: uso guia 15 |
| 47 | usoguia16 | int | Flag: uso guia 16 |
| 48 | usoguia17 | int | Flag: uso guia 17 |
| 49 | usoguia18 | int | Flag: uso guia 18 |
| 50 | nrolaudo | int | Número do laudo |
| 51 | intervalo | int | Intervalo |
| 52 | datainiciovalidade | timestamp | Data de início de validade |
| 53 | usocid | int | Flag: uso de CID |
| 54 | autinternacaotiss | int | Flag: autorização de internação TISS |
| 55 | autodontologiatiss | int | Flag: autorização odontológica TISS |
| 56 | aut_sadt_tiss | int | Flag: autorização SADT TISS |
| 57 | autprorrogacaointernacaotiss | int | Flag: autorização prorrogação de internação TISS |
| 58 | autradioterapiatiss | int | Flag: autorização radioterapia TISS |
| 59 | autquimioterapiatiss | int | Flag: autorização quimioterapia TISS |
| 60 | autopmetiss | int | Flag: autorização OPME TISS |
| 61 | pericia | int | Flag: perícia |
| 62 | auturgenciaemergencia | int | Flag: autorização urgência/emergência |
| 63 | exigeautpacienteinternado | int | Flag: exige autorização p/ paciente internado |
| 64 | exigeautatendimentoambulatorio | int | Flag: exige autorização ambulatorial |
| 65 | diretrizes_utilizacao | string | Diretrizes de utilização |
| 66 | protocologemed | string | Protocolo GEMED |
| 67 | grauparticipacao | varchar | Grau de participação |
| 68 | qtdmaxprofissional | varchar | Quantidade máxima por profissional |
| 69 | dtainibicao | varchar | Data de início de vigência |
| 70 | atualizacao | varchar | Data da atualização |
| 71 | fracao | string | Fracionamento (ex.: Unidade) |
| 72 | tabela | string | Tabela de preços (ex.: Ambas) |
| 73 | tipoauditoria | string | Tipo de auditoria (ex.: Ambas) |
| 74 | qtdembalagem | varchar | Quantidade por embalagem |
| 75 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (3 linhas)

| nroservico | nmeservico | nmetabservico | nmegrpservico | descautorizacao | qtdmaxmes | dtafimvalidade |
|---|---|---|---|---|---|---|
| 73798134 | IMPLANTES ODONTOLÓGICOS NEODENT - 109.863 IMPLANTE DRIVE HE SMART (4.3)4.3X13 | 19 - TUSS MATERIAIS | 98-HOSPITALAR | (nulo) | (nulo) | 2021-06-01 |
| 73897817 | ALGODÃO COM POLIESTER SEM AGULHA - AP30SA75 | 19 - TUSS MATERIAIS | 98-HOSPITALAR | (nulo) | (nulo) | (nulo) |
| 73915815 | BIOMALHA - MALHA DE POLIPROPILENO - BMPL10-60RUD | 19 - TUSS MATERIAIS | 96-TABELA GEAP ORTESE E PROTESE | 3º NÍVEL | 1 | (nulo) |

## Observações

- Estrutura obtida via `SELECT * LIMIT 3` (DESCRIBE não executado); tipos estimados.
- Muitos campos com "Selecione..." como placeholder no legado — sinalizar como
  valor não informado.
- `dtafimvalidade` preenchida indica serviço com validade encerrada (ex.: OPME
  sem cobertura).
- Em `despesa_item`, `nmeservico` é a descrição do procedimento — pode ser
  cruzada com `dim_servico` via `nroservico` quando o código estiver disponível.

## Consultas de referência

```sql
-- Serviços vigentes por grupo estatístico
SELECT nmegrpservico, COUNT(*) AS qtd
FROM prata.dim_servico
WHERE dtafimvalidade IS NULL
GROUP BY nmegrpservico
ORDER BY qtd DESC;

-- Serviços com autorização de nível 3
SELECT nroservico, nmeservico, descautorizacao, pctparticipacao
FROM prata.dim_servico
WHERE descautorizacao IS NOT NULL AND descautorizacao <> ''
  AND dtafimvalidade IS NULL
LIMIT 50;
```
