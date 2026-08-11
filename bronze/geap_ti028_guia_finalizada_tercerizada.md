# geap_ti028_guia_finalizada_tercerizada

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | SISGEAP — integração com terceirizada (TI028) |

## Descrição

Guias finalizadas enviadas à terceirizada (TI028): relação entre a guia
finalizada do SISGEAP (`nroguiafinalizada`), o protocolo externo/remessa do
TMS (`nroprotocoloexterno`) e o protocolo TISS, com status de envio e
transferência. É o elo usado na query de demandas para ligar a GSP à remessa
TMS via `nroprotocoloexterno`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nroguiafinalizada | bigint | Guia finalizada (junção com faturamento_consolidado) |
| 2 | nroprotocoloexterno | decimal(18,0) | Protocolo externo (remessa TMS) — decimal(18,0) |
| 3 | nroprotocolo | integer | Protocolo interno |
| 4 | nrotercerizada | integer | Código da terceirizada |
| 5 | staenvio | varchar | Status de envio |
| 6 | dtenvio | timestamp(3) | Data de envio |
| 7 | statransferido | boolean | Transferido/integrado (0/1) |
| 8 | dtaintegracao | timestamp(3) | Data da integração |
| 9 | userid | decimal(11,0) | Usuário da integração |
| 10 | dtacancelamento | timestamp(3) | Data de cancelamento |

## Observações

- Junção: `nroguiafinalizada` ↔ `faturamento_consolidado.NroGuiaFinalizada`.
- `nroprotocoloexterno` é `decimal(18,0)` — iguala a `geap_ti029.num_grd` (integer) com cast implícito.
- `statransferido` é `boolean`; `userid` é `decimal(11,0)`.
- Existe variação `geap_ti028_guia_finalizada_tercerizada_fat`.
- Volume: 2.998.112 linhas (ago/2026).

## Consultas de referência

```sql
SELECT nroguiafinalizada, nroprotocoloexterno, staenvio, statransferido, dtaintegracao
FROM bronze.geap_ti028_guia_finalizada_tercerizada
LIMIT 10;```
