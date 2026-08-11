# faturamento_eventos

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Eventos de faturamento por item de GSP: serviço realizado e tipo de evento
(Consulta Eletiva, Exames, etc.). Tabela de eventos associados às guias
quitadas, sem valores.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nrogsp | decimal(12,0) | Número da GSP |
| 2 | nrofolha | int | Número da folha |
| 3 | nroitem | int | Número do item |
| 4 | nrotpoitem | decimal(12,0) | Tipo do item |
| 5 | nroservico | bigint | Código do serviço/procedimento |
| 6 | nmeservico | string | Nome do serviço |
| 7 | tpoevento | string | Tipo de evento (Exames, Consulta Eletiva...) |
| 8 | num_pedido | varchar | Número do pedido |
| 9 | tipo | string | Tipo |
| 10 | pedido_primario | string | Pedido primário |

## Amostra de dados (2 linhas)

| nrogsp | nmeservico | tpoevento |
|---|---|---|
| 2376890615 | ECODOPPLERCARDIOGRAMA TRANSTORÁCICO | Exames |
| 2376911744 | CONSULTA EM CONSULTÓRIO (NO HORÁRIO NORMAL OU PREESTABELECIDO) | Consulta Eletiva |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Complementa `faturamento_consolidado` (join por nrogsp/nrofolha/nroitem).

## Consultas de referência

```sql
-- Distribuição de eventos por tipo
SELECT tpoevento, COUNT(*) AS qtd
FROM prata.faturamento_eventos
GROUP BY tpoevento
ORDER BY qtd DESC;
```
