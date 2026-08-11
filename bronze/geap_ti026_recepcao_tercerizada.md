# geap_ti026_recepcao_tercerizada

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | SISGEAP — integração com terceirizada (TI026) |

## Descrição

Recepção de guias finalizadas pela terceirizada (TI026): fila de
envio/recebimento de guias para processamento externo. `nroguiafinalizada`
liga à guia do SISGEAP; `nroprotocoloexterno` liga à remessa no TMS;
`statransferido`/`userid`/`dtaintegracao` registram a transferência para a
terceirizada. Na query de demandas de remessa, essa tabela alimenta a lógica
de situação da GSP no SISGEAP (Aguardando Liberação / Processando Liberação /
Remessa quitada (Pago) / Sem Finalização / Remessa Automática).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroaviso | integer | Número do aviso |
| 2 | nroprotocoloexterno | bigint | Protocolo externo (remessa TMS) |
| 3 | nroprotocolo | integer | Protocolo interno |
| 4 | nrotercerizada | integer | Código da terceirizada |
| 5 | dtenvio | timestamp(3) | Data de envio |
| 6 | dtarecebimento | timestamp(3) | Data de recebimento |
| 7 | dtacancelamento | timestamp(3) | Data de cancelamento |
| 8 | staenvio | varchar | Status de envio |
| 9 | nroprotocolotiss | integer | Protocolo TISS |
| 10 | statransferido | boolean | Transferido/integrado (0/1) |
| 11 | dtaintegracao | timestamp(3) | Data da integração |
| 12 | nroguiafinalizada | bigint | Guia finalizada (junção com faturamento_consolidado) |
| 13 | nrocontratado | integer | Contratado (prestador) |
| 14 | dtaimportacao | timestamp(3) | Data de importação |
| 15 | vlrremessa | decimal(19,4) | Valor da remessa |
| 16 | userid | decimal(11,0) | Usuário da integração |
| 17 | dtaliberacao | timestamp(3) | Data de liberação |
| 18 | stareferenciatransferida | boolean | Flag referência transferida |
| 19 | dtaagendamento | timestamp(3) | Data de agendamento |
| 20 | nrosituacaoremessa | integer | Situação da remessa |
| 21 | starecuperacao | boolean | Flag recuperação |
| 22 | nrotpogsp | integer | Tipo de GSP (18 = recurso/vinculada) |
| 23 | dtaemissao | timestamp(3) | Data de emissão |

## Observações

- Junção: `nroguiafinalizada` ↔ `faturamento_consolidado.NroGuiaFinalizada`.
- `statransferido` é `boolean`; `userid` é `decimal(11,0)` (NULL = transferência automática).
- `nrotpogsp` = 18 identifica GSP de recurso/vinculada.
- Existe variação `geap_ti026_recepcao_tercerizada_fat`.
- Volume: 2.818.518 linhas (ago/2026).

## Consultas de referência

```sql
SELECT nroguiafinalizada, nroprotocoloexterno, statransferido,
       userid, dtaintegracao, nrotpogsp
FROM bronze.geap_ti026_recepcao_tercerizada
LIMIT 10;```
