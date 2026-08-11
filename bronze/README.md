# Documentação do Banco `bronze` — Athena GEAP (Predicta)

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Conta AWS | `180294188860` |
| Tabelas (total) | 1.180 |
| Tabelas documentadas | 27 (domínio `inpart` + TMS/remessa) |

O `bronze` é a camada bruta do lakehouse Predicta: tabelas copiadas dos
bancos legados da GEAP (PLANO_SAUDE, FATURAMENTO, PAGAMENTO, ARRECADACAO,
FINANCEIRO, TISS, etc.) e dumps externos (`ts`, `s4e`, `part`, `v1`,
`dataverse`, `cassi`, `inpart`, `iron`).

**Escopo atual: domínio `inpart` (19 tabelas) e domínio TMS/remessa (8 tabelas
`ts_*`/`geap_ti*`/`geap_d024`) documentados** (padrão prata).

## Documentado

### [Domínio `ts`/remessa TMS](ts_ctm_nr_contas.md) — TopSaúde × SISGEAP

Tabelas do sistema TopSaúde (TMS) e das integrações TI026/TI028/TI029,
usadas na conciliação de remessas (ver `queries\remessa_reconciliacao_tms_sisgeap.md`):

| # | Tabela | Resumo |
|---|---|---|
| 1 | [ts_ctm_nr_contas](ts_ctm_nr_contas.md) | Contas médicas TMS (363 colunas); `cod_ts_conta + 6000000000` = GSP do SISGEAP |
| 2 | [ts_ctm_nr](ts_ctm_nr.md) | Remessas (NR): situações, valores do lote, devoluções |
| 3 | [ts_situacao_remessa](ts_situacao_remessa.md) | Dicionário de situações (52) |
| 4 | [ts_prestador_servico](ts_prestador_servico.md) | Cadastro de prestadores: ponte `cod_prestador_ts` ↔ `cod_prestador` (GEAP) |
| 5 | [geap_ti026_recepcao_tercerizada](geap_ti026_recepcao_tercerizada.md) | Recepção de guias pela terceirizada (situação da GSP) |
| 6 | [geap_ti028_guia_finalizada_tercerizada](geap_ti028_guia_finalizada_tercerizada.md) | Guias finalizadas × protocolo externo (remessa TMS) |
| 7 | [geap_ti029_batimento_remessa_tms](geap_ti029_batimento_remessa_tms.md) | Batimento oficial conta TMS ↔ GSP (21M linhas) |
| 8 | [geap_d024_contratado](geap_d024_contratado.md) | Cadastro de contratados (nome, banco, CNES...) |

### [Domínio `inpart`](inpart/inpart/README.md) — Integração Inpart Saúde (OPME)

[Índice completo](inpart/README.md) — 19 views `inpart_vw_geap_*` da
plataforma Inpart (cotações e pedidos de OPME):

| # | Tabela | Resumo |
|---|---|---|
| 1 | [inpart_vw_geap_codigo_fornecedor_uf](inpart/inpart_vw_geap_codigo_fornecedor_uf.md) | Código externo do fornecedor (distribuidor) por UF |
| 2 | [inpart_vw_geap_convenio](inpart/inpart_vw_geap_convenio.md) | Convênios (2262 = GEAP Autogestão) |
| 3 | [inpart_vw_geap_cotacao](inpart/inpart_vw_geap_cotacao.md) | Cotações de OPME (cabeçalho) |
| 4 | [inpart_vw_geap_cotacao_distribuidor](inpart/inpart_vw_geap_cotacao_distribuidor.md) | Participação/andamento da cotação por distribuidor |
| 5 | [inpart_vw_geap_cotacao_historico](inpart/inpart_vw_geap_cotacao_historico.md) | Histórico de ações da cotação (auditoria) |
| 6 | [inpart_vw_geap_cotacao_item](inpart/inpart_vw_geap_cotacao_item.md) | Itens da cotação (produtos, valores negociados) |
| 7 | [inpart_vw_geap_cotacao_item_preco_medio](inpart/inpart_vw_geap_cotacao_item_preco_medio.md) | Itens da cotação com preços médios de referência |
| 8 | [inpart_vw_geap_distribuidor](inpart/inpart_vw_geap_distribuidor.md) | Distribuidores (fornecedores) Inpart |
| 9 | [inpart_vw_geap_distribuidor_geap](inpart/inpart_vw_geap_distribuidor_geap.md) | Distribuidores sob o código GEAP (nrocontratado) |
| 10 | [inpart_vw_geap_fabricante](inpart/inpart_vw_geap_fabricante.md) | Fabricantes de OPME |
| 11 | [inpart_vw_geap_hospital](inpart/inpart_vw_geap_hospital.md) | Hospitais clientes (cdexterno = nrocontratado GEAP) |
| 12 | [inpart_vw_geap_integracao_exportacao](inpart/inpart_vw_geap_integracao_exportacao.md) | Agenda de exportações para a GEAP (webservice) |
| 13 | [inpart_vw_geap_integracao_exportacao_log](inpart/inpart_vw_geap_integracao_exportacao_log.md) | Log das exportações (payload SOAP/XML, erros) |
| 14 | [inpart_vw_geap_item](inpart/inpart_vw_geap_item.md) | Catálogo de itens OPME (ANVISA, preço tabela) |
| 15 | [inpart_vw_geap_medico](inpart/inpart_vw_geap_medico.md) | Médicos solicitantes |
| 16 | [inpart_vw_geap_pedido](inpart/inpart_vw_geap_pedido.md) | Pedidos de OPME gerados a partir das cotações |
| 17 | [inpart_vw_geap_pedido_historico](inpart/inpart_vw_geap_pedido_historico.md) | Histórico de ações do pedido (auditoria) |
| 18 | [inpart_vw_geap_pedido_item](inpart/inpart_vw_geap_pedido_item.md) | Itens do pedido (quantidades, valores, status) |
| 19 | [inpart_vw_geap_usuario](inpart/inpart_vw_geap_usuario.md) | Usuários Inpart (perfis, e-mail) |

