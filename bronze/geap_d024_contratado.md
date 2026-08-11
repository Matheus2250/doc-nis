# geap_d024_contratado

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | SISGEAP — cadastro (D024) |

## Descrição

Cadastro de contratados/prestadores do SISGEAP (D024): chave `nrocontratado`
(integer), com nome (`nmecontratado`, `nmefantasia`), documento
(`codcgccpf`/`dv`), endereço, dados bancários (banco/agência/conta), conselhos,
CNES, natureza jurídica, flags operacionais (`sta*`), qualificações
(`staqualificacao_*`), LGPD/auditoria digital e observações. Usado na query de
demandas para trazer o nome do contratado (`nmecontratado`).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrocontratado | integer | Código do contratado (chave — junção com faturamento_consolidado) |
| 2 | nrool | integer | Número OL |
| 3 | codcredenciado | varchar | Código do credenciado |
| 4 | dvcredenciado | varchar | Dígito verificador do credenciado |
| 5 | natureza | varchar | Natureza |
| 6 | nmecontratado | varchar | Nome do contratado |
| 7 | pessoafisjur | varchar | Pessoa física/jurídica |
| 8 | stadescontair | integer | Desconto de IR |
| 9 | pctaliquotair | decimal(19,4) | Alíquota de IR |
| 10 | nrocodretencaoir | integer | Código de retenção de IR |
| 11 | nroclasse | integer | Classe |
| 12 | tipocooperativa | integer | Tipo de cooperativa |
| 13 | stadescontapensao | integer | Desconto de pensão |
| 14 | stahoraextra | integer | Hora extra |
| 15 | codcgccpf | varchar | CPF/CNPJ |
| 16 | codfilialcgc | varchar | Filial do CNPJ |
| 17 | dvcgccpf | varchar | DV do CPF/CNPJ |
| 18 | tpoconta | integer | Tipo de conta |
| 19 | nrobanco | integer | Banco |
| 20 | nroagencia | integer | Agência |
| 21 | dvagencia | varchar | DV da agência |
| 22 | nrocontacorrente | decimal(12,0) | Conta corrente |
| 23 | dvcontacorrente | varchar | DV da conta corrente |
| 24 | dtainscricao | timestamp(3) | Data de inscrição |
| 25 | dtacancelamento | timestamp(3) | Data de cancelamento |
| 26 | nroobs | integer | Observação (código) |
| 27 | dtaultatendimento | timestamp(3) | Data do último atendimento |
| 28 | contrato | varchar | Contrato |
| 29 | codconselho | varchar | Conselho |
| 30 | codinsconselho | varchar | Inscrição no conselho |
| 31 | logradouro | varchar | Logradouro |
| 32 | complemento | varchar | Complemento |
| 33 | bairro | varchar | Bairro |
| 34 | cep | integer | CEP |
| 35 | nrocidade | integer | Código da cidade |
| 36 | cidade | varchar | Cidade |
| 37 | uf | varchar | UF |
| 38 | dtaatualizacao | timestamp(3) | Data de atualização |
| 39 | userid | varchar | Usuário |
| 40 | nrocontratadonovo | integer | Novo código do contratado (migração) |
| 41 | stapgc | integer | Status PGC |
| 42 | stasuspeito | integer | Status suspeito |
| 43 | email | varchar | E-mail |
| 44 | emailfat | varchar | E-mail de faturamento |
| 45 | nmefantasia | varchar | Nome fantasia |
| 46 | stareferenciado | integer | Referenciado |
| 47 | stapercapta | integer | Percapta |
| 48 | nrotelefone | integer | Telefone |
| 49 | nroddd | integer | DDD |
| 50 | nmepontoreferencia | varchar | Ponto de referência |
| 51 | nrofax | integer | Fax |
| 52 | nrocelular | integer | Celular |
| 53 | ufconselho | integer | UF do conselho |
| 54 | txtobscancelamento | varchar | Observação de cancelamento |
| 55 | endereco | varchar | Endereço |
| 56 | staemite2aopiniao | integer | Emitir 2ª opinião |
| 57 | staprgcabecafresca | integer | Prg cabeça fresca |
| 58 | staacessoleilao | integer | Acesso a leilão (OPME) |
| 59 | stausomatmedeletronico | integer | Usa TOM de material eletrônico |
| 60 | stacentralizaauditoria | integer | Centraliza auditoria |
| 61 | endsite | varchar | Site |
| 62 | nroinscricaoestadual | decimal(18,0) | Inscrição estadual |
| 63 | nroinscricaomunicipal | decimal(13,0) | Inscrição municipal |
| 64 | nroregistroanvisa | decimal(10,0) | Registro ANVISA |
| 65 | staqualificacao_apalc | integer | Status/indicador |
| 66 | staqualificacao_adiqc | integer | Status/indicador |
| 67 | staqualificacao_aona | integer | Status/indicador |
| 68 | staqualificacao_acba | integer | Status/indicador |
| 69 | staqualificacao_aiqg | integer | Status/indicador |
| 70 | staqualificacao_n | integer | Status/indicador |
| 71 | staqualificacao_p | integer | Status/indicador |
| 72 | staqualificacao_r | integer | Status/indicador |
| 73 | staqualificacao_e | integer | Status/indicador |
| 74 | staqualificacao_q | integer | Status/indicador |
| 75 | codclassificacao | decimal(1,0) | Classificação |
| 76 | tpocontratualizacao | varchar | Tipo de contratualização |
| 77 | codansoperadoraintermediaria | varchar | Operadora intermediária ANS |
| 78 | tpodisponibilidadeservico | varchar | Disponibilidade de serviço |
| 79 | nrocnes | varchar | CNES |
| 80 | stanecroterio | integer | Necrotério |
| 81 | staambulancia | integer | Ambulância |
| 82 | stahospitaldia | integer | Hospital dia |
| 83 | statransplantes | integer | Transplantes |
| 84 | staservicofichacadastralnet | integer | Ficha cadastral net |
| 85 | staautorizanet | integer | Autoriza net |
| 86 | partitionid | integer | Partição |
| 87 | staprevident | integer | Previdente |
| 88 | dtanascimentopessoafisica | date | Nascimento (pessoa física) |
| 89 | stajuntamedica | integer | Junta médica |
| 90 | idmf | varchar | ID MF |
| 91 | nroclassesecundaria | integer | Classe secundária |
| 92 | contratadoid | integer | ID do contratado |
| 93 | naturezajuridicaid | integer | ID da natureza jurídica |
| 94 | stalgpd | integer | LGPD |
| 95 | statoken | integer | Token |
| 96 | staauditoriadigital | integer | Auditoria digital |
| 97 | idetpoestabelecimento | integer | ID do tipo de estabelecimento |
| 98 | staatendimentoperiodico | integer | Atendimento periódico |
| 99 | nmepersonalizado | varchar | Nome personalizado |
| 100 | txtobsprestador | varchar | Observação do prestador |
| 101 | database_pred | varchar | Origem no banco legado (database_pred) |

## Observações

- Junção: `nrocontratado` (integer) ↔ `faturamento_consolidado.Nrocontratado` e ↔ `ts_prestador_servico.cod_prestador` (varchar — cast).
- `nrocontratadonovo` indica migração de código do contratado.
- Valores monetários/alíquotas em `decimal(19,4)`; `nrocontacorrente` em `decimal(12,0)`.
- Volume: 95.608 linhas (ago/2026) — mesma quantidade de `ts_prestador_servico`.

## Consultas de referência

```sql
SELECT nrocontratado, nmecontratado, nmefantasia, codcgccpf, natureza
FROM bronze.geap_d024_contratado
WHERE nrocontratado = 20034750;```
