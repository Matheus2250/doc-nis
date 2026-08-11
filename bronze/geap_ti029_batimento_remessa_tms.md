# geap_ti029_batimento_remessa_tms

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | SISGEAP — batimento TMS (TI029) |

## Descrição

Batimento remessa TMS × GSP (TI029): materializa o mapa oficial entre a conta
do TopSaúde e a GSP do SISGEAP — `cod_ts_conta` ↔ `nrogsp` (offset
+6.000.000.000), com remessa (`num_grd`), prestador, situação
(`ind_situacao` + `nome_situacao_remessa` denormalizada), valores
informado/aprovado/glosa, reversão (`num_grd_srcrev`) e estado da integração
(`finalizado`). É o batimento que a query de demandas de remessa usa para
confrontar os dois sistemas.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_ts_conta | bigint | Conta TopSaúde (cod_ts_conta + 6000000000 = nrogsp) |
| 2 | nrogsp | bigint | GSP do SISGEAP (junção com faturamento_consolidado.Nrogsp) |
| 3 | mes_ano_ref | timestamp(3) | Mês/ano de referência (competência) |
| 4 | cod_prestador | bigint | Prestador/contratado |
| 5 | ind_situacao | bigint | Situação (→ ts_situacao_remessa) |
| 6 | num_grd | integer | Remessa (GRD) — integer |
| 7 | num_associado | varchar | Matrícula do associado |
| 8 | val_total_informado | decimal(18,2) | Valor informado |
| 9 | val_total_aprovado | decimal(18,2) | Valor aprovado |
| 10 | val_total_glosa | decimal(18,2) | Glosa |
| 11 | val_aprovado_dif | decimal(18,2) | Diferença do aprovado |
| 12 | val_total_aprovado_dif | decimal(18,2) | Diferença do aprovado total |
| 13 | nome_situacao_remessa | varchar | Nome da situação (denormalizado) |
| 14 | finalizado | varchar | Estado da integração/finalização |
| 15 | data_emissao | timestamp(3) | Data de emissão |
| 16 | cod_ts_nr | bigint | NR TopSaúde |
| 17 | num_guia | varchar | Guia |
| 18 | cod_cbo_exec | bigint | CBO do executante |
| 19 | cod_cbo_solic | bigint | CBO do solicitante |
| 20 | cod_cbo | bigint | CBO |
| 21 | ind_tipo_alta | integer | Tipo de alta |
| 22 | data_digitacao | timestamp(3) | Data de digitação |
| 23 | data_entrega | timestamp(3) | Data de entrega |
| 24 | mes_ano_ref_srcrev | timestamp(3) | Mês/ano de referência da reversão |
| 25 | num_grd_srcrev | bigint | Remessa origem (reversão) |
| 26 | data_solicitacao_rev | timestamp(3) | Data de solicitação da revisão |
| 27 | data_abertura | timestamp(3) | Data de abertura |
| 28 | num_declara_obito | varchar | Número (identificador) |
| 29 | num_declara_obito_1 | varchar | Número (identificador) |
| 30 | num_declara_obito_2 | varchar | Número (identificador) |
| 31 | num_declara_obito_3 | varchar | Número (identificador) |
| 32 | num_declara_obito_4 | varchar | Número (identificador) |
| 33 | num_declara_obito_5 | varchar | Número (identificador) |
| 34 | num_declara_obito_6 | varchar | Número (identificador) |
| 35 | num_declara_obito_7 | varchar | Número (identificador) |
| 36 | dtacarga | timestamp(3) | Data de carga |
| 37 | database_pred | varchar | Origem no banco legado (database_pred) |

## Amostra de dados

| cod_ts_conta | nrogsp | mes_ano_ref | cod_prestador | num_grd | val_total_informado | val_total_aprovado | val_total_glosa | nome_situacao_remessa | finalizado | data_emissao |
|---|---|---|---|---|---|---|---|---|---|---|
| 172441655 | 6172441655 | 2026-08-01 00:00:00.000 | 27009190 | 172441654 | 24850.00 | 24850.00 | 0.00 | Enviada pgto - ok | Integrado Finalização SISGEAP | 2026-08-05 17:15:31.000 |
| 172441007 | 6172441007 | 2026-08-01 00:00:00.000 | 23029609 | 172441006 | 35000.00 | 35000.00 | 0.00 | Enviada pgto - ok | Integrado Finalização SISGEAP | 2026-08-05 17:14:58.000 |
| 172440690 | 6172440690 | 2026-08-01 00:00:00.000 | 15048136 | 172440689 | 15625.00 | 15625.00 | 0.00 | Enviada pgto - ok | Integrado Finalização SISGEAP | 2026-08-05 17:14:17.000 |
| 172440462 | 6172440462 | 2026-08-01 00:00:00.000 | 9018905 | 172440461 | 1900.00 | 1900.00 | 0.00 | Enviada pgto - ok | Integrado Finalização SISGEAP | 2026-08-05 17:13:45.000 |
| 172439698 | 6172439698 | 2026-08-01 00:00:00.000 | 21092532 | 172439697 | 52000.00 | 52000.00 | 0.00 | Enviada pgto - ok | Integrado Finalização SISGEAP | 2026-08-05 17:13:13.000 |

## Observações

- Ponte confirmada na amostra: `cod_ts_conta` 172441655 → `nrogsp` 6172441655 (offset 6.000.000.000).
- `cod_ts_conta`/`nrogsp`/`num_grd_srcrev` são `bigint`; `ind_situacao` é `bigint` (dicionário `ts_situacao_remessa` é `double` — cast).
- `num_grd` (integer) ↔ `geap_ti028.nroprotocoloexterno` (decimal(18,0)) — cast implícito no join.
- `finalizado` traz o estado da integração com o SISGEAP (ex.: 'Integrado Finalização SISGEAP').
- Existe variação `ts_ti029_batimento_remessa_tms` (mesma origem TopSaúde).
- Volume: 21.030.295 linhas (ago/2026).

## Consultas de referência

```sql
SELECT cod_ts_conta, nrogsp, num_grd, cod_prestador, ind_situacao,
       nome_situacao_remessa, val_total_informado, val_total_aprovado, val_total_glosa
FROM bronze.geap_ti029_batimento_remessa_tms
WHERE nrogsp = 6172441655;```
