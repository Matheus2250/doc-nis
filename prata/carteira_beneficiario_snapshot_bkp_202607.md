# carteira_beneficiario_snapshot_bkp_202607

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

**Backup** da tabela `carteira_beneficiario_snapshot` (cópia de segurança com
sufixo do mês `202607`). Estrutura idêntica à tabela `carteira_beneficiario_snapshot`
(68 colunas, incluindo `data_snapshot` como partição).

## Estrutura

Mesmas colunas de `carteira_beneficiario_snapshot` (ver `carteira_beneficiario.md`
para o significado de cada coluna):

- Colunas comuns da carteira: `anomescarga`, `nroinscricao`, `seqcliente`,
  `cod_entidade_ts`, `num_associado`, `cod_ts`, `cod_ts_titular`, `nrocpfcliente`,
  `dtanascimento`, `nmecliente`, `nroconveniada`, `sglconveniada`, `nmeconveniada`,
  `nrostaconveniadaespecial`, `nrostareciprocidade`, `nrovinculo`, `desvinculo`,
  `nrosexo`, `sglsexo`, `nmesexo`, `nroidade`, `desfaixaetariaans`, `nrocusteio`,
  `descusteio`, `nroua`, `nroplano`, `sglplano`, `nmeplano`, `nrositconveniada`,
  `sglgrpconveniada`, `sitconveniada`, `nromotivogeap`, `desmotivogeap`,
  `nromotivoans`, `desmotivoans`, `nromotivotitulargeap`, `nrojstcancelamento`,
  `dtainscricao`, `dtacancelamento`, `dtaultimocancelamento`, `dtaretorno`,
  `nrotpobeneficiario`, `tpobeneficiario`, `nromunicipio`, `nrodetsitbeneficiario`,
  `nrodependentes`, `nrocancelamento`, `qtdcliente`, `nrouaproprietaria`,
  `nrofaixaremuneracaoans`, `desfaixaremuneracaoans`,
  `nrofaixaremuneracaoansdependentes`, `nroplanoanterior`,
  `nrouaproprietariaanterior`, `nrostaliminar`, `dtacarga`, `juncaofiltro`,
  `database_pred`, `origem`, `flg_transferencia_contrato`,
  `flg_retorno_pos_cancelamento`
- Colunas extras do snapshot:

| Coluna | Tipo | Descrição |
|---|---|---|
| data_snapshot | varchar | Partição: data do snapshot (ex.: 2026-07-01) |
| desmotivotitulargeap | string | Descrição do motivo de cancelamento do titular |
| nromunicipioresidencia | double | Código IBGE do município de residência |
| ua_proprietaria | string | UA proprietária |
| nmeuaproprietaria | string | Nome/estado da UA proprietária |
| descrmotivamentocancelamentotitular | string | Descrição do motivo de cancelamento do titular (variação de `desmotivotitulargeap`) |
| flg_retroativo | int | Indicador de lançamento retroativo |

## Amostra de dados (1 linha)

| data_snapshot | anomescarga | nroinscricao | nmecliente | nmeplano | tpobeneficiario | origem |
|---|---|---|---|---|---|---|
| 2026-07-01 | 201903 | 1157117 | VICTOR GAUJAC | GEAPSAUDE II | DEPENDENTE | SISGEAP |

## Observações

- Tabela de backup: **preferir sempre `carteira_beneficiario_snapshot`** em
  consultas; usar esta apenas para auditoria/comparação do período julho/2026.
- O conteúdo cobre cargas históricas (ex.: 2019) fotografadas em 2026-07.
