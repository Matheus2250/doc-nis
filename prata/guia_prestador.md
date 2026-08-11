# guia_prestador

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Reconciliação de guias entre SISGEAP e TMS: situação da guia nos dois sistemas,
valores informados/calculados/glosa, e dados de recurso (apresentação de
recursos contra glosa/devolução), incluindo devolução e observações.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrocontratado | int | Código do prestador contratado |
| 2 | nmecontratado | string | Nome do prestador |
| 3 | nroprotocolo | varchar | Número do protocolo |
| 4 | nrolote | varchar | Número do lote |
| 5 | nrogsp | varchar | Número da GSP |
| 6 | dtaentrada | varchar | Data de entrada |
| 7 | dtaquitada | timestamp | Data de quitação |
| 8 | vlrinformado | decimal(19,4) | Valor informado |
| 9 | vlrcalculado | decimal(19,4) | Valor calculado |
| 10 | glosa | decimal(20,4) | Valor da glosa |
| 11 | situacao_sisgeap | string | Situação no SISGEAP (Devolvida...) |
| 12 | situacaotms | string | Situação no TMS |
| 13 | tem_recurso | string | Flag: tem recurso |
| 14 | nrogsprecsigeap | varchar | GSP do recurso no SISGEAP |
| 15 | nrogsprectms | varchar | GSP do recurso no TMS |
| 16 | remessarecsigeap | varchar | Remessa do recurso no SISGEAP |
| 17 | remessarectms | varchar | Remessa do recurso no TMS |
| 18 | situacao_rec_sisgeap | string | Situação do recurso no SISGEAP |
| 19 | situacao_rec_tms | string | Situação do recurso no TMS |
| 20 | dtaentrada_rec | varchar | Data de entrada do recurso |
| 21 | dtaquitada_rec | varchar | Data de quitação do recurso |
| 22 | vlrinformado_rec | decimal(19,4) | Valor informado do recurso |
| 23 | vlrcalculado_rec | decimal(19,4) | Valor calculado do recurso |
| 24 | vlrglosa_rec | decimal(20,4) | Glosa do recurso |
| 25 | dt_devolucao | timestamp | Data de devolução |
| 26 | obs_devolucao | string | Observação/motivo da devolução |

## Amostra de dados (2 linhas)

| nrogsp | situacao_sisgeap | situacaotms | dt_devolucao | obs_devolucao |
|---|---|---|---|---|
| 375896320 | Devolvida | Devolvida | 2021-03-25 20:00:00 | Serviço não cadastrado... |
| 3036290000000 | Devolvida | Devolvida | 2021-05-27 18:49:00 | Senha de autorização fora do escopo... |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Foco em guias devolvidas/recursos — útil para análise de glosa/devolução
  entre sistemas.

## Consultas de referência

```sql
-- Guias devolvidas por motivo
SELECT obs_devolucao, COUNT(*) AS qtd
FROM prata.guia_prestador
WHERE dt_devolucao IS NOT NULL
GROUP BY obs_devolucao
ORDER BY qtd DESC
LIMIT 20;
```
