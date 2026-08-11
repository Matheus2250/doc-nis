# Relatório de Validação da Documentação

Validação da documentação (prata, bronze/inpart e relações) contra o Athena real
(workgroup `prd.predicta`, `sa-east-1`) — executada em 2026-08.

## Objetivo

Confirmar que os arquivos `.md` refletem a realidade do schema, contagens e
junções; aplicar as correções encontradas nos arquivos devidos e descartar os
artefatos temporários de validação (pasta `validacao\` removida após as
correções).

## Escopo

- `prata\`: 62 tabelas (60 documentadas + `arrecadacao_conta_corrente_participacao`,
  criada nesta validação).
- `bronze\inpart\`: 19 views.
- `relações\`: `inpart.md`, `autorizacao_opme.md`, `despesa.md` e READMEs.

## Estrutura (docs × information_schema)

- 2.242 colunas de 62 tabelas prata e 280 colunas de 19 views inpart comparadas.
- **55 arquivos** tiveram tipos corrigidos em massa (docs marcavam `string`/
  `double` por inferência de `SELECT *`, mas o schema real é `integer`/
  `bigint`/`decimal`/`varchar`/`timestamp`, etc.). Ex.: `nroinscricao`,
  `numero_autorizacao` decimal(11,0), `nrogsp` decimal(12,0), `anomescarga`,
  `cod_municipio`.
- `faturamento_opme_ppe.md`: o doc afirmava que as colunas 6-13
  (nrolotecontratado, nroprotocolo, nrolote, nrogspcontratado, nrogspvinculada,
  codviaacesso, codusox, nroguiafinalizada) **não existiam** — elas existem;
  adicionadas e renumeradas (84 colunas).
- `tmp_excel_gsp_nov24.md` / `tmp_excel_nov24_cmp.md`: estrutura real obtida via
  `information_schema` (SELECT continua bloqueado no S3 — condiz com os docs).
- Snapshots (`beneficiario_snapshot`, `carteira_beneficiario_snapshot`,
  `*_bkp_202607`, `desempenho_carteira_snapshot`, `faixa_etaria_snapshot`):
  colunas extras confirmadas e tipos corrigidos (`data_snapshot` é `varchar`,
  não `date`; `cod_motivo_exclusao` é `double`).
- `beneficiario.md`: linha única com 5 colunas de conveniada desmembrada;
  `cod_bairro_titular` adicionado.
- Resultado final: **61/61 tabelas com estrutura/ordem/tipos coerentes**;
  única divergência aceita: `beneficiario` documenta colunas agrupadas por
  tema (estilo documental) — ordem diferente da ordinal do schema.

## Contagens

- `03_contagens_prata.csv`: 60 tabelas (sem `tmp_excel_*`, bloqueadas no S3).
- `04_contagens_bronze_inpart.csv`: 19/19.
- Nova tabela `arrecadacao_conta_corrente_participacao`: ~244M linhas.

## Junções validadas (26 consultas, `06_juncoes_resultados.csv`)

Principais achados aplicados aos docs de relações:

1. **`pedido` não tem `iddistribuidor`** — distribuidor liga via
   `pedido_item.iddistribuidor` (100%: 99.715/99.715).
2. **`integracao_exportacao` não tem `chavepedido`** — liga a `pedido` pela
   chave composta `idcotacao` + `idcliente` + `idseguradora`
   (42.286 pedidos ↔ 39.644 exportações).
3. **`cotacao_item.cdprodutoinpart` é vazio em 99,96%** (140/352.090) — o join
   com `item` documentado casa só ~160 linhas; a chave real é
   `idfabricante` + `cdprodutofabricante` (2.605.937 pares). Em `pedido_item` o
   `cdprodutoinpart` está 100% preenchido.
4. **Cadeia OPME/leilão corrigida** em `autorizacao_opme.md`:
   `sisgeap.nrosenhaautorizacao` ↔ `autorizacao.numero_autorizacao` (53%) ↔
   `remessa_inpart.num_autorizacao` ↔ `opme.senhaconvenio`. A ponte antiga
   (`sisgeap.nrosenhaautorizacao` ↔ `opme.senhaconvenio`) é **inválida**
   (0 casamentos; formatos distintos: 11 dígitos vs `NNN-N`).
5. **`opme.senhaconvenio` ↔ `autorizacao.senha_sequencia`**: inválido
   (2 casamentos) — linha removida.
6. **`autorizacao` ↔ `ts_v1_autorizacao`** via `numero_autorizacao` ↔
   `num_pedido`: **válida** (74%: 118,5M/159,5M).
7. **`sisgeap` ↔ `guia`**: válida via `guia.autorizacao` (144.329 pares);
   `nrosenhaautorizacaomae` não casa (0).
8. **`guia_prestador.remessarecsigeap` ↔ `remessa.nro_remessa_prestador`**:
   só ~7% (4,5M/61,6M) — preferir joins por `nrogsp` (nota adicionada).
9. 100%: cotação↔pedido (30.950/30.950), carteira↔dim_plano, cotação↔convenio/
   medico/hospital (após deduplicar), `pedido_item`↔`distribuidor`.
10. `opme.chavecotacao` → cotação: 14% das chaves; `opme_pedido.chavepedido` →
    pedido: 9,8% (baixa cobertura — anotado).

## Domínios de valores (status, "S"/"E", numéricos com letras)

Etapa **pulada** por decisão do usuário. Apenas um teste de referência foi
executado: `autorizacao.situacao_sequencia` = Autorizado 55,5M / Cancelado
3,6M / Negado 3,0M / Em análise 134k / NULL 125M.

## Correções aplicadas

- `prata\`: 55 arquivos (tipos), `faturamento_opme_ppe.md`, `tmp_excel_*.md`,
  `beneficiario.md`, snapshots, `arrecadacao_conta_corrente_participacao.md`
  (novo), `README.md` (62/62 + índice).
- `bronze\inpart\`: 19 arquivos (tipos).
- `relações\`: `autorizacao_opme.md`, `despesa.md`, `inpart.md`
  (junções corrigidas conforme acima).

## Pendências

- Domínios de valores não validados (decisão do usuário).
- `cotacao.codigoassociado` ↔ carteira e `pedido.numeroguia` ↔ `guia`: formatos
  ainda a confirmar (marcados "validar" nos docs).

---

# Validação das Queries (`queries\sql\`) — 2026-08

Método: `EXPLAIN` no Athena (workgroup `prd.predicta`), database `bronze` — valida
sintaxe + resolução de tabelas/colunas **sem escanear dados** (0 bytes; uma execução
real acidental de `aws_internacoes_acima_de_15_dias_2026` retornou dados e confirmou
o resultado).

- **84 arquivos**: 78 validados (EXPLAIN conclusivo; 2ª rodada em 2026-08-08),
  6 T-SQL (scripts legados SQL Server do GEPROM — não executáveis no Athena).
- Resultado final: **25 rodam sem alteração** · **7 rodam, mas exigem listas de
  códigos** · **46 validados após correções aplicadas no próprio arquivo**.

## ✅ Rodam sem alteração (25)

`aws_viw_beneficiario`, `aws_vinculacao_nip`, `aws_total_beneficiarios_aps`,
`aws_pgc_id`, `aws_dimensao_localizacao`, `aws_dimensao_contratado`,
`aws_condicoes_de_saude`, `aws_carteira_aps_iron`, `analise_remessas_final_sigeapxtms`,
`beneficiarios_ativos_prata`, `carteira_sirio`, `idosos_cids_demencia`,
`indicadores_rastreio_oncologia_aws`, `nutricao_por_estado`,
`pedidos_por_tipo_de_tratamento`, `regulacao_sigeap`, `remessas_devolvidas`,
`remessa_reconciliacao_tms_sisgeap`, `tea_estado_x_cidade`,
`painel_atencao_a_saude_dimensao_servicos_programas_assistenciais`,
`painel_atencao_a_saude_guias_auxilio_financeiro`, `painel_atencao_a_saude_guias_hiperdia`,
`painel_atencao_a_saude_guias_id`, `painel_atencao_a_saude_guias_pgc`,
`painel_atencao_a_saude_guias_tratamento_seriado`

## 🟡 Rodam, mas exigem preencher listas de códigos (7)

`aws_faturamento`, `aws_descredenciamento_hospitalar`, `aws_conflito_aps`,
`aws_classificacoes`, `tipo_evento`, `programas_assistenciais_nutricao`,
`motivo_de_glosa` (IN de `num_grd` precisa de aspas — coluna é `varchar`)

## 🔧 Validados após correções aplicadas no arquivo (46)

Todas as correções abaixo **já estão aplicadas** nos `.sql` e confirmadas por EXPLAIN
(cabeçalho "Validado via EXPLAIN" datado de 2026-08-08 nos arquivos).

| Arquivo | Correções aplicadas |
|---|---|
| `aws_tipos_de_evento_sirio` / `aws_tipos_de_evento_iron` | `F.autorizacao` (não NroAutorizacao); CAST nos `IN` (nroservico int); join APS via `nrocpfcliente` |
| `aws_tipo_exames` | FROM presumido confirmado |
| `aws_sla_os` | `StaFechado`→ca93; `NroTpoPrazo`/`StaPrazoEmHoras`→ca97 (colunas não existem); feriados via subqueries (lambda com subquery é proibido) |
| `aws_sla_nip` | CTE `dias_uteis` (sintaxe SQL Server) removida; colunas reais (`dtaatualizacaoresposta`, `nrouanip`, `dtaprazoresposta`); NIP031/rejeição removidos |
| `aws_perfil_aps_digital` | 17 flags com nomes reais de `iron_resumo_saude` (`resumosaude_*`) |
| `aws_pedidos_ultimos_90_dias` | `item_medico` varchar; `nome_item` (NMETRATAMENTO não existe); `carater_atendimento`/`anexo_quimio` fora de `ts_autorizacao`; join `ts_grupo_estatistico` removido |
| `aws_nip` | `CONCAT` com CAST; join NIP025 mantém typo `NroSitucaoGeap` |
| `aws_mailing_indicadores_onco` | CASTs (`anomes_carteira_ini`); perfil via ft001 (`nrosexo`, `nroidade`, `nromunicipio`, `nroinscricao`) |
| `aws_faturamento_nis_basica` | `nmecliente` não existe em `faturamento_consolidado` |
| `aws_internados_hoje` | join morto `ts_autorizacao_situacao` por `num_pedido` removido (inválido) |
| `aws_enquadramento_aps_iron` | `vw.situacao` (não `situacaogeap`); CAST no COALESCE timestamp×varchar |
| `aws_inscricao_aps_mailing` | CAST no CONCAT; alias `I.DtaInscricaoIron` |
| `aws_laboratorios` | `NmeUa` não existe em `geap_d024_contratado` (vem de `dim_geografica`) |
| `aws_internacoes_acima_de_15_dias_2026` | Colunas reais de `prata.beneficiario`: `nmecliente`, `tipobeneficiario` (sem `_`), `logradourotitular`, etc.; `UA` sem fonte em ts_autorizacao |
| `aws_estudo_iron_12m` | `SUM(Completed)`→`COUNT(*)`; `usuario_dt_captacao_aps`→`DtaCaptacao`; `UFResidencia`→`ufbeneficiario` |
| `saude_mental` | `IN` de `nmesubgrpsip` deve usar strings |
| `painel_atencao_a_saude_dimensao_beneficiarios_programas` | CAST no CONCAT (SK_BENEFICIARIO); `cpf`→`nrocpfcliente` |
| `painel_atencao_a_saude_dimensao_calendario_programas` | CAST no `mes_ano` (YEAR é bigint) |
| `aws_autorizacao` | `ps01.item_medico` não existe (join morto removido) |
| `aws_trilha_oncologica` | `v1.nom_situacao` não existe em `ts_v1_autorizacao` |
| `aws_total_beneficiario_por_cidade` / `aws_total_beneficiario_corporativo_aberto` | `viw001.idcliente` não existe |
| `aws_tipos_de_eventos_aps_geral` | Placeholders `...`/`<faixas>` do CASE preenchidos |
| `aws_consultas_iron` / `analise_iron_por_competencia` / `faturamento_com_aps` / `faturamento_opme` | `CONCAT(int,'-',int)` sem CAST |
| `aps_risco` | `idcliente` ambíguo no CTE AGG |
| `autorizacao_por_cbo_solicitante` | `nome_tratamento`/`carater_atendimento`/`anexo_quimio` só existem em `ts_v1_autorizacao`; CASE do CBO com strings (`cod_cbo_solicitante` é varchar) |
| `base_integracao_iron` | `data_inclusao`→`dat_inclusao` / `data_exclusao`→`dat_exclusao` em `envio_beneficiarios_iron` |
| `calabreso` | `nrolotecontratado`/`nrogspcontratado` fora do CTE `SISGEAP` |
| `cids_oncologia` | UNION com tipo incompatível (decimal×varchar) na coluna 1 |
| `faturamento_consolidado_base` | `nroseqcliente` não existe + CTE `CTE` referenciada antes de definida + `CaraterAtendimento_Fat` etc. fora do escopo |
| `inpart` | Tabelas `inpart_cotacao` etc. não existem — usar `inpart_vw_geap_*` |
| `oncologia` | `f.codcgccpf` não existe em `faturamento_consolidado` |
| `partos` | `ps47.nrogruposervico` não existe |
| `pedidos_por_criticas_dia` | `d024.cod_prestador` não existe em `geap_d024_contratado` |
| `pedidos_regulados_por_usuario` | `qtd_liberada` não existe em `ts_autorizacao_item` |
| `prata_beneficiarios_iron` | CONCAT sem CAST + `vw.sitgeap` não existe em `prata.beneficiario` |
| `prata_envio_beneficiario_iron` | `cod_plano` não existe em `v1_geap_pesquisa_plano_raw` |
| `remessas_ajustadas` | `substr()` sobre coluna `timestamp` (usar CAST/date_format) |
| `remessas_gerais` | `ft001.uf` não existe em `faturamento_consolidado` |
| `tabela_opme` | `c1.vlrlancetotal` não existe em `geap_co001_leilao` |
| `vw_base_beneficiario_ouro` | ~13 colunas com nomenclatura errada (`tipo_pessoa`→`tipobeneficiario`, `indsexo`→`sglsexo`, `txtemail`→`email`, etc.) |
| `remessas_ordenadas_kleber` | Validado após permissão Lake Formation (`Describe`) no schema `migracao` |

## ⚪ T-SQL (6) — fora do Athena

Scripts legados SQL Server do GEPROM (não executáveis no Athena; permanecem documentados):

`painel_atencao_a_saude_dwgeap_geprom_fato_auxilio_financeiro`,
`painel_atencao_a_saude_fato_hiperdia`, `painel_atencao_a_saude_fato_internacao_domiciliar`,
`painel_atencao_a_saude_fato_pgc`, `painel_atencao_a_saude_fato_tratamento_seriado`,
`painel_atencao_a_saude_stg_geprom_guias_id`.

## Observações

- A maioria dos erros era de **nomenclatura de coluna** (docs reconstruídos com nomes
  presumidos, marcados `-- ?`) e **CAST ausente em `CONCAT`** — não de tabelas
  inexistentes (schemas resolveram em quase todos).
- Joins mortos (ex.: `Sit`/`Alta`/`Alta2` em `aws_internacoes...`, `PS01` em
  `aws_autorizacao`) foram **removidos** sem alterar o resultado.
- Execução real (não-EXPLAIN) ainda pode falhar por runtime (cast de dados, memória)
  — os EXPLAINs garantem parse + análise de schema.
- Arquivos corrigidos trazem no cabeçalho `Validado via EXPLAIN (correcoes aplicadas)
  em 2026-08-08`; os 7 da seção 🟡 só precisam do preenchimento das listas de códigos
  antes da execução.