## Chaves de junção (domínio TMS/remessa)

| Relação | Chaves |
|---|---|
| Conta TMS → GSP SISGEAP | `cod_ts_conta + 6000000000` = `faturamento_consolidado.Nrogsp` (confirmado na TI029) |
| Batimento oficial | `geap_ti029_batimento_remessa_tms` (`cod_ts_conta`/`nrogsp`/`num_grd`) |
| Conta × remessa (NR) | `ts_ctm_nr_contas.Num_Grd` → `ts_ctm_nr.Num_grd` (varchar — cast) |
| Situação | `ts_ctm_nr.ind_situacao` → `ts_situacao_remessa.ind_situacao` |
| Prestador TMS → GEAP | `ts_ctm_nr_contas.cod_prestador_ts` → `ts_prestador_servico` → `cod_prestador` (= `Nrocontratado`) |
| Recurso/reversão (TMS) | `cod_ts_conta_srcrev` / `num_grd_srcrev` (aponta a conta/remessa original) |
| Guia finalizada ↔ GSP | `geap_ti026/ti028.nroguiafinalizada` → `faturamento_consolidado.NroGuiaFinalizada` |
| Remessa TMS ↔ GSP (joins) | `geap_ti028.nroprotocoloexterno` = `geap_ti029.num_grd`; `geap_ti029.num_grd` = `ts_ctm_nr_contas.num_grd` |

## Chaves de junção (domínio Inpart)

| Relação | Chaves |
|---|---|
| Cotação | `chavecotacao` = `numerocotacao`-`idcliente`-`idconvenio` |
| Pedido | `chavepedido` = `nro pedido`-`idcliente`-`idconvenio` |
| Cotação × distribuidor | `chavecotacao` + `iddistribuidor` |
| Cotação × item | `chavecotacao` + `iddistribuidor` + `idfabricante` |
| Pedido × item | `chavepedido` + `cdprodutoinpart` |
| Hospital (Inpart) × GEAP | `idcliente` → `cdexterno` = `nrocontratado` (tabelas GEAP) |
| Distribuidor (Inpart) × GEAP | `iddistribuidor` → `distribuidor_geap.iddistribuidor` (`codigo` = nrocontratado) |
| Convênio | `idconvenio` = 2262 (GEAP Autogestão) |
| Beneficiário | `codigoassociado` (carteira) / `senhaconvenio` (autorização) |

## Visão geral do banco (tabelas ainda não documentadas)

Distribuição por domínio (1.153 tabelas restantes):

| Domínio | Qtd | Domínio | Qtd |
|---|---|---|---|
| `ts_*` | 206 | `geap_*` (diversos) | ~367 |
| `geap_d*` | 122 | `geap_ps*` | 65 |
| `part_*` | 80 | `s4e_*` | 64 |
| `geap_ads*` | 78 | `geap_ft*` | 48 |
| `geap_pr*` | 41 | `dataverse_*` | 31 |
| `v1_*` | 25 | `iron_*` | 10 |
| `cassi_*` | 3 | `tms_*`, `vw_*`, `db_extratos*`, `desempenho*`, `divergencia*` | 7 |

## Convenções do banco (relevantes para consultas)

- Quase todas as tabelas trazem `database_pred` (origem: PLANO_SAUDE,
  FATURAMENTO, PAGAMENTO, TISS, ARRECADACAO, FINANCEIRO, IBGE, SIMPRO...).
- Sufixos: `_snapshot` (foto mensal), `_raw` (cru), `_pre_auditoria`,
  `_backup`, cópias com sufixo hash.
- Existem colunas com espaços/acentos (ex.: `db_extratos` `"nome beneficiário"`,
  `geap_antecipado_efetivado` `"vlr antecipado"`) — exigem aspas duplas.
- Valores monetários legados como `string`/`decimal` com máscara
  (ex.: `21909,23`) — atenção ao cast em joins.
- `part_*` são arquivos parquet avulsos, sem `database_pred`.
