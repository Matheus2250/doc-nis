# beneficiario

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Cadastro mestre de beneficiários da operadora: dados pessoais, vínculo familiar
(titular/dependente/agregado), plano contratado, situação cadastral (ativo,
cancelado), datas de inscrição/cancelamento/retorno, dados do órgão/conveniada
patrocinadora, remuneração/faixa ANS, endereço, contatos, e dados espelhados do
titular (para dependentes). É a tabela de referência de população da base.

## Chaves e identificadores

- `cod_ts` (double): chave TopSaúde (unifica entidades) — a coluna 1, não listada no DESCRIBE
- `num_associado` (string): número da carteira do beneficiário (16 dígitos)
- `nroinscricao` (int) + `seqcliente` (int): chave do sistema legado (família + sequencial)
- `nrocpfcliente` (bigint): CPF sem máscara
- `cod_entidade_ts` (double): código de entidade consolidado no TopSaúde

## Estrutura (colunas — resumo por grupos)

### Identificação
| Coluna | Tipo | Descrição |
|---|---|---|
| cod_ts | double | Chave TopSaúde do beneficiário (não retornada pelo DESCRIBE) |
| num_associado | string | Número da carteira do beneficiário (associado) |
| nroinscricao | int | Número de inscrição do beneficiário no sistema legado |
| seqcliente | int | Sequencial do cliente na família no sistema legado |
| cod_entidade_ts_origem | double | Código original da entidade associada |
| cod_entidade_ts | double | Código unificado da entidade do beneficiário |
| num_associado_mig | string | Número do associado migrado de sistemas anteriores |
| nmecliente | string | Nome completo do beneficiário |
| nmesocialcliente | string | Nome social do beneficiário |
| nrocpfcliente | bigint | Número do CPF do beneficiário |
| dtanascimento | timestamp | Data de nascimento |
| idadeatual | bigint | Idade atual calculada |
| nmemae | string | Nome completo da mãe |
| sglsexo | string | Sigla do sexo (M/F) |
| nroidentidade | string | Número do documento de identidade (RG) |
| dtaemissaoid | timestamp | Data de emissão do RG |
| nmeorgaoemissor | string | Órgão emissor do RG |
| sglufidentidade | string | UF de emissão do RG |
| nrocns | string | Número do Cartão Nacional de Saúde (CNS) |
| nroinscoresponsavel | int | Inscrição do corresponsável financeiro |
| nrosiapeinstituidor | string | Matrícula SIAPE do instituidor da pensão/titularidade |

### Vínculo e plano
| Coluna | Tipo | Descrição |
|---|---|---|
| tipobeneficiario | string | Tipo (TITULAR, DEPENDENTE, AGREGADO) |
| ind_estado_civil / estado_civil | string/varchar | Estado civil (código/descrição) |
| nrovinculo / desvinculo | double/string | Grau de parentesco com o titular (ex.: CONJUGE) |
| cod_plano / sglplano / nmeplano | string/varchar/varchar | Código, sigla e nome do plano contratado |
| ind_abrangencia / planoabrangencia | string/varchar | Abrangência geográfica (Nacional, etc.) |
| ind_acomodacao / planoacomodacao | string/varchar | Acomodação (Individual, Coletiva) |
| staagregado | int | Indicador (1/0) se o plano é exclusivo para agregados |
| nrouaproprietaria / ua_proprietaria | int/string | Unidade de Atendimento proprietária (código/UF) |
| dtainicarencia / status_carencia | timestamp/string | Início da carência e status ('Isento'/'Com carência') |

### Inscrição e situação
| Coluna | Tipo | Descrição |
|---|---|---|
| dtainscricao | timestamp | Data histórica da primeira inscrição |
| dtaultimainscricao | timestamp | Data da inclusão/inscrição mais recente |
| dtaregistroultimainscricao | timestamp | Registro sistêmico da última inscrição |
| situacao | string | Situação cadastral (ex.: Ativo, Supenso, Encerrado) |
| dtacancelamento | timestamp | Data efetiva do cancelamento |
| dtaregistrocancelamento | timestamp | Registro sistêmico do cancelamento |
| dtaretorno | timestamp | Data de retorno/reativação |
| data_adesao | timestamp | Data formal de adesão ao plano |
| dtatrocaplano | timestamp | Vigência da última troca de plano |
| dtaregistrotrocaplano | timestamp | Registro sistêmico da troca de plano |
| qtdcancelamento | int | Quantidade de cancelamentos históricos |
| nromotivocancelamento / motivocancelamento | double/string | Código/descrição do motivo do último cancelamento |
| obscancelamento | string | Observações livres sobre o cancelamento |
| nromotivoans / desmotivoans | string/varchar | Motivo de exclusão padronizado ANS (SIB) |
| nrojustifcancelamento / nmejustifcancelamento | bigint/string | Justificativa adicional de cancelamento |
| dtasolicitacaocarteira / dtaimpreimpcarteira | timestamp/timestamp(3) | Solicitação/emissão da carteira |
| dtaemissaocarteira | timestamp | Início de vigência/emissão da carteirinha atual |

