# inpart_vw_geap_integracao_exportacao_log

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Log detalhado das exportações para a GEAP: ação (`dsacao`), data/hora
(`dtlog`), usuário, e o **payload SOAP/XML completo** enviado (`strenviado`,
`strenvioxml`) com materiais utilizados (NF, descrição, código ANVISA,
fornecedor), além de retorno/erro (`dsretorno`, `dsretornoerro`). Fonte para
diagnóstico de falhas de integração (ex.: erro 502 Bad Gateway).

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idintegracaoexportacao_log | bigint | Id do log |
| 2 | idintegracaoexportacao | bigint | Id da exportação (FK) |
| 3 | idusuario | int | Id do usuário |
| 4 | dtlog | timestamp(3) | Data/hora do log |
| 5 | dsacao | string | Ação (ex.: "Erro ao enviar Pós Cirurgico") |
| 6 | strenviado | string | Payload SOAP/XML enviado (grande) |
| 7 | dsretorno | string | Retorno da integração |
| 8 | dsretornoerro | string | Mensagem de erro (ex.: "(502) Bad Gateway") |
| 9 | nmarquivo | string | Nome do arquivo |
| 10 | strenvioxml | string | Variante do XML enviado |
| 11 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (1 linha, campos-chave)

| idintegracaoexportacao_log | idintegracaoexportacao | dtlog | dsacao | dsretornoerro |
|---|---|---|---|---|
| 12707604 | 15711028 | 2026-07-26 01:01:55.790 | Erro ao enviar Pós Cirurgico | The remote server returned an unexpected response: (502) Bad Gateway. |

O campo `strenviado` contém o XML SOAP completo (ex.: `<MateriaisUtilizados>`
com `numeroNotaFiscal`, `qtdUtilizada`, `descricaoMaterial`, `codigoAnvisa`,
`valorUnitario`, `numeroPedido`...).

## Observações

- **Coluna `strenviado` é muito grande** (XML completo) — evitar `SELECT *`
  em volume; filtrar por `idintegracaoexportacao`/`dtlog`.
- O XML contém dados de materiais/beneficiários — tratar como dado sensível.
- `dsretornoerro` = "(502) Bad Gateway" recorrente em jul/2026 (falha no
  webservice destino).

## Consultas de referência

```sql
-- Erros recentes de integração
SELECT dtlog, dsacao, dsretornoerro
FROM bronze.inpart_vw_geap_integracao_exportacao_log
WHERE dsretornoerro IS NOT NULL AND dsretornoerro <> ''
ORDER BY dtlog DESC
LIMIT 50;
```
