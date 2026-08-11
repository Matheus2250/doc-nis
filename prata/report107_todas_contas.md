# report107_todas_contas

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Relatório 107 (todas as contas) — exportação do sistema em layout ANS/TISS:
eventos de pagamento com identificação do titular, usuário, prestador, contrato,
plano, protocolo, autorização e valores (pagamento, bruto, impostos retidos,
glosa, recuperação). Inclui todas as contas (não só quitadas).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | identificacaoevento | decimal(12,0) | Identificação do evento |
| 2 | datadoaviso | timestamp | Data do aviso |
| 3 | datadovencimento | date | Data do vencimento |
| 4 | identificacaocontratante | string | CNPJ do contratante |
| 5 | identificacaotitular | decimal(16,0) | Identificação do titular |
| 6 | identificacaousuario | decimal(16,0) | Identificação do usuário (beneficiário) |
| 7 | numerodocontrato | int | Número do contrato |
| 8 | numerodoregistrodoproduto | string | Registro do produto (ANS) |
| 9 | numerodocpfcnpjdoprestadordeservicos | string | CPF/CNPJ do prestador |
| 10 | tipoprestador | string | Tipo do prestador (J/F) |
| 11 | datadaocorrenciadoevento | timestamp | Data da ocorrência do evento |
| 12 | tipodoevento | int | Tipo do evento |
| 13 | datadecalculo | timestamp | Data de cálculo |
| 14 | nomedousuario | string | Nome do usuário |
| 15 | relacaodedependenciadousuario | string | Relação de dependência (CONJUGE, TITULAR...) |
| 16 | nomedotitular | string | Nome do titular |
| 17 | tipocoberturadoplano | int | Tipo de cobertura do plano |
| 18 | tipodoprecodoplano | int | Tipo de preço do plano |
| 19 | tipodecontratacaodoplano | int | Tipo de contratação do plano |
| 20 | cnpjdoplanocoletivo | string | CNPJ do plano coletivo |
| 21 | numerodoprotocolo | bigint | Número do protocolo |
| 22 | datadaautorizacao | timestamp | Data da autorização |
| 23 | rededeatendimento | int | Rede de atendimento |
| 24 | nomerazaosocialprestador | string | Razão social do prestador |
| 25 | tipodedocumento | int | Tipo de documento |
| 26 | numerododocumento | decimal(12,0) | Número do documento (GSP) |
| 27 | datadopagamento | timestamp | Data do pagamento |
| 28 | valortotaldaguia | decimal(19,4) | Valor total da guia |
| 29 | valordopagamento | decimal(19,4) | Valor do pagamento |
| 30 | valordoeventobruto | decimal(19,4) | Valor do evento bruto |
| 31 | valordosimpostosretidos | varchar | Impostos retidos |
| 32 | datadorecebimentocontafisica | timestamp | Recebimento na conta física |
| 33 | valordaglosa | decimal(20,4) | Valor da glosa |
| 34 | valordarecuperacao | decimal(20,4) | Valor da recuperação |
| 35 | grupocontacontabil | int | Grupo de conta contábil |
| 36 | codigodaconveniada | int | Código da conveniada |
| 37 | sigladaconveniada | string | Sigla da conveniada |
| 38 | nomedaconveniada | string | Nome da conveniada |
| 39 | dataavisorecebidaouloteada | timestamp | Data do aviso recebida ou loteada |
| 40 | datainicioimportacao | timestamp | Início da importação |
| 41 | datafimimportacao | timestamp | Fim da importação |
| 42 | dataentregaguiafisica | timestamp | Entrega da guia física |
| 43 | ano | int | Ano do aviso |
| 44 | mes | int | Mês do aviso |
| 45 | nroua | int | Código da UA |
| 46 | nrotipoguia | int | Tipo de guia |
| 47 | datadedigitacaoguiasgeap | timestamp | Digitação das guias GEAP |
| 48 | nrositprotocolo | int | Situação do protocolo (código) |
| 49 | descsitprotocolo | string | Situação do protocolo |
| 50 | nrositgsp | int | Situação da GSP (código) |
| 51 | descsitgsp | string | Situação da GSP |
| 52 | seqcliente | int | Sequencial do cliente |

## Amostra de dados (2 linhas)

| identificacaoevento | nomedousuario | nomerazaosocialprestador | valordopagamento | valordaglosa | valordarecuperacao | sigladaconveniada |
|---|---|---|---|---|---|---|
| 1994585978 | AIDA CANDIDO GATTO | 3 D DIAGNOSE LTDA | 17.0400 | 0.0000 | 0.0000 | EXDATAPREV |
| 1988282307 | DOMINGOS ARAUJO MOUTA | CENTRO DE OLHOS AV SETE DE SETEMBRO LTDA | 131.8700 | 0.0000 | 39.5600 | EXDATAPREV |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado); tipos estimados.
- Tabela grande (~550 MB scan) — sempre filtrar por ano/mês.
- `numerododocumento` = GSP; join com `faturamento_consolidado`/`guia`.
- `valordarecuperacao` = valores recuperados após glosa/recurso.

## Consultas de referência

```sql
-- Pagamentos por mês de aviso e conveniada
SELECT ano, mes, sigladaconveniada, SUM(valordopagamento) AS total
FROM prata.report107_todas_contas
WHERE ano >= 2025
GROUP BY ano, mes, sigladaconveniada
ORDER BY ano, mes, total DESC;
```
