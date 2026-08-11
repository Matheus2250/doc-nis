# remessa_inpart

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Remessas/contas de OPME do sistema Inpart: autorizações de OPME com fornecedor,
prestador, GRD (guia), valores das contas lidas e total na autorização.
Complementa o fluxo de OPME (ver `opme`, `opme_pedido` — fonte Inpart).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | senhaconvenio | string | Senha do convênio (autorização) |
| 2 | situacao | string | Situação (Autorizado...) |
| 3 | data_solicitacao | timestamp | Data da solicitação |
| 4 | data_autorizacao | timestamp | Data da autorização |
| 5 | num_autorizacao | varchar | Número da autorização |
| 6 | mes_ano_ref | timestamp | Mês/ano de referência |
| 7 | num_grd | varchar | Número da GRD (guia de remessa de despesas) |
| 8 | cod_fornecedor_opme | varchar | Código do fornecedor de OPME |
| 9 | cod_prestador | varchar | Código do prestador |
| 10 | nome_prestador | string | Nome do prestador/fornecedor |
| 11 | valor_contas_lidas | decimal(19,2) | Valor das contas lidas |
| 12 | nome_situacao | string | Situação do pagamento (Enviada pgto - ok...) |
| 13 | valor_total_na_autorizacao | decimal(19,2) | Valor total autorizado |

## Amostra de dados (2 linhas)

| senhaconvenio | num_autorizacao | num_grd | nome_prestador | valor_contas_lidas | valor_total_na_autorizacao |
|---|---|---|---|---|---|
| 8430220-1 | 7489494 | 166552823 | Vida Saude Comercio e Representacoes Ltda | 6800.00 | 13600.00 |
| 8408562-1 | 8046239 | 157231060 | Cirurgica Tocantins Distribuidora de Produtos Medicos Hospitalares Ltda | 2560.00 | 5120.00 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `valor_contas_lidas` ≤ `valor_total_na_autorizacao` (lido vs autorizado).

## Consultas de referência

```sql
-- Contas lidas vs autorizado por fornecedor
SELECT nome_prestador,
       SUM(valor_contas_lidas) AS contas_lidas,
       SUM(valor_total_na_autorizacao) AS autorizado
FROM prata.remessa_inpart
GROUP BY nome_prestador
ORDER BY autorizado DESC
LIMIT 20;
```
