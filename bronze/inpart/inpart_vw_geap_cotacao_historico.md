# inpart_vw_geap_cotacao_historico

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Auditoria de eventos da cotação: cada ação (`acao`, `cdacao`) registrada por
usuário (`nmusuario`) com data/hora (`dthist`), envolvendo cotação
(`idcotacao`), hospital (`idhospital`), item (`idcotacaoitem`) e fabricante.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idhistcotacao | bigint | Id do evento (histórico) |
| 2 | idseguradora | int | Id da seguradora (2262 = GEAP) |
| 3 | idhospital | int | Id do hospital no Inpart |
| 4 | idcotacao | int | Id da cotação (numerocotacao) |
| 5 | idusuario | int | Id do usuário |
| 6 | nmusuario | string | Nome do usuário |
| 7 | idsucursal | int | Id da sucursal |
| 8 | dtcotacao | string | Data da cotação (ISO com T) |
| 9 | dtcirurgia | string | Data da cirurgia |
| 10 | nmhoracirurgia | string | Hora da cirurgia |
| 11 | dthist | string | Data/hora do evento |
| 12 | cdacao | int | Código da ação (ex.: 35, 287) |
| 13 | acao | string | Descrição da ação (ex.: "Resposta do Fornecedor à Cotação") |
| 14 | status | string | Status resultante |
| 15 | idcotacaoitem | int | Id do item da cotação |
| 16 | fabricante | string | Fabricante |
| 17 | idcliente | int | Id do cliente/hospital |
| 18 | dsobservacao | string | Observação |
| 19 | cdstatus | int | Código do status |
| 20 | idmotivoacao | int | Id do motivo da ação |
| 21 | dataultimaalteracao | timestamp(3) | Última alteração |
| 22 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idhistcotacao | idcotacao | idhospital | nmusuario | cdacao | acao |
|---|---|---|---|---|---|
| 106653179 | 31699 | 48788 | Jessica Brazao | 35 | Resposta do Fornecedor à Cotação |
| 106653185 | 31495 | 48697 | Dionizio Alves Ramos | 287 | Fornecedor não participante da cotação |

## Observações

- `idcotacao` aqui é o `numerocotacao` (sem `idcliente`/`idconvenio`) — para
  ligar à `inpart_vw_geap_cotacao`, combinar `idcotacao` + `idcliente` +
  `idseguradora`.
- Ideal para análise de fluxo e gargalos (ex.: tempo até resposta).

## Consultas de referência

```sql
-- Eventos de uma cotação
SELECT dthist, nmusuario, acao, status
FROM bronze.inpart_vw_geap_cotacao_historico
WHERE idcotacao = 31699 AND idcliente = 49671
ORDER BY dthist;
```