### Órgão / conveniada / RH
| Coluna | Tipo | Descrição |
|---|---|---|
| nrosituacaonaconveniada / situacaonaconveniada | double/string | Situação funcional no órgão (Ativo, Aposentado, Pensionista...) |
| nrocusteio / nmecusteio | double/string | Tipo de custeio/financiamento (ex.: CO-PATROCINADO) |
| nroconveniada / nmeconveniada | string/varchar | Código/nome da conveniada patrocinadora |
| nrogrpconveniada | int | Grupo da conveniada |
| sglconveniada | string | Sigla do órgão/conveniada (ex.: EXDATAPREVII) |
| codorgao / sglcodorgao | string/varchar | Código/sigla do órgão conveniado |
| nrocontabilconveniada | int | Identificação contábil da conveniada |
| nrocgc | string | CNPJ da conveniada |
| conveniadacomissao | string | Área responsável pela comissão da conveniada |
| conveniadacadastro | string | Área responsável pelo cadastro da conveniada |
| conveniadafaturamento | string | Área responsável pelo faturamento da conveniada |
| conveniadacomercial | string | Área responsável comercial da conveniada |
| conveniadacobranca | string | Área responsável pela cobrança da conveniada |
| sglgrupoconvenio / desgrupoconvenio | string/varchar | Grupo de convênio (ex.: MC - Multiconvênio) |
| stareciprocidade | int | Indicador (1/0) de contrato de reciprocidade |
| dtaconvenioencerrado | timestamp | Encerramento do contrato de convênio |
| codmatricula | string | Matrícula funcional/RH no órgão |
| codlotacao / lotacao | string/varchar | Código/descrição da lotação |
| dtainiciolotacao | timestamp | Início da alocação na lotação |
| dtaadmissao | timestamp | Data de admissão no órgão patrocinador |
| codcargo / cargo | double/string | Código/descrição do cargo |

### Remuneração (ANS)
| Coluna | Tipo | Descrição |
|---|---|---|
| nrofaixaremuneracaoans / desfaixaremuneracaoans | int/string | Faixa de remuneração ANS (ex.: "R$ 2.500,00 A R$ 2.999,99") |
| vlrremuneracao | decimal(10,2) | Valor da remuneração informada |
| mesremuneracao / anoremuneracao | double/double | Mês/ano de referência da remuneração |

### Financeiro/cobrança
| Coluna | Tipo | Descrição |
|---|---|---|
| cod_tipo_cobranca / forma_cobranca | double/string | Forma de cobrança (Consignação, Boleto, Ficha de Compensação...) |
| dtapagamento | timestamp | Último pagamento/repasse registrado |
| codcontroleoperacionalcco / dvcontroleoperacionalcco | string/varchar | Conta Controle Operacional (CCO) e dígito verificador |
| stapendenciasiape | string | Pendência de margem/processamento junto ao SIAPE |

### Contato e endereço
| Coluna | Tipo | Descrição |
|---|---|---|
| email / email2 | string/varchar | E-mails principal e secundário |
| dtaatualizacaoemail / useridusuarioemail | timestamp/int | Atualização do e-mail |
| telefone / telefone2 | string/varchar | Telefones com DDD |
| dtaatualizacaotelefone | timestamp | Atualização do telefone |
| stapermiteenvioemail / stapermiteenviosms | string/varchar | Permissão de contato (Sim/Não) |
| tpoendereco | string | Finalidade do endereço (Correspondência, etc.) |
| pais / logradouro / numero / complemento | string/varchar/varchar/varchar | Endereço completo |
| cod_bairro / bairro | double/string | Bairro |
| nrocidade / nrocidadeibge / nmecidade | double/double/varchar | Cidade (código interno, IBGE, nome) |
| ufresidencia | string | UF do endereço |
| nrocep | bigint | CEP (sem máscara) |
| codregiao | int | Região geográfica/administrativa |
| useridusuario_endereco / dtaatualizacao_endereco | string/timestamp | Responsável e data da atualização do endereço |

