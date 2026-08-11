# viw_rpt_report002

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

View do Relatório 002 — contas/GSP para pagamento: dados bancários do
contratado (banco, agência, conta), dados da GSP (lote, documento, carteira),
datas (entrada, base de cálculo, término, atendimento, quitação) e situação de
processamento. Usada para conferência de pagamentos e ordens de liberação (OL).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrocontratado | int | Código do contratado |
| 2 | nmecontratado | string | Nome do contratado |
| 3 | nrobanco | int | Número do banco |
| 4 | nroagencia | integer | Número da agência |
| 5 | dvagencia | string | Dígito verificador da agência |
| 6 | nrocontacorrente | decimal(12,0) | Número da conta corrente |
| 7 | dvcontacorrente | string | Dígito verificador da conta |
| 8 | logradouro | string | Logradouro do contratado |
| 9 | cidade | string | Cidade |
| 10 | uf | string | UF |
| 11 | tipogsp | varchar | Tipo de GSP |
| 12 | nrogsp | decimal(12,0) | Número da GSP |
| 13 | nrogspcontratado | varchar | GSP do contratado |
| 14 | nrolote | bigint | Número do lote |
| 15 | nrodocumento | int | Número do documento |
| 16 | nrocarteira | varchar | Número da carteira |
| 17 | dtaentrada | string | Data de entrada (DD/MM/AAAA) |
| 18 | vlrcalculado | decimal(19,4) | Valor calculado |
| 19 | referencia | string | Referência (ex.: "0017PMAR26") |
| 20 | sitprocessamento | varchar | Situação de processamento (código) |
| 21 | sitdescricao | string | Situação de processamento (Sem Homol. proc. Adm, Direx - PAGAMENTO...) |
| 22 | nrool | varchar | Número da ordem de liberação (OL) |
| 23 | dtabasecalculo | string | Data base do cálculo (DD/MM/AAAA) |
| 24 | dtaterm | string | Data término (DD/MM/AAAA) |
| 25 | dtaatend | string | Data do atendimento (DD/MM/AAAA) |
| 26 | dtaquitada | timestamp(3) | Data de quitação (DD/MM/AAAA) |

## Amostra de dados (2 linhas)

| nrocontratado | nmecontratado | nrogsp | vlrcalculado | sitdescricao | nrool | referencia |
|---|---|---|---|---|---|---|
| 25000012 | SOCIEDADE BENEFICENTE SAO CAMILO | 4514566991 | 5000.0000 | Sem Homol. proc. Adm | 25 | (nulo) |
| 8042446 | LEMES PAULA SERVICOS MEDICOS LTDA | 4514770579 | 430.0000 | Direx - PAGAMENTO | 8 | 0017PMAR26 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Datas em formato string DD/MM/AAAA — converter com `date_parse` ao filtrar.
- `sitdescricao` inclui rótulos de situação (Sem Homol. proc. Adm,
  Direx - PAGAMENTO...).

## Consultas de referência

```sql
-- Total por situação de processamento
SELECT sitdescricao, COUNT(*) AS qtd, SUM(vlrcalculado) AS total
FROM prata.viw_rpt_report002
GROUP BY sitdescricao
ORDER BY total DESC;
```
