# prestador

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Cadastro mestre de prestadores (credenciados/descredenciados): dados de
identificação (CPF/CNPJ), vínculo, situação, endereço/geolocalização, classe,
CBO, contatos e informações GEAP/TopSaúde. Referência para joins por
`cod_prestador`/`geap_nrocontratado`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_prestador | string | Código do prestador |
| 2 | num_cpf | double | CPF (notação científica no source) |
| 3 | num_cnpj | string | CNPJ |
| 4 | nome_prestador | string | Nome do prestador |
| 5 | nome_razao_social | string | Razão social |
| 6 | codigonomeprestador | string | "código - nome" concatenado |
| 7 | cod_prestador_editado | string | Código editado |
| 8 | cod_prestador_ts | double | Código do prestador no TopSaúde |
| 9 | ind_tipo_pessoa | string | Tipo de pessoa (F/J) |
| 10 | pessoafisjur | string | Física/Jurídica |
| 11 | nro_ua | integer | Código da UA |
| 12 | ua | string | Sigla da UA |
| 13 | num_crm | string | Número do CRM |
| 14 | ind_situacao | string | Situação (E = excluído?) |
| 15 | ind_vinculacao | string | Vinculação (código) |
| 16 | nroprazopagamento | int | Prazo de pagamento |
| 17 | nome_vinculacao | string | Vinculação (Credenciado...) |
| 18 | ind_vinculacao_1 | string | Vinculação secundária (código) |
| 19 | nome_vinculacao_1 | string | Vinculação secundária |
| 20 | nome_resp_tecnico | string | Nome do responsável técnico |
| 21 | sgl_uf_conselho | string | UF do conselho |
| 22 | ind_tipo_ir | double | Tipo de IR |
| 23 | sigla_conselho | string | Sigla do conselho |
| 24 | dt_atualizacao | timestamp | Data da atualização |
| 25 | dt_inclusao | timestamp | Data de inclusão |
| 26 | cod_entidade_ts | double | Código da entidade no TopSaúde |
| 27 | cod_usuario_atu | string | Usuário da atualização |
| 28 | cod_segmentacao | double | Código de segmentação |
| 29 | cod_unidade_negocio | double | Código da unidade de negócio |
| 30 | ind_one_health | string | Flag: One Health |
| 31 | ind_consulta_previa_critica | string | Flag: consulta prévia crítica |
| 32 | cod_motivo_exclusao | string | Código do motivo de exclusão |
| 33 | permite_bloqueio_pagamento | string | Flag: permite bloqueio de pagamento |
| 34 | ind_pride_diamond | string | Flag: Pride Diamond |
| 35 | dt_contratualizacao | timestamp | Data de contratualização |
| 36 | dat_credenciamento | timestamp | Data de credenciamento |
| 37 | nom_guia_medico | string | Nome na guia médica |
| 38 | ind_permite_compra_mat | string | Flag: permite compra de material |
| 39 | ind_biometria_facial | string | Flag: biometria facial |
| 40 | ind_txt_observacao_autorizacao | string | Flag: texto de observação na autorização |
| 41 | ind_visualiza_msg_pf | string | Flag: visualiza mensagem PF |
| 42 | data_limite_acesso_portal | timestamp | Limite de acesso ao portal |
| 43 | geap_nrocontratado | integer | Código do contratado GEAP |
| 44 | geap_nmecontratado | string | Nome do contratado GEAP |
| 45 | geap_dt_inscricao | timestamp | Data de inscrição GEAP |
| 46 | geap_dt_cancelamento | timestamp | Data de cancelamento GEAP |
| 47 | geap_nmefantasia | string | Nome fantasia GEAP |
| 48 | geap_idmf | string | CNPJ/CPF GEAP |
| 49 | geap_contratadoid | integer | Id do contratado GEAP |
| 50 | bairro | string | Bairro |
| 51 | logradouro | string | Logradouro |
| 52 | endereco | string | Endereço |
| 53 | complemento | string | Complemento |
| 54 | cep | double | CEP |
| 55 | uf | string | UF |
| 56 | nmeestado | string | Nome do estado |
| 57 | cidade | string | Cidade |
| 58 | nrocidade | int | Código da cidade |
| 59 | nrolatitude | varchar | Latitude |
| 60 | nrolongitude | varchar | Longitude |
| 61 | nroclasse | int | Código da classe |
| 62 | desclasse | string | Classe (DENTISTA...) |
| 63 | nroclassesecundaria | int | Classe secundária (código) |
| 64 | nmeclassesecundaria | string | Classe secundária |
| 65 | cod_cbo | string | CBO (ex.: 2232-08) |
| 66 | dt_inscricao | timestamp | Data de inscrição |
| 67 | dt_cancelamento | timestamp | Data de cancelamento |
| 68 | qtd_prazo_entrega | double | Prazo de entrega |
| 69 | codinsconselho | string | Inscrição no conselho |
| 70 | email | string | E-mail |
| 71 | emailfat | string | E-mail de faturamento |
| 72 | nroddd | integer | DDD |
| 73 | nrotelefone | integer | Telefone |
| 74 | nrocelular | integer | Celular |
| 75 | nroinscricaoestadual | decimal(18,0) | Inscrição estadual |
| 76 | nmegrpeconomico | string | Grupo econômico |
| 77 | classificacao | string | Classificação (Outros...) |

## Amostra de dados (2 linhas)

| cod_prestador | nome_prestador | ua | ind_situacao | desclasse | cod_cbo | cidade |
|---|---|---|---|---|---|---|
| 16001060 | ADONIAS BATISTA SANTIAGO | PI | E | DENTISTA | 2232-08 | TERESINA |
| 19006934 | VALTON LEO ERCOLANI RUTZIG | RS | E | DENTISTA | 2232-08 | SANTA MARIA |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado); tipos estimados.
- `num_cpf`/`cep` vêm em notação científica (double) — converter com
  `CAST(... AS BIGINT)` ou `FORMAT` ao usar.
- `ind_situacao = 'E'` na amostra — validar dicionário de situações
  (E = Excluído? Ativo?).
- `geap_*` campos alinham com o cadastro de contratados GEAP
  (`nrocontratado` de `guia`/`faturamento_consolidado`).
- Registros antigos (1988) permanecem — filtrar por `ind_situacao`/datas.

## Consultas de referência

```sql
-- Prestadores ativos por classe e UF
SELECT ua, desclasse, COUNT(*) AS qtd
FROM prata.prestador
WHERE ind_situacao = 'A'
GROUP BY ua, desclasse
ORDER BY qtd DESC;

-- Busca de prestador por nome
SELECT cod_prestador, nome_prestador, desclasse, cidade, uf
FROM prata.prestador
WHERE LOWER(nome_prestador) LIKE '%oftalmo%'
LIMIT 20;
```