### Dados do titular (para dependentes/agregados)
| Coluna | Tipo | Descrição |
|---|---|---|
| cod_ts_titular | double | Código TopSaúde do titular |
| num_associado_titular | string | Carteira do titular |
| cod_entidade_ts_titular_origem / cod_entidade_ts_titular | double/double | Entidades do titular |
| nmetitular | string | Nome do titular |
| cod_plano_titular / nmeplanotitular | string/varchar | Plano do titular |
| dtainscricaotitular / dtaultimainscricaotitular / dtaregistroultimainscricaotitular | timestamp/timestamp(3)/timestamp(3) | Inscrições do titular |
| situacaotitular | string | Situação cadastral do titular |
| dtacancelamentotitular / dtaregistrocancelamentotitular / dtaretornotitular | timestamp/timestamp(3)/timestamp(3) | Cancelamento/retorno do titular |
| data_adesao_titular | timestamp | Adesão do titular |
| dtatrocaplanotitular / dtaregistrotrocaplanotitular | timestamp/timestamp(3) | Troca de plano do titular |
| nromotivocancelamentotitular / motivocancelamentotitular / obscancelamentotitular | double/string/varchar | Motivo de cancelamento do titular |
| logradourotitular / numerotitular / bairrotitular / complementotitular | string/varchar/varchar/varchar | Endereço do titular |
| cod_bairro_titular | double | Código do bairro do titular |
| nrocidadetitular / nrocidadeibgetitular / nmecidadetitular | double/double/varchar | Cidade do titular |
| ufresidenciatitular / nroceptitular / codregiaotitular | string/bigint/int | UF/CEP/região do titular |
| useridusuario_enderecotitular / dtaatualizacao_enderecotitular | string/timestamp | Atualização de endereço do titular |

### Auditoria
| Coluna | Tipo | Descrição |
|---|---|---|
| userid | string | Usuário/sistema da última alteração cadastral |
| dataatualizacao | timestamp | Data da última alteração cadastral |
| dtaatualizacaoans | string | Última comunicação/sincronização com a ANS |
| nrotipoinvalidez / nmetipoinvalidez | int/string | Tipo de invalidez do beneficiário |

## Amostra de dados (2 linhas)

| cod_ts | num_associado | nroinscricao | seqcliente | nmecliente | tipobeneficiario | desvinculo | nmeplano | situacao | sglconveniada | ufresidencia |
|---|---|---|---|---|---|---|---|---|---|---|
| 841160.0 | 502000008370035 | 837 | 0 | ADAO SILVERIO | TITULAR | TITULAR | GEAP REFERÊNCIA | E | EXDATAPREVII | SP |
| 784143.0 | 502000008370469 | 837 | 4 | VERALUCIA GROSSI SILVERIO | DEPENDENTE | CONJUGE | GEAP REFERÊNCIA | E | EXDATAPREVII | SP |

## Observações

- `situacao` usa códigos de 1 caractere. Dicionário confirmado: **`A` = Ativo, `S` = Suspenso, `E` = Cancelado (Encerrado)**.
- Dados de dependentes trazem espelhado o cadastro do titular (sufixo `_titular`).
- `cod_ts` é a chave mais confiável para joins com tabelas TopSaúde; `nroinscricao`+`seqcliente` para joins com tabelas legadas (SISGEAP).
- `num_associado` (carteira) é o identificador usado nas tabelas de utilização/faturamento.
- Exemplos de amostra: beneficiários com `situacao = E` (encerrado), `forma_cobranca = Ficha de Compensação`.
- **Contagem de beneficiários**: sempre usar `COUNT(DISTINCT CONCAT(CAST(nroinscricao AS VARCHAR), '-', CAST(seqcliente AS VARCHAR)))` (ou `COUNT(DISTINCT (nroinscricao, seqcliente))`) — nunca `COUNT(*)` — pois a chave do beneficiário é a combinação `nroinscricao + seqcliente`, e um mesmo beneficiário pode ter múltiplas linhas.

## Consultas de referência

```sql
-- População ativa por plano e UF
SELECT nmeplano, ufresidencia, COUNT(*) AS beneficiarios
FROM prata.beneficiario
WHERE situacao NOT IN ('E')
GROUP BY nmeplano, ufresidencia
ORDER BY beneficiarios DESC;

-- Famílias: titulares com dependentes
SELECT t.nmecliente AS titular, d.nmecliente AS dependente, d.desvinculo
FROM prata.beneficiario t
JOIN prata.beneficiario d ON d.nroinscricao = t.nroinscricao
WHERE t.tipobeneficiario = 'TITULAR' AND d.tipobeneficiario <> 'TITULAR';

-- Beneficiário por CPF
SELECT cod_ts, num_associado, nmecliente, nmeplano, situacao, ufresidencia
FROM prata.beneficiario
WHERE nrocpfcliente = 47694343753;
```
