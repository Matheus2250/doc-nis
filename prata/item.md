# item

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Itens de guias (nível de procedimento por folha/etapa): procedimentos com
quantidades e valores (informado/calculado/glosa), motivos de glosa (automática
e manual), dados de prestador, beneficiário e autorização. Tabela de despesa
detalhada por item — complementa `guia` (nível guia) e `despesa_item`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | num_ord_etapa | int | Ordem da etapa |
| 2 | etapa | string | Etapa (ex.: GUIA_QUITADA) |
| 3 | situacao_etapa | string | Situação da etapa (Guia Quitada...) |
| 4 | nro_remessa_prestador | varchar | Remessa do prestador |
| 5 | nrogsp | double | Número da GSP |
| 6 | situacao_guia | string | Situação da guia (Direx - QUITACAO...) |
| 7 | nrofolha | int | Número da folha |
| 8 | cod_procedimento | varchar | Código do procedimento |
| 9 | cod_item_interno | double | Código interno do item |
| 10 | nom_procedimento | string | Nome do procedimento |
| 11 | num_seq_guia | double | Sequencial na guia |
| 12 | cod_prestador | varchar | Código do prestador |
| 13 | nome_prestador | string | Nome do prestador |
| 14 | ufprestador | string | UF do prestador |
| 15 | ua | string | Sigla da UA |
| 16 | nrocidadeprestador | int | Código da cidade do prestador |
| 17 | cidadeprestador | string | Cidade do prestador |
| 18 | idmf | string | CNPJ/CPF do prestador |
| 19 | nmefantasia | string | Nome fantasia do prestador |
| 20 | desclasse | string | Classe do prestador |
| 21 | mes_ano_referencia | timestamp | Mês/ano de referência |
| 22 | cod_cid | string | CID |
| 23 | data_alteracao | timestamp | Data de alteração |
| 24 | cod_cbo | string | CBO |
| 25 | ind_uso | string | Indicador de uso (A/R) |
| 26 | ind_emergencia | string | Flag: emergência |
| 27 | usuario_liberacao | string | Usuário da liberação |
| 28 | num_guia | varchar | Número da guia |
| 29 | autorizacao | string | Número da autorização |
| 30 | ind_liberacao | string | Flag: liberação |
| 31 | idcliente | string | "nroinscricao-seqcliente" |
| 32 | num_associado | string | Número da carteira |
| 33 | nome_cidadebeneficiario | string | Cidade do beneficiário |
| 34 | sgl_uf_beneficiario | string | UF do beneficiário |
| 35 | nrocidadebeneficiario | varchar | Código da cidade do beneficiário |
| 36 | vlrinformado | decimal(19,4) | Valor informado |
| 37 | vlrcalculado | decimal(19,4) | Valor calculado |
| 38 | vlrglosa | decimal(20,4) | Valor da glosa |
| 39 | cod_motivo_glosa | double | Código do motivo de glosa |
| 40 | desc_motivo_glosa | string | Motivo da glosa |
| 41 | cod_motivo_glosa_man | double | Código do motivo de glosa manual |
| 42 | desc_motivo_glosa_man | string | Motivo da glosa manual |
| 43 | qtd_itens_aprovados | decimal | Itens aprovados |
| 44 | qtd_itens_glosados | decimal | Itens glosados |
| 45 | qtd_itens_lidos | decimal | Itens lidos |
| 46 | qtd_confirmado | decimal | Itens confirmados |
| 47 | vlrtotal_glosa_man | decimal | Total de glosa manual |
| 48 | ind_funcao | string | Código da função |
| 49 | nome_funcao | string | Nome da função |
| 50 | data_inclusao | timestamp | Data de inclusão |
| 51 | data_realizacao | timestamp | Data de realização |
| 52 | data_glosa_man | timestamp | Data da glosa manual |
| 53 | data_solicitacao_rev | timestamp | Data da solicitação de revisão |
| 54 | cod_tipo_tabela | int | Tipo de tabela (19 = TUSS Materiais...) |
| 55 | cod_despesa | int | Código da despesa |
| 56 | nome_despesa | string | Nome da despesa (Materiais...) |
| 57 | cod_grupo_estatistico | varchar | Grupo estatístico |
| 58 | cod_especialidade | varchar | Especialidade |
| 59 | cod_proc_principal_pacote | varchar | Procedimento principal do pacote |
| 60 | cod_ts_contrato | varchar | Código do contrato no TopSaúde |
| 61 | cod_usuario_glosa | varchar | Usuário da glosa |
| 62 | nome_profissional | string | Nome do profissional |
| 63 | qtd_glosa_man_calc | decimal | Qtd glosa manual calculada |
| 64 | qtd_realizada | decimal | Quantidade realizada |
| 65 | qtd_rede_utilizacao | decimal | Quantidade da rede de utilização |
| 66 | qtd_aprovada_ant | decimal | Quantidade aprovada anterior |
| 67 | qtd_glosa | decimal | Quantidade glosada |
| 68 | qtd_glosa_man | decimal | Quantidade glosada manual |
| 69 | val_calculado | decimal | Valor calculado |
| 70 | val_aprovado | decimal | Valor aprovado |
| 71 | val_informado | decimal | Valor informado |
| 72 | val_glosa_man_calc | decimal | Valor glosa manual calculada |
| 73 | val_lib_pgto | decimal | Valor liberado p/ pagamento |
| 74 | val_informado_revisao | decimal | Valor informado na revisão |
| 75 | val_aprovado_dif | decimal | Valor aprovado diferido |
| 76 | val_unitario | decimal | Valor unitário |
| 77 | val_glosa | decimal | Valor da glosa |
| 78 | tipo_item | string | Tipo do item (Procedimento, Outras Despesas...) |
| 79 | unidade_medida | string | Unidade de medida |
| 80 | usuario_inclusao | string | Usuário da inclusão |
| 81 | usuario_alteracao | string | Usuário da alteração |
| 82 | data_atualizacao | timestamp | Data de atualização |

