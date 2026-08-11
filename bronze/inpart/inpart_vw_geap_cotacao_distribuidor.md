# inpart_vw_geap_cotacao_distribuidor

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Participação e linha do tempo de cada distribuidor dentro de uma cotação:
datas de abertura, envio ao fornecedor, resposta, encerramento, cancelamento
e usuários responsáveis. Uma linha por `chavecotacao` + `iddistribuidor`.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | chavecotacao | string | Chave da cotação |
| 2 | iddistribuidor | int | Id do distribuidor |
| 3 | dataintegradoipart | string | Data de integração ao Inpart (ISO com T) |
| 4 | dataencerraranalisecotacao | string | Fim da análise da cotação |
| 5 | usuarioencerraranalisecotacao | string | Usuário que encerrou a análise |
| 6 | dataabrircotacao | string | Abertura da cotação |
| 7 | usuarioabrircotacao | string | Usuário que abriu |
| 8 | dataenviofornecedor | string | Envio ao fornecedor |
| 9 | datarespostafornecedor | string | Resposta do fornecedor |
| 10 | dataencerramentocotacao | string | Encerramento da cotação |
| 11 | usuarioencerramentocotacao | string | Usuário que encerrou |
| 12 | datacancelarcotacao | string | Cancelamento da cotação |
| 13 | datafinalizarsemcotacao | string | Finalização sem cotação |
| 14 | datadescontinuar | string | Descontinuação |
| 15 | dataanalisebeneficios | string | Análise de benefícios |
| 16 | datavoltarstatus | string | Retorno de status |
| 17 | usuariovoltarstatus | string | Usuário do retorno de status |
| 18 | motivos | string | Motivos registrados |
| 19 | dtcotacao | timestamp(3) | Data da cotação |
| 20 | dataultimaalteracao | timestamp(3) | Última alteração |
| 21 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| chavecotacao | iddistribuidor | dataintegradoipart | dataenviofornecedor | datarespostafornecedor |
|---|---|---|---|---|
| 6949-49965-2262 | 275 | 2026-02-12T17:02:57 | 2026-02-19T16:42:19 | 2026-03-02T10:20:57 |
| 93-49787-2262 | 1562 | 2026-01-15T16:28:18 | 2026-01-15T18:52:22 | (nulo) |

## Observações

- Linha do tempo útil para SLA de cotação (envio → resposta por distribuidor).
- Colunas de data frequentemente nulas (evento não ocorrido).

## Consultas de referência

```sql
-- Tempo de resposta do fornecedor (dias)
SELECT chavecotacao, iddistribuidor,
       date_diff('day', CAST(dataenviofornecedor AS timestamp),
                         CAST(datarespostafornecedor AS timestamp)) AS dias_resposta
FROM bronze.inpart_vw_geap_cotacao_distribuidor
WHERE dataenviofornecedor IS NOT NULL AND datarespostafornecedor IS NOT NULL;
```
