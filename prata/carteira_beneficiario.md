# carteira_beneficiario

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Carteira de beneficiários por competência (mês): snapshot mensal usado para
determinar a **elegibilidade/status** de cada beneficiário no mês (ingresso,
reingresso, ativo, cancelado). Une dados dos dois sistemas de origem (TMS/TopSaúde
e SISGEAP), com flags de movimentação. É a tabela de referência para análise de
população mensal e status de elegibilidade.

## Chaves e identificadores

- `anomescarga` (string): **competência da carga** no formato AAAAMM (coluna 1, não retornada pelo DESCRIBE) — filtrar sempre
- `nroinscricao` (int) + `seqcliente` (int): chave legada SISGEAP
- `cod_ts` / `cod_entidade_ts` (double): chaves TopSaúde (TMS)
- `num_associado` (string): número da carteira no TopSaúde
- `origem` (string): 'TMS' ou 'SISGEAP'

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | anomescarga | integer | Competência da carga (AAAAMM) — não retornada pelo DESCRIBE |
| 2 | nroinscricao | int | Número de inscrição legado do titular (SISGEAP; NULL no TMS) |
| 3 | seqcliente | int | Sequencial do cliente na família (legado) |
| 4 | cod_entidade_ts | double | Código unificado da entidade no TopSaúde (exclusivo TMS) |
| 5 | num_associado | string | Número da carteira do associado no TopSaúde (exclusivo TMS) |
| 6 | cod_ts | double | Código interno do beneficiário no TopSaúde (exclusivo TMS) |
| 7 | cod_ts_titular | double | Código interno do titular vinculado no TopSaúde (exclusivo TMS) |
| 8 | nrocpfcliente | decimal(20,0) | CPF do beneficiário |
| 9 | dtanascimento | date | Data de nascimento |
| 10 | nmecliente | string | Nome completo do beneficiário |
| 11 | nroconveniada | bigint | Código da conveniada/patrocinadora |
| 12 | sglconveniada | string | Sigla da conveniada |
| 13 | nmeconveniada | string | Nome da conveniada |
| 14 | nrostaconveniadaespecial | int | Indicador se a conveniada possui status especial |
| 15 | nrostareciprocidade | int | Indicador de reciprocidade do beneficiário |
| 16 | nrovinculo | double | Código do vínculo |
| 17 | desvinculo | string | Descrição do vínculo (TITULAR, CONJUGE, FILHO(A)...) |
| 18 | nrosexo | int | Código numérico do sexo (1-Feminino, 2-Masculino, -1-Não encontrado) |
| 19 | sglsexo | string | Sigla do sexo (M/F) |
| 20 | nmesexo | string | Descrição do sexo (MASCULINO/FEMININO) |
| 21 | nroidade | bigint | Idade na data de referência |
| 22 | desfaixaetariaans | string | Faixa etária conforme regras da ANS |
| 23 | nrocusteio | double | Código do tipo de custeio/patrocínio |
| 24 | descusteio | string | Descrição do custeio (ex.: CO-PATROCINADO, BEN-INSS) |
| 25 | nroua | int | Código da Unidade de Atendimento de vinculação |
| 26 | nroplano | int | Código do plano contratado |
| 27 | sglplano | string | Sigla do plano |
| 28 | nmeplano | string | Nome do plano |
| 29 | nrositconveniada | double | Código da situação na conveniada |
| 30 | sglgrpconveniada | string | Sigla do grupo da conveniada |
| 31 | sitconveniada | string | Descrição da situação na conveniada (Ativo, Aposentado...) |
| 32 | nromotivogeap | double | Código do motivo de cancelamento (regras GEAP) |
| 33 | desmotivogeap | string | Descrição do motivo de cancelamento (GEAP) |
| 34 | nromotivoans | int | Código do motivo de cancelamento (ANS) |
| 35 | desmotivoans | string | Descrição do motivo de cancelamento (ANS) |
| 36 | nromotivotitulargeap | double | Código do motivo de cancelamento do titular associado |
| 37 | desmotivotitulargeap | string | Descrição do motivo de cancelamento do titular |
| 38 | nrojstcancelamento | int | Código da justificativa do cancelamento (apenas SISGEAP) |
| 39 | dtainscricao | timestamp | Data de inscrição |
| 40 | dtacancelamento | date | Data de cancelamento atual |
| 41 | dtaultimocancelamento | date | Último cancelamento no histórico (apenas TMS) |
| 42 | dtaretorno | timestamp | Data de retorno (TMS infere pelo histórico) |
| 43 | nrotpobeneficiario | int | Código do tipo (1-Titular, 2-Dependente, 3-Agregado) |
| 44 | tpobeneficiario | string | Tipo (TITULAR, DEPENDENTE, AGREGADO) |
| 45 | nromunicipio | double | Código IBGE do município de residência |
| 46 | nrodetsitbeneficiario | int | **Situação detalhada no mês**: 1-Ingresso, 2-Reingresso, 4-Ativo/Manutenção, 5-Cancelado, 99-Cancelamento pós-ingresso, 999-Outros (TMS deriva do snapshot anterior) |
| 47 | nrodependentes | int | Quantidade de dependentes (apenas legado <202603) |
| 48 | nrocancelamento | int | Código de cancelamento extra (apenas legado <202603) |
| 49 | qtdcliente | int | Flag quantitativo (sempre 1, para agrupamentos) |
| 50 | nrouaproprietaria | int | Código da UA proprietária |
| 51 | ua_proprietaria | string | Nome/estado da UA proprietária |
| 52 | nrofaixaremuneracaoans | int | Código da faixa de remuneração (ANS) |
| 53 | desfaixaremuneracaoans | string | Descrição da faixa de remuneração (ANS) |
| 54 | nrofaixaremuneracaoansdependentes | int | Faixa de remuneração de dependentes (apenas legado) |
| 55 | nroplanoanterior | int | Plano anterior |
| 56 | nrouaproprietariaanterior | int | UA proprietária anterior (apenas legado) |
| 57 | nrostaliminar | int | Indicador de liminar judicial (apenas legado) |
| 58 | dtacarga | date | Data de execução/processamento da query |
| 59 | juncaofiltro | int | Apenas legado |
| 60 | database_pred | string | Data base da predição (apenas legado) |
| 61 | origem | string | Sistema de origem ('TMS' ou 'SISGEAP') |
| 62 | flg_retorno_pos_cancelamento | int | Flag (1/0): retornou no mesmo mês após cancelamento (TMS) |
| 63 | flg_transferencia_contrato | int | Flag de transferência de contrato (nulo/0) |
| 64 | flg_retroativo | int | Flag (1/0): movimentação com data efetiva anterior ao início do mês de referência (TMS) |

