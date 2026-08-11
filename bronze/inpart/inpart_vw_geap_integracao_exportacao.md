# inpart_vw_geap_integracao_exportacao

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Agenda de exportações do Inpart para a GEAP via webservice (ex.: "Exportar
pedido aprovado"): registro por cotação/pedido com data agendada, status da
integração e flags de erro. Base do log detalhado em
`inpart_vw_geap_integracao_exportacao_log`.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idintegracaoexportacao | bigint | Id da exportação |
| 2 | idintegracaotipo | int | Tipo de integração (ex.: 26 = exportar pedido aprovado) |
| 3 | idcotacao | int | Id da cotação |
| 4 | idcliente | int | Id do hospital cliente |
| 5 | idseguradora | int | Id da seguradora (2262 = GEAP) |
| 6 | idsucursal | int | Id da sucursal |
| 7 | dtagendamentointegracao | timestamp(3) | Data agendada da integração |
| 8 | codstatusintegracao | int | Status (0 = pendente, 1 = processado...) |
| 9 | idpedido | int | Id do pedido |
| 10 | idimportacao | int | Id da importação (se aplicável) |
| 11 | flerroenviado | boolean | Flag: erro enviado |
| 12 | iddistribuidor | int | Id do distribuidor |
| 13 | nmintegracaotipo | string | Nome do tipo de integração |
| 14 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idintegracaoexportacao | idintegracaotipo | nmintegracaotipo | idcliente | codstatusintegracao | idpedido |
|---|---|---|---|---|---|
| 14619623 | 26 | Exportar pedido aprovado | 49368 | 0 | 1 |
| 14619676 | 26 | Exportar pedido aprovado | 49965 | 1 | 1 |

## Observações

- `idcotacao` e `idpedido` = 1 na amostra — possivelmente IDs não populados
  corretamente em alguns registros; validar antes de join direto.
- Junção com o log: `inpart_vw_geap_integracao_exportacao_log`
  por `idintegracaoexportacao`.

## Consultas de referência

```sql
-- Exportações pendentes
SELECT idintegracaoexportacao, nmintegracaotipo, dtagendamentointegracao, codstatusintegracao
FROM bronze.inpart_vw_geap_integracao_exportacao
WHERE codstatusintegracao = 0
ORDER BY dtagendamentointegracao;
```
