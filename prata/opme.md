# opme

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Itens de OPME autorizados via cotação (SISGEAP): produto, registro ANVISA,
lance e valor total do lance, quantidades solicitada/autorizada, procedimento
principal associado e situação (Cancelado, Compra Autorizada...). Base da
gestão de autorização de OPME.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | anomes | string | Ano-mês de referência (ex.: "202408") |
| 2 | dtainicio | varchar | Data de início (solicitação) |
| 3 | dtaautorizacao | varchar | Data da autorização |
| 4 | chavecotacao | string | Chave da cotação |
| 5 | senhaconvenio | string | Senha do convênio (autorização) |
| 6 | situacao | string | Situação (Cancelado, Compra Autorizada...) |
| 7 | nrocartao | varchar | Número da carteira |
| 8 | nroinscricao | varchar | Inscrição do beneficiário |
| 9 | seqcliente | varchar | Sequencial do cliente |
| 10 | nmeplano | string | Nome do plano |
| 11 | uf_beneficiario | string | UF do beneficiário |
| 12 | nrocontratado | varchar | Código do prestador/fornecedor |
| 13 | nmecontratado | string | Nome do contratado |
| 14 | uf_contratado | string | UF do contratado |
| 15 | nroservico | varchar | Código do serviço |
| 16 | nroregistroanvisa | string | Registro ANVISA do produto |
| 17 | desproduto | string | Descrição do produto OPME |
| 18 | nroitem | varchar | Número do item |
| 19 | vlrlance | decimal | Valor do lance |
| 20 | vlrlancetotal | decimal | Valor total do lance (qtd × lance) |
| 21 | qtd_solicitada | decimal | Quantidade solicitada |
| 22 | qtdautorizada | decimal | Quantidade autorizada |
| 23 | procedimento_principal | string | Procedimento principal associado |
| 24 | fonte | string | Origem (SISGEAP) |

## Amostra de dados (2 linhas)

| anomes | situacao | desproduto | vlrlance | vlrlancetotal | qtdautorizada | procedimento_principal |
|---|---|---|---|---|---|---|
| 202408 | Cancelado | ALÇA DE RESSECÇÃO BIPOLAR | 1370.0 | 1360.0 | 1.0 | Ressecção endoscópica da próstata |
| 202409 | Compra Autorizada | CONECTORCOM FORÇA DE CONTATO | 2075.75 | 2075.75 | 1.0 | Ablação percutânea por cateter... |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `anomes` é string (ex.: "202408") — converter para int/date ao comparar.
- `senhaconvenio` é a chave de autorização (senha) — join com autorizações.

## Consultas de referência

```sql
-- Situações de autorização de OPME
SELECT situacao, COUNT(*) AS qtd
FROM prata.opme
GROUP BY situacao
ORDER BY qtd DESC;

-- Maiores autorizações de OPME por valor
SELECT dtaautorizacao, desproduto, vlrlancetotal, nmeplano
FROM prata.opme
ORDER BY vlrlancetotal DESC
LIMIT 20;
```
