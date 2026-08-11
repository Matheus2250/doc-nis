# iron_pessoa

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Pessoas registradas na plataforma Iron com controle de envio: dados cadastrais
e de endereço, datas de inclusão/exclusão, `dat_para_envio`/`dat_enviado` e a
ação (`A` = alteração, `I` = inclusão). Relacionada a `beneficiarios_iron`
(cadastro mestre na Iron) e `envio_beneficiarios_iron`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | id_iron | varchar | Id na plataforma Iron |
| 2 | cod_cliente | bigint | Código do cliente |
| 3 | num_carteira | string | Número da carteira |
| 4 | nom_pessoa | string | Nome da pessoa |
| 5 | dat_nascimento | string | Data de nascimento (DD/MM/AAAA) |
| 6 | num_documento | string | CPF |
| 7 | num_telefone | string | Telefone |
| 8 | txt_email | string | E-mail |
| 9 | e_dependente | varchar | Flag: é dependente |
| 10 | nom_plano | string | Nome do plano |
| 11 | data_inclusao | date | Data de inclusão |
| 12 | data_exclusao | date | Data de exclusão |
| 13 | tipo_pessoa | string | Tipo (T/D) |
| 14 | ind_sexo | string | Sexo (M/F) |
| 15 | usuario_ativo | varchar | Flag: ativo |
| 16 | logradouro | string | Logradouro |
| 17 | numero | string | Número do endereço |
| 18 | nrocep | string | CEP |
| 19 | nmecidade | string | Cidade |
| 20 | uf | string | UF |
| 21 | dat_para_envio | date | Data agendada para envio |
| 22 | dat_enviado | date | Data em que foi enviado |
| 23 | ind_acao | string | Ação (A = Alteração, I = Inclusão) |
| 24 | cod_cliente_titular | bigint | Código do cliente titular |
| 25 | num_carteira_titular | string | Número da carteira do titular |

## Amostra de dados (2 linhas)

| cod_cliente | nom_pessoa | e_dependente | uf | dat_para_envio | dat_enviado | ind_acao | cod_cliente_titular |
|---|---|---|---|---|---|---|---|
| 1283769002 | SAMUEL COSTA MAIA | true | RR | 2026-08-03 | 2026-08-03 | A | 1283769000 |
| 1313024000 | RAISSA PEREIRA SANTOS | false | DF | 2026-08-03 | 2026-08-03 | A | (nulo) |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- `id_iron` nulo na amostra — validar preenchimento.
- `dat_para_envio` vs `dat_enviado`: se `dat_enviado` nulo, pendente de envio.

## Consultas de referência

```sql
-- Pessoas pendentes de envio
SELECT cod_cliente, nom_pessoa, dat_para_envio, ind_acao
FROM prata.iron_pessoa
WHERE dat_enviado IS NULL
ORDER BY dat_para_envio;
```
