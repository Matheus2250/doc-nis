# integracao_envio_iron

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Log de envio de beneficiários para a plataforma Iron: payload da resposta da
API, data da ocorrência, flag de sucesso e ação executada (I = inclusão).
Complementa `envio_beneficiarios_iron` com o resultado da integração.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_cliente | bigint | Código do cliente |
| 2 | num_carteira | string | Número da carteira |
| 3 | nom_pessoa | string | Nome da pessoa |
| 4 | dat_nascimento | string | Data de nascimento (DD/MM/AAAA) |
| 5 | num_documento | string | CPF |
| 6 | num_telefone | string | Telefone |
| 7 | txt_email | string | E-mail |
| 8 | e_dependente | varchar | Flag: é dependente |
| 9 | nom_plano | string | Nome do plano |
| 10 | data_inclusao | date | Data de inclusão |
| 11 | data_exclusao | date | Data de exclusão |
| 12 | tipo_pessoa | string | Tipo (T/D) |
| 13 | ind_sexo | string | Sexo (M/F) |
| 14 | usuario_ativo | varchar | Flag: ativo |
| 15 | logradouro | string | Logradouro |
| 16 | numero | string | Número do endereço |
| 17 | nrocep | string | CEP |
| 18 | nmecidade | string | Cidade |
| 19 | uf | string | UF |
| 20 | response_payload | string | Payload de resposta da API Iron |
| 21 | data_ocorrencia | timestamp | Data da ocorrência do envio |
| 22 | ind_sucesso | boolean | Flag: envio com sucesso |
| 23 | ind_acao | string | Ação (I = Inclusão, A = Alteração...) |
| 24 | num_carteira_titular | string | Número da carteira do titular |

## Amostra de dados (2 linhas)

| cod_cliente | nom_pessoa | uf | response_payload | data_ocorrencia | ind_sucesso | ind_acao |
|---|---|---|---|---|---|---|
| 1451736000 | HUDSON GONCALVES FERREIRA | DF | User Created Successfully! | 2026-08-03 | true | I |
| 1452438000 | ADINELIA DE OLIVEIRA FERREIRA | GO | User Created Successfully! | 2026-08-03 | true | I |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `response_payload` contém a mensagem da API — útil para diagnosticar falhas
  de integração (`ind_sucesso = false`).

## Consultas de referência

```sql
-- Falhas de integração
SELECT cod_cliente, nom_pessoa, response_payload, data_ocorrencia
FROM prata.integracao_envio_iron
WHERE ind_sucesso = false
ORDER BY data_ocorrencia DESC
LIMIT 20;
```
