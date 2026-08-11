# v1_geap_base_beneficiario

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Base de beneficiários GEAP (versão 1): cadastro com nome, mãe, nascimento,
sexo, estado civil, endereço, telefone, carteira, plano, empresa/participante,
vínculo e município IBGE. Inclui hash criptografado do nome
(`nom_cliente_cripto`) para uso sem expor dados pessoais.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_cliente | varchar | Código do cliente |
| 2 | nom_pessoa | string | Nome da pessoa |
| 3 | tipo_pessoa | string | Tipo (ex.: "1 - Titular") |
| 4 | nom_mae | string | Nome da mãe |
| 5 | dat_nascimento | varchar | Data de nascimento |
| 6 | ind_sexo | string | Sexo (M/F) |
| 7 | txt_email | string | E-mail |
| 8 | estado_civil | string | Estado civil |
| 9 | nom_cidade | string | Cidade |
| 10 | sgl_estado | string | UF |
| 11 | dat_inclusao | varchar | Data de inclusão |
| 12 | dat_exclusao | varchar | Data de exclusão |
| 13 | cod_empresa | int | Código da empresa |
| 14 | cod_participante | int | Código do participante |
| 15 | num_documento | decimal(11,0) | CPF |
| 16 | nom_bairro | string | Bairro |
| 17 | num_carteira | decimal(16,0) | Número da carteira |
| 18 | ddd_telefone | integer | DDD |
| 19 | num_telefone | integer | Telefone |
| 20 | idcliente | string | Id do cliente (nroinscricao + seq) |
| 21 | nroinscricao | integer | Inscrição do beneficiário |
| 22 | seqcliente | int | Sequencial do cliente |
| 23 | cod_plano | int | Código do plano |
| 24 | nom_cliente_cripto | string | Hash MD5 do nome (dados pseudonimizados) |
| 25 | logradouro | string | Logradouro |
| 26 | complemento | string | Complemento |
| 27 | bairro | string | Bairro |
| 28 | nrocep | string | CEP |
| 29 | nmecidade | string | Cidade |
| 30 | uf | string | UF |
| 31 | nomevinculo | string | Vínculo (TITULAR...) |
| 32 | numero_cidade_ibge | integer | Código IBGE do município |

## Amostra de dados (2 linhas)

| nroinscricao | nom_pessoa | tipo_pessoa | cod_plano | num_carteira | uf | numero_cidade_ibge |
|---|---|---|---|---|---|---|
| 616822 | MARIA DO SOCORRO CARDOSO BEZERRA | 1 - Titular | 51 | 5101006168220050 | PB | 2507507 |
| 1298039 | JOSE REINALDO NASCIMENTO DA SILVA | 1 - Titular | 133 | 3301012980390000 | RR | 1400100 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado); tipos estimados.
- `nroinscricao` é string aqui (sem zeros à esquerda no idcliente? validar).
- `nom_cliente_cripto` permite análises sem expor o nome — usar com cautela.
- Tabela grande (~145 MB scan) — filtrar por UF/cod_plano/dat_inclusao.
- Semelhante a `beneficiario`/`envio_beneficiarios_iron`, porém com município IBGE
  e hash do nome.

## Consultas de referência

```sql
-- Beneficiários por UF e plano
SELECT uf, cod_plano, COUNT(*) AS qtd
FROM prata.v1_geap_base_beneficiario
WHERE dat_exclusao IS NULL
GROUP BY uf, cod_plano
ORDER BY qtd DESC;
```
