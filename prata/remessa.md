# remessa

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Remessas de faturamento de prestadores por etapa (TISS): criação, situação,
devolução, fechamento técnico e valores (informado/glosa/aprovado) com
quantidade de guias e contas. Base para acompanhar o fluxo de faturamento do
prestador até o pagamento.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | nro_remessa_prestador | varchar | Número da remessa do prestador |
| 2 | num_ord_etapa | int | Ordem da etapa |
| 3 | etapa | string | Etapa (ex.: GEAPINTEGRACAO) |
| 4 | ind_etapa_atual | string | Flag: etapa atual (S/N) |
| 5 | dt_criacao_remessa | timestamp | Data de criação da remessa |
| 6 | cod_prestador | varchar | Código do prestador |
| 7 | nome_prestador | string | Nome do prestador |
| 8 | mes_ano_referencia | timestamp | Mês/ano de referência |
| 9 | cod_prestador_interno | double | Código interno do prestador |
| 10 | ind_uso_remessa | string | Uso (Ajuste, Apresentação, Recurso...) |
| 11 | data_solicitacao_rev | timestamp | Data de solicitação de revisão |
| 12 | ind_situacao | varchar | Código da situação |
| 13 | nome_situacao | string | Situação (Enviada pgto - ok, Enviada pgto - glosa...) |
| 14 | descricao_situacao | string | Descrição da situação (Aguardando Liberação...) |
| 15 | obs_devolucao | string | Observação de devolução |
| 16 | usuario_liberacao | string | Usuário da liberação |
| 17 | cod_versao_tiss | string | Versão do TISS (ex.: 4.01.00) |
| 18 | desc_motivo_devolucao | string | Motivo de devolução |
| 19 | dt_fechamento_tecnico | timestamp | Fechamento técnico |
| 20 | dt_registro_devolucao | timestamp | Registro da devolução |
| 21 | dta_devolucao_remessa | timestamp | Data de devolução da remessa |
| 22 | vlrinformado | decimal(19,4) | Valor informado |
| 23 | vlrglosa | decimal(20,4) | Valor da glosa |
| 24 | vlraprovado | decimal(19,4) | Valor aprovado |
| 25 | qtd_guias | double | Quantidade de guias |
| 26 | qtd_contas | double | Quantidade de contas |

## Amostra de dados (2 linhas)

| nro_remessa_prestador | nome_prestador | ind_uso_remessa | nome_situacao | vlrinformado | vlrglosa | vlraprovado | qtd_guias |
|---|---|---|---|---|---|---|---|
| 128715076 | HOSPITAL MEMORIAL ARTHUR RAMOS S/A | Ajuste | Enviada pgto - glosa | 16546.9400 | 10979.2800 | 5567.6600 | 14.0 |
| 135867269 | HOSPITAL SANTA JULIA LTDA | Ajuste | Enviada pgto - ok | 3953.4000 | 0.0000 | 3953.4000 | 12.0 |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Uma remessa pode ter várias etapas; `ind_etapa_atual = 'S'` marca a atual.
- Glosa da remessa = `vlrinformado − vlraprovado`.

## Consultas de referência

```sql
-- Remessas por situação e mês
SELECT date_format(mes_ano_referencia, '%Y-%m') AS mes, nome_situacao, COUNT(*) AS qtd
FROM prata.remessa
WHERE ind_etapa_atual = 'S'
GROUP BY 1, 2
ORDER BY 1, qtd DESC;

-- Glosa total por prestador
SELECT cod_prestador, nome_prestador, SUM(vlrglosa) AS total_glosa
FROM prata.remessa
WHERE ind_etapa_atual = 'S'
GROUP BY cod_prestador, nome_prestador
ORDER BY total_glosa DESC
LIMIT 20;
```
