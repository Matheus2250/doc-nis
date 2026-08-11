# ts_situacao_remessa

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | TopSaúde (TMS) |

## Descrição

Dicionário de situações de remessa do TopSaúde: traduz `ind_situacao` (código)
em `nome_situacao` (ex.: Protocolada, Processada OK, Em malha, Remessa
devolvida, Enviada pgto - ok). `ind_uso` indica se a situação é de registro
ativo ('A') ou de revisão ('R'); `ind_glosa` sinaliza se a situação envolve
glosa; `tipo_situacao` é a sigla do fluxo (PT=protocolada, DI=digitação,
AN=análise, PC=processamento, DE=devolução, AL=alçada, ...).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | ind_situacao | double | Código da situação (chave do dicionário) |
| 2 | ind_situacao_final | double | Situação de destino (transição) |
| 3 | ind_uso | varchar | Uso (A ativo / R revisão) |
| 4 | ind_glosa | varchar | Envolve glosa (S/N) |
| 5 | nome_situacao | varchar | Nome da situação (ex.: Protocolada, Em malha) |
| 6 | tipo_situacao | varchar | Sigla do fluxo (PT, DI, AN, PC, DE, AL...) |
| 7 | ind_ativa_agr_aviso_rede | varchar | Flag aviso em rede |
| 8 | ind_situacao_portal | double | Situação exibida no portal |
| 9 | database_pred | varchar | Origem no banco legado (database_pred) |

## Amostra de dados

| ind_situacao | ind_situacao_final | ind_uso | ind_glosa | nome_situacao | tipo_situacao |
|---|---|---|---|---|---|
| 1.0 | | A | N | Protocolada | PT |
| 2.0 | | A | N | Carregada e não criticada | DI |
| 3.0 | 58.0 | A | N | Processada OK | AN |
| 4.0 | | A | S | Processada c/ glosa | PC |
| 5.0 | | A | S | Processada - Erro Prestador | PC |
| 6.0 | | A | N | Processada Ok - Dif NR | PC |
| 7.0 | | A | S | Processada c/ glosa - Dif NR | PC |
| 8.0 | | A | S | Em malha | PC |
| 9.0 | | R | N | Em revisão | PC |
| 10.0 | | A | N | Em Digitação | DI |
| 11.0 | | A | N | Remessa devolvida | DE |
| 17.0 | 59.0 | A | S | Análise  alçada | AL |

## Observações

- Junção: `ts_ctm_nr.ind_situacao` = `ts_situacao_remessa.ind_situacao` (double).
- `ind_situacao_final` aponta a situação de destino quando há transição (ex.: 3 → 58).
- Volume: 52 linhas (dicionário estático).

## Consultas de referência

```sql
SELECT ind_situacao, nome_situacao, tipo_situacao, ind_uso, ind_glosa
FROM bronze.ts_situacao_remessa
ORDER BY ind_situacao;```