## Amostra de dados (2 linhas)

| anomescarga | nroinscricao | nmecliente | nmeplano | tpobeneficiario | sitconveniada | nrodetsitbeneficiario | desfaixaetariaans | origem |
|---|---|---|---|---|---|---|---|---|
| 202608 | 102116 | SILVANI BATISTA FERREIRA | GEAP PARA VOCÊ RS | TITULAR | Aposentado | 4 | DE 59 ANOS OU MAIS | TMS |
| 202608 | 1025339 | RAUL FERNANDO GARCIA | GEAP REFERÊNCIA | TITULAR | Não Informado/Outros | 4 | DE 49 A 53 ANOS | TMS |

## Observações

- **Sempre filtrar por `anomescarga`** (partição mensal).
- `nrodetsitbeneficiario` é a classificação oficial do status mensal (usar para
  elegibilidade: 4 = Ativo/Manutenção).
- Registros TMS têm `nroinscricao`/`seqcliente` nulos; registros SISGEAP têm
  `cod_ts`/`num_associado` nulos — para joins, escolher a chave conforme o sistema
  de origem da tabela parceira.
- Flags `flg_*` (TMS) ajudam a detectar movimentações atípicas (retorno pós-cancelamento, retroativo).

## Consultas de referência

```sql
-- População elegível no mês, por plano e UF
SELECT nmeplano, ua_proprietaria, COUNT(*) AS qtd
FROM prata.carteira_beneficiario
WHERE anomescarga = '202608'
  AND nrodetsitbeneficiario IN (1, 2, 4)
GROUP BY nmeplano, ua_proprietaria
ORDER BY qtd DESC;

-- Movimentações do mês (ingressos/cancelamentos)
SELECT nrodetsitbeneficiario,
       CASE nrodetsitbeneficiario
         WHEN 1 THEN 'Ingresso' WHEN 2 THEN 'Reingresso'
         WHEN 4 THEN 'Ativo' WHEN 5 THEN 'Cancelado'
         ELSE 'Outros' END AS descricao,
       COUNT(*) AS qtd
FROM prata.carteira_beneficiario
WHERE anomescarga = '202608'
GROUP BY nrodetsitbeneficiario;
```
