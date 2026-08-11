# faturamento_opme_ppe

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Faturamento de OPME (Órteses, Próteses e Materiais Especiais) pagos via PPE
(Processo de Pagamento Especial): itens quitados com dados de atendimento,
OPME, beneficiário, prestador e autorização. Subconjunto de
`faturamento_consolidado` (mesma estrutura) filtrado por OPME/PPE.

## Estrutura (colunas)

Mesma estrutura de `faturamento_consolidado` (ver `faturamento_consolidado.md`),
incluindo as colunas 6-13 (nrolotecontratado, nroprotocolo, nrolote,
nrogspcontratado, nrogspvinculada, codviaacesso, codusox, nroguiafinalizada)
e com `nrosenhaautorizacaomae` presente. Colunas principais:

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrogsp | decimal(12,0) | Número da GSP |
| 2 | nrofolha | int | Folha |
| 3 | nroitem | int | Item |
| 4 | nrotpoitem | decimal(12,0) | Tipo do item |
| 5 | nroitemexterno | int | Item externo |
| 6 | nrolotecontratado | decimal(12,0) | Lote do contratado |
| 7 | nroprotocolo | int | Número do protocolo |
| 8 | nrolote | int | Número do lote |
| 9 | nrogspcontratado | varchar | GSP do contratado |
| 10 | nrogspvinculada | decimal(10,0) | GSP vinculada |
| 11 | codviaacesso | string | Código da via de acesso |
| 12 | codusox | string | Código de uso (ex.: V) |
| 13 | nroguiafinalizada | bigint | Número da guia finalizada |
| 14 | dtaquitada | timestamp | Data de quitação |
| 15 | dtabasecalculo | timestamp | Data base do cálculo |
| 16 | dtaatendimento | timestamp | Data do atendimento |
| 17 | dtaentrada | timestamp | Data de entrada |
| 18 | anomes | int | Ano-mês (AAAAMM) |
| 19 | nroservico | bigint | Código do serviço (OPME) |
| 20 | nrotpogsp | int | Tipo da GSP |
| 21 | nmeservico | string | Nome do serviço/OPME |
| 22 | nrogrpsip | int | Grupo SIP (96 = OPME) |
| 23 | nmegrpsip | string | Grupo SIP (OPME) |
| 24 | nrosubgrpsip | int | Subgrupo SIP |
| 25 | nmesubgrpsip | string | Subgrupo SIP (OPME_Diversos...) |
| 26 | qtdinformada | integer | Quantidade informada |
| 27 | qtdpaga | integer | Quantidade paga |
| 28 | vlrtotalinformadoprestador | decimal(19,4) | Valor informado pelo prestador |
| 29 | vlrcalculado | decimal(19,4) | Valor calculado/pago |
| 30 | vlrglosa | decimal(20,4) | Valor da glosa |
| 31 | vlrparticipacao | decimal(19,4) | Participação do beneficiário |
| 32 | nroinscricao | int | Inscrição do beneficiário |
| 33 | seqcliente | int | Sequencial do cliente |
| 34 | idcliente | string | "nroinscricao-seqcliente" |
| 35 | nrocartao | decimal(16,0) | Número da carteira |
| 36 | sglsexo | string | Sexo |
| 37 | faixaetaria | string | Faixa etária |
| 38 | idade | int | Idade |
| 39 | nroua | int | Código da UA |
| 40 | ua | string | Sigla da UA |
| 41 | nroplano | int | Código do plano |
| 42 | nmeplano | string | Nome do plano |
| 43 | ufbeneficiario | string | UF do beneficiário |
| 44 | nrocidadebeneficiario | int | Cidade do beneficiário (código) |
| 45 | cidadebeneficiario | string | Cidade do beneficiário |
| 46 | nrocontratado | int | Código do prestador |
| 47 | nmecontratado | string | Nome do prestador |
| 48 | nroconveniada | int | Código da conveniada |
| 49 | sglconveniada | string | Sigla da conveniada |
| 50 | ufprestador | string | UF do prestador |
| 51 | nrocidadeprestador | int | Cidade do prestador (código) |
| 52 | cidadeprestador | string | Cidade do prestador |
| 53 | idmf | string | CNPJ/CPF do prestador |
| 54 | nmefantasia | string | Nome fantasia do prestador |
| 55 | desclasse | string | Classe do prestador |
| 56 | nmegrpeconomico | string | Grupo econômico |
| 57 | autorizacao | decimal(11,0) | Número da autorização |
| 58 | tpoaut | string | Tipo da autorização |
| 59 | nrosenhaautorizacao | decimal(11,0) | Senha da autorização |
| 60 | nrosenhaautorizacaomae | decimal(11,0) | Senha da autorização mãe |
| 61 | nrotpointernacao_reg | int | Tipo de internação (registro) |
| 62 | tpointernacao_reg | string | Tipo de internação descrição |
| 63 | nrotpointernacao_fat | int | Tipo de internação (faturamento) |
| 64 | tpointernacao_fat | string | Tipo de internação descrição (faturamento) |
| 65 | nroregimeinternacao_reg | int | Regime de internação (registro) |
| 66 | regimeinternacao_reg | string | Regime de internação descrição |
| 67 | nroregimeinternacao_fat | int | Regime de internação (faturamento) |
| 68 | regimeinternacao_fat | string | Regime de internação descrição (faturamento) |
| 69 | nrocarateratedimento_reg | int | Caráter do atendimento (registro) |
| 70 | carateratendimento_reg | string | Caráter do atendimento descrição |
| 71 | nrocarateratedimento_fat | varchar | Caráter do atendimento (faturamento) |
| 72 | carateratendimento_fat | string | Caráter do atendimento descrição (faturamento) |
| 73 | nrotpoacomodacao_reg | int | Tipo de acomodação (registro) |
| 74 | acomodacao_reg | string | Acomodação descrição |
| 75 | nrotpoacomodacao_fat | int | Tipo de acomodação (faturamento) |
| 76 | acomodacao_fat | string | Acomodação descrição (faturamento) |
| 77 | codcid1 | string | CID primário |
| 78 | codcid2 | string | CID secundário |
| 79 | nrocbosolicitante | int | CBO do solicitante |
| 80 | descbosolicitante | string | Descrição do CBO do solicitante |
| 81 | nrocboexecutante | int | CBO do executante |
| 82 | descboexecutante | string | Descrição do CBO do executante |
| 83 | tabela | string | Origem (PPE_GUIA_QUITADA) |
| 84 | year | int | Ano |

## Amostra de dados (2 linhas)

| anomes | nmeservico | vlrcalculado | nmeplano | sglconveniada | ufprestador | desclasse |
|---|---|---|---|---|---|---|
| 202501 | IVASCULAR SERGEANT - DSPC18150002 | 0.0000 | GEAPSAUDE II | INSS | RJ | FORNECEDORES DIVERSOS |
| 202102 | ACESSORIOS PARA INSERCAO PERCUTANEA | 0.0000 | GEAPSAUDE II | MECON | RO | OUTROS - PAGTO. ADMINISTRATIVO |

## Observações

- `tabela = PPE_GUIA_QUITADA` distingue os registros desta tabela.
- Alguns itens podem vir com valor 0 (acompanhamento/registro).
- Foco em OPME (`nmegrpsip = OPME`) paga por PPE.

## Consultas de referência

```sql
-- Maiores OPMEs pagas
SELECT nmeservico, COUNT(*) AS qtd, SUM(vlrcalculado) AS total
FROM prata.faturamento_opme_ppe
WHERE year = 2026
GROUP BY nmeservico
ORDER BY total DESC
LIMIT 20;
```
