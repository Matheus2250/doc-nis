# cep_logradouro

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela de referência de logradouros por CEP, baseada nos dados DNE (Diretório
Nacional de Endereços) dos Correios: logradouros, bairros (início/fim do trecho),
localidade, UF, complementos, unidades operacionais e caixas postais. Usada para
enriquecer endereços e validar CEP/logradouro.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | tpo_registro | string | Tipo de registro (coluna 1, não retornada pelo DESCRIBE; ex.: 'D') |
| 2 | chave_logradouro_dne | bigint | Chave do logradouro no DNE |
| 3 | cep_logradouro | bigint | CEP do logradouro (sem máscara) |
| 4 | sigla_uf | string | Sigla da UF |
| 5 | chave_loc_dne_ts | bigint | Chave da localidade (DNE/TopSaúde) |
| 6 | chave_loc_dne_origem | bigint | Chave da localidade de origem |
| 7 | nome_ofi_logradouro | string | Nome oficial do logradouro |
| 8 | dt_atu | string | Data de atualização (formato DD/MM/AAAA) |
| 9 | nome_ofi_localidade | string | Nome da localidade (município) |
| 10 | chave_bai_ini_dne | bigint | Chave do bairro inicial do trecho |
| 11 | nome_bai_ini | string | Nome do bairro inicial |
| 12 | chave_bai_fim_dne | bigint | Chave do bairro final do trecho |
| 13 | nome_bai_fim | string | Nome do bairro final |
| 14 | tipo_ofi_logradouro | string | Tipo oficial (Rua, Avenida...) |
| 15 | preposicao | string | Preposição do nome (das, do, de...) |
| 16 | tit_pat_ofi_logradouro | string | Título/patronímico do logradouro |
| 17 | abrev_log_rec_ect | string | Logradouro abreviado (padrão ECT) |
| 18 | info_adicional | string | Informação adicional (ex.: lote/condomínio) |
| 19 | ind_exis_gu_log | string | Indicador de existência de Grande Usuário ('S'/'N') |
| 20 | ind_tipo_logradouro | string | Indicador do tipo de logradouro |
| 21 | num_ini_trecho | string | Número inicial do trecho |
| 22 | num_fim_trecho | string | Número final do trecho |
| 23 | ident_paridade | string | Identificação de paridade do trecho |
| 24 | chave_sec_dne | bigint | Chave do setor DNE |
| 25 | num_lot_dne | string | Número do lote |
| 26 | chave_lot_dne | string | Chave do lote |
| 27 | nome_compl_1 | string | Nome do complemento 1 |
| 28 | num_letra_compl_1 | string | Número/letra do complemento 1 |
| 29 | chave_compl_1_dne | string | Chave do complemento 1 |
| 30 | nome_compl_2 | string | Nome do complemento 2 |
| 31 | num_letra_compl_2 | string | Número/letra do complemento 2 |
| 32 | chave_compl_2_dne | string | Chave do complemento 2 |
| 33 | chave_gu_dne | bigint | Chave do Grande Usuário |
| 34 | nome_ofi_gu | string | Nome oficial do Grande Usuário |
| 35 | nome_abr_gu | string | Nome abreviado do Grande Usuário |
| 36 | tpo_ofi_unid_ocupacao | string | Tipo oficial da unidade de ocupação |
| 37 | num_letra_unid_ocupacao | string | Número/letra da unidade de ocupação |
| 38 | chave_und_dne | bigint | Chave da unidade DNE |
| 39 | nome_ofi_unidade_oper | string | Nome da unidade operacional |
| 40 | abrev_unidade_oper | string | Abreviação da unidade operacional |
| 41 | tpo_num_cxpostal_01 | string | Tipo da caixa postal 01 |
| 42 | num_ini_cxpostal_01 | bigint | Início da caixa postal 01 |
| 43 | num_fim_cxpostal_01 | bigint | Fim da caixa postal 01 |
| 44 | tpo_num_cxpostal_02 | string | Tipo da caixa postal 02 |
| 45 | num_ini_cxpostal_02 | bigint | Início da caixa postal 02 |
| 46 | num_fim_cxpostal_02 | bigint | Fim da caixa postal 02 |
| 47 | tpo_num_cxpostal_03 | string | Tipo da caixa postal 03 |
| 48 | num_ini_cxpostal_03 | bigint | Início da caixa postal 03 |
| 49 | num_fim_cxpostal_03 | bigint | Fim da caixa postal 03 |
| 50 | cod_usuario_atu | string | Usuário responsável pela atualização |
| 51 | chave_tpo_log_dne | bigint | Chave do tipo de logradouro DNE |
| 52 | abrev_tpo_log_ect | string | Abreviação do tipo de logradouro (ECT) |
| 53 | complemento_tipo | string | Tipo do complemento |
| 54 | complemento | string | Complemento |
| 55 | chave_tit_pat_log_dne | bigint | Chave do título/patronímico DNE |
| 56 | nome_logradouro_completo | string | Nome completo do logradouro |
| 57 | chave_gu_origem | bigint | Chave do Grande Usuário de origem |
| 58 | nome_logradouro_psq | string | Nome do logradouro para pesquisa (caixa alta) |

## Amostra de dados (2 linhas)

| tpo_registro | cep_logradouro | sigla_uf | nome_ofi_logradouro | nome_ofi_localidade | nome_bai_ini | tipo_ofi_logradouro | nome_logradouro_psq |
|---|---|---|---|---|---|---|---|
| D | 78121172 | MT | Margaridas | Várzea Grande | Parque do Lago | Rua | DAS MARGARIDAS |
| D | 78118353 | MT | Costa Rica | Várzea Grande | Cristo Rei | Rua | COSTA RICA |

## Observações

- Colunas sem comentários no metadata (tabela de referência dos Correios/DNE).
- `nome_logradouro_psq` é o campo ideal para buscas case-insensitive (já em caixa alta).
- `dt_atu` é string no formato DD/MM/AAAA — converter para comparações de data.
- `tpo_registro` não é retornado pelo DESCRIBE, mas existe nos dados.

## Consultas de referência

```sql
-- Logradouro por CEP
SELECT nome_logradouro_completo, nome_bai_ini, nome_ofi_localidade, sigla_uf
FROM prata.cep_logradouro
WHERE cep_logradouro = 78121172;

-- Busca por nome do logradouro
SELECT cep_logradouro, nome_logradouro_completo, nome_bai_ini, nome_ofi_localidade, sigla_uf
FROM prata.cep_logradouro
WHERE nome_logradouro_psq LIKE '%MARGARIDAS%'
LIMIT 20;
```
