# faturamento_opme_sisgeap

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Faturamento de OPME pelo sistema SISGEAP com processo de leilão: lances e
valores descontados por item OPME associado a autorização e carteira. Registra
o valor informado, calculado, lance e desconto por leilão.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | dtaatendimento | timestamp | Data do atendimento |
| 2 | nroleilao | bigint | Número do leilão |
| 3 | nrosenhaautorizacao | decimal(11,0) | Senha da autorização |
| 4 | nrocartao | decimal(16,0) | Número da carteira |
| 5 | tabela | string | Origem (GUIA_QUITADA) |
| 6 | vlrtotalinformadoprestador | decimal(19,4) | Valor total informado pelo prestador |
| 7 | vlrcalculado | decimal(19,4) | Valor calculado |
| 8 | vlrglosa | decimal(20,4) | Valor da glosa |
| 9 | vlrunitariodescontado | decimal(19,4) | Valor unitário descontado |
| 10 | vlrdesconto | decimal(19,4) | Valor do desconto |
| 11 | vlrlance | decimal(19,4) | Valor do lance |
| 12 | vlrlancetotal | decimal(19,4) | Valor total do lance |

## Amostra de dados (2 linhas)

| dtaatendimento | nroleilao | nrocartao | vlrcalculado | vlrunitariodescontado | vlrlance | vlrlancetotal |
|---|---|---|---|---|---|---|
| 2020-09-30 | 623324 | 901001517070037 | 80.0000 | 40.0000 | 40.0000 | 80.0000 |
| 2026-02-25 | 1295896 | 901000557240083 | 30400.0000 | 30400.0000 | 30400.0000 | 30400.0000 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `vlrlance` = lance vencedor; `vlrlancetotal` = total pago; diferença entre
  `vlrcalculado` e lance indica economia obtida no leilão.
- Join com demais faturamentos pela `nrosenhaautorizacao`.

## Consultas de referência

```sql
-- Economia média em leilões de OPME
SELECT ROUND(AVG(vlrcalculado - vlrlancetotal), 2) AS economia_media
FROM prata.faturamento_opme_sisgeap
WHERE vlrlancetotal > 0;

-- Maiores lances pagos
SELECT dtaatendimento, nroleilao, vlrlancetotal
FROM prata.faturamento_opme_sisgeap
ORDER BY vlrlancetotal DESC
LIMIT 20;
```
