# opme_pedido

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Itens de OPME por pedido (modalidades Reverso, Pré-cirúrgico, etc.): mesma
estrutura de `opme`, mas identificados por `chavepedido` e com `modalidade`.
Origem pode ser SISGEAP ou Inpart.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | anomes | string | Ano-mês de referência (ex.: "202409"; às vezes date) |
| 2 | dtainicio | varchar | Data de início do pedido |
| 3 | dtaautorizacao | timestamp | Data da autorização |
| 4 | chavepedido | string | Chave do pedido |
| 5 | senhaconvenio | string | Senha do convênio |
| 6 | situacao | string | Situação (Compra Autorizada, Encerrado...) |
| 7 | modalidade | string | Modalidade (Reverso, Pré-cirúrgico...) |
| 8 | nrocartao | varchar | Número da carteira |
| 9 | nroinscricao | varchar | Inscrição do beneficiário |
| 10 | seqcliente | varchar | Sequencial do cliente |
| 11 | nmeplano | string | Nome do plano |
| 12 | uf_beneficiario | string | UF do beneficiário |
| 13 | nrocontratado | varchar | Código do contratado |
| 14 | nmecontratado | string | Nome do contratado |
| 15 | uf_contratado | string | UF do contratado |
| 16 | nroservico | varchar | Código do serviço |
| 17 | nroregistroanvisa | string | Registro ANVISA |
| 18 | desproduto | string | Descrição do produto |
| 19 | nroitem | varchar | Número do item |
| 20 | vlrlance | decimal | Valor do lance |
| 21 | vlrlancetotal | decimal | Valor total do lance |
| 22 | qtd_solicitada | decimal | Quantidade solicitada |
| 23 | qtdautorizada | decimal | Quantidade autorizada |
| 24 | procedimento_principal | string | Procedimento principal |
| 25 | fonte | string | Origem (SISGEAP, Inpart) |

## Amostra de dados (2 linhas)

| chavepedido | situacao | modalidade | desproduto | vlrlancetotal | fonte |
|---|---|---|---|---|---|
| 1102953 | Compra Autorizada | Reverso | LÂMINA DE BISTURI DESCARTÁVEL EM AÇO CARBONO | 155.96 | SISGEAP |
| 157-49341-2262 | Encerrado | Pré-cirúrgico | Kit de Anestesia com Localizador de Nervo... | 75000.0 | Inpart |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `anomes` pode vir como string ou date conforme a carga — validar ao filtrar.
- `fonte` distingue fluxos SISGEAP vs Inpart.

## Consultas de referência

```sql
-- Pedidos por modalidade e situação
SELECT modalidade, situacao, COUNT(*) AS qtd
FROM prata.opme_pedido
GROUP BY modalidade, situacao
ORDER BY modalidade, qtd DESC;
```
