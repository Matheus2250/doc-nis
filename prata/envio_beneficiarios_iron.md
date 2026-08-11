# envio_beneficiarios_iron

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Base de beneficiários enviados à plataforma Iron (integração externa): dados
cadastrais, carteira, plano, contato e endereço, com flags de dependência e
ativo. Relacionada a `integracao_envio_iron` e `beneficiarios_iron`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_cliente | string | Código do cliente (beneficiário) |
| 2 | cod_cliente_titular | string | Código do cliente titular (vazio para titulares) |
| 3 | num_carteira | decimal(16,0) | Número da carteira do beneficiário |
| 4 | nom_pessoa | string | Nome completo da pessoa |
| 5 | dat_nascimento | string | Data de nascimento (formato DD/MM/AAAA) |
| 6 | num_documento | decimal(11,0) | Número do documento (CPF) |
| 7 | num_telefone | string | Número de telefone |
| 8 | txt_email | string | E-mail |
| 9 | e_dependente | varchar | Flag: é dependente |
| 10 | tipo_pessoa | string | Tipo (T = titular, D = dependente) |
| 11 | nom_plano | string | Nome do plano |
| 12 | dat_inclusao | varchar | Data de inclusão |
| 13 | dat_exclusao | varchar | Data de exclusão (quando houver) |
| 14 | ind_sexo | string | Sexo (M/F) |
| 15 | usuario_ativo | varchar | Flag: usuário ativo |
| 16 | logradouro | string | Logradouro do endereço |
| 17 | numero | string | Número do endereço |
| 18 | nrocep | string | CEP |
| 19 | nmecidade | string | Cidade |
| 20 | uf | string | UF |

## Amostra de dados (3 linhas)

| cod_cliente | num_carteira | nom_pessoa | tipo_pessoa | nom_plano | usuario_ativo | uf |
|---|---|---|---|---|---|---|
| 658631004 | 1701006586310498 | JACKSON NICACIO ALVES DE SA | D | GEAP Para Você DF | true | GO |
| 1216470000 | 501012164700029 | EVERTON FELIX DA SILVA | T | GEAPREFERENCIA | false | DF |
| 1242800000 | 1301012428000005 | LUCIANE FONTAO DE LIMA | T | GEAP REFERENCIA VIDA | false | AM |

## Observações

- Estrutura obtida via `SELECT * LIMIT 3` (DESCRIBE não executado).
- `dat_nascimento` vem como string DD/MM/AAAA — converter para date.
- `cod_cliente_titular` vazio/nulo para titulares; presente para dependentes.
- Inclui beneficiários ativos e inativos (`usuario_ativo`, `dat_exclusao`).

## Consultas de referência

```sql
-- Beneficiários ativos por UF
SELECT uf, COUNT(*) AS qtd
FROM prata.envio_beneficiarios_iron
WHERE usuario_ativo = true
GROUP BY uf
ORDER BY qtd DESC;

-- Dependências de um titular
SELECT cod_cliente_titular, nom_pessoa, e_dependente
FROM prata.envio_beneficiarios_iron
WHERE cod_cliente_titular = '658631000';
```