## Amostra de dados (2 linhas)

| etapa | nom_procedimento | vlrcalculado | vlrglosa | tipo_item | num_associado |
|---|---|---|---|---|---|
| GUIA_QUITADA | LENTE INTRA OCULAR ACRIL.HIDROFO.DOBR.ESFERICA MOD.SENSAR(+6,00 A +30,00) | 500.0000 | 0.0000 | Outras Despesas | 203007255170085 |
| GUIA_QUITADA | ATENDIMENTO FISIOTERAPÊUTICO AMBULATORIAL AO PACIENTE COM DISFUNÇÃO DECORRENTE DE ALTERAÇÕES DO SISTEMA MÚSCULO-ESQUELÉTICO | 65.0000 | 0.0000 | Procedimento | 2701003045170330 |

## Observações

- Um item por linha; vários itens por guia (join com `guia` por
  nrogsp/num_guia/nrofolha).
- `nrogsp` é double — arredondar/cast para bigint em joins.
- `vlrglosa` vs `val_glosa`/`val_glosa_man_calc`: campos duplicados com
  semânticas de cálculo diferentes — validar qual usar.
- `tipo_item` distingue Procedimento vs Outras Despesas (materiais etc.).

## Consultas de referência

```sql
-- Despesa por tipo de item
SELECT tipo_item, COUNT(*) AS itens, SUM(vlrcalculado) AS total
FROM prata.item
WHERE etapa = 'GUIA_QUITADA'
GROUP BY tipo_item
ORDER BY total DESC;

-- Glosa manual por usuário
SELECT cod_usuario_glosa, COUNT(*) AS qtd, SUM(vlrtotal_glosa_man) AS total
FROM prata.item
WHERE vlrtotal_glosa_man > 0
GROUP BY cod_usuario_glosa
ORDER BY total DESC;
```
