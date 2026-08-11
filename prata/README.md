# Documentação do Banco `prata` — Athena GEAP (Predicta)

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Conta AWS | `180294188860` |
| Tabelas documentadas | 62 / 62 |

Este diretório contém a documentação de todas as tabelas do banco `prata` do
AWS Athena (GEAP — camada prata do lakehouse Predicta), para servir de contexto
a IAs gerarem queries precisas.

## Índice de tabelas

| # | Tabela | Resumo |
|---|---|---|
| 1 | [arrecadacao_ficha_financeira_cliente](arrecadacao_ficha_financeira_cliente.md) | Ficha financeira por cliente: cobranças e arrecadação |
| 2 | [arrecadacao_historico_calculo_cliente](arrecadacao_historico_calculo_cliente.md) | Histórico de cálculo de cobrança por cliente (liminar, competência AAAAMM) |
| 3 | [arrecadacao_conta_corrente_participacao](arrecadacao_conta_corrente_participacao.md) | Participações em conta corrente (rubricas CCP) por beneficiário/competência |
| 4 | [autorizacao](autorizacao.md) | Autorizações TMS/SISGEAP (55 colunas) |
| 5 | [beneficiario](beneficiario.md) | Cadastro mestre de beneficiários (156 colunas) |
| 6 | [beneficiario_snapshot](beneficiario_snapshot.md) | Snapshot mensal do cadastro de beneficiários (partição `data_snapshot`) |
| 7 | [beneficiarios_iron](beneficiarios_iron.md) | Beneficiários na plataforma Iron (status Ativo/Cancelado) |
| 8 | [carteira_beneficiario](carteira_beneficiario.md) | Elegibilidade mensal da carteira (situações 1-Ingresso/2-Reingresso/4-Ativo/5-Cancelado) |
| 9 | [carteira_beneficiario_snapshot](carteira_beneficiario_snapshot.md) | Snapshot mensal da carteira (partição `data_snapshot`) |
| 10 | [carteira_beneficiario_snapshot_bkp_202607](carteira_beneficiario_snapshot_bkp_202607.md) | Backup do snapshot de carteira (preferir a tabela 8) |
| 11 | [cep_logradouro](cep_logradouro.md) | Logradouros DNE/Correios |
| 12 | [cep_municipio](cep_municipio.md) | Municípios DNE/Correios |
| 13 | [contas](contas.md) | Contas médicas com glosas |
| 14 | [conveniada](conveniada.md) | Conveniadas/patrocinadoras (ex.: 22=MS, 0=INAMPS) |
| 15 | [desempenho_carteira](desempenho_carteira.md) | Desempenho financeiro por beneficiário × competência (receita, per capita, participação, despesas, glosas) |
| 16 | [desempenho_carteira_snapshot](desempenho_carteira_snapshot.md) | Snapshot do desempenho da carteira |
| 17 | [despesa_item](despesa_item.md) | Despesas por item de procedimento (remessa/GSP, glosas, prestador) |
| 18 | [dim_calendario](dim_calendario.md) | Dimensão calendário (dias úteis, feriados, períodos) |
| 19 | [dim_conveniada](dim_conveniada.md) | Dimensão conveniadas (percentuais, pisos/tetos, CNPJ) |
| 20 | [dim_custeio](dim_custeio.md) | Tipos de custeio (CO-PATROCINADO, AGREGADO, ISENTO) |
| 21 | [dim_geografica](dim_geografica.md) | UAs e regiões geográficas |
| 22 | [dim_lotacao](dim_lotacao.md) | Lotações internas GEAP |
| 23 | [dim_plano](dim_plano.md) | Planos de saúde (registro ANS, segmentação, abrangência) |
| 24 | [dim_servico](dim_servico.md) | Catálogo de serviços/procedimentos (TUSS, regras de uso) |
| 25 | [dim_status_documento](dim_status_documento.md) | Status de documentos (Aprovado, Cancelado...) |
| 26 | [dim_sub_tipo_documento](dim_sub_tipo_documento.md) | Sub-tipos de documentos |
| 27 | [dim_tipo_documento](dim_tipo_documento.md) | Tipos de documentos |
| 28 | [dim_vinculo](dim_vinculo.md) | Vínculos familiares (ANS/e-Social, limites) |
| 29 | [envio_beneficiarios_iron](envio_beneficiarios_iron.md) | Beneficiários enviados à plataforma Iron |
| 30 | [faixa_etaria](faixa_etaria.md) | Idade → faixa etária ANS/GEAP |
| 31 | [faixa_etaria_snapshot](faixa_etaria_snapshot.md) | Snapshot da tabela de faixas etárias |
| 32 | [faturamento_consolidado](faturamento_consolidado.md) | Faturamento consolidado por item de GSP quitada (tabela principal de despesas) |
| 33 | [faturamento_eventos](faturamento_eventos.md) | Eventos de faturamento por item |
| 34 | [faturamento_opme_ppe](faturamento_opme_ppe.md) | OPME paga via PPE (Processo de Pagamento Especial) |
| 35 | [faturamento_opme_sisgeap](faturamento_opme_sisgeap.md) | OPME SISGEAP com leilão (lances/descontos) |
| 36 | [guia](guia.md) | Guias de prestador por etapa (TISS, valores, glosas) |
| 37 | [guia_prestador](guia_prestador.md) | Reconciliação de guias SISGEAP × TMS (recursos/devoluções) |
| 38 | [integracao_envio_iron](integracao_envio_iron.md) | Log de envio à Iron (payload de resposta, sucesso) |
| 39 | [iron_pessoa](iron_pessoa.md) | Pessoas na Iron com controle de envio |
| 40 | [item](item.md) | Itens de guias (procedimentos, glosas automáticas/manuais) |
| 41 | [opme](opme.md) | Itens OPME autorizados via cotação |
| 42 | [opme_pedido](opme_pedido.md) | Itens OPME por pedido (Reverso, Pré-cirúrgico; SISGEAP/Inpart) |
| 43 | [pagamento](pagamento.md) | Pagamentos de guias por item (valores, participação) |
| 44 | [pedido_datas](pedido_datas.md) | Datas e prazos de pedidos de autorização (SLA) |
| 45 | [potencial_conveniadas](potencial_conveniadas.md) | Potencial de titulares/dependentes por conveniada |
| 46 | [prestador](prestador.md) | Cadastro mestre de prestadores |
| 47 | [receita_historico_calculo](receita_historico_calculo.md) | Histórico de cálculo de receita por beneficiário × competência |
| 48 | [remessa](remessa.md) | Remessas de faturamento por etapa (valores, situações) |
| 49 | [remessa_inpart](remessa_inpart.md) | Remessas de OPME do Inpart |
| 50 | [report107_quitados](report107_quitados.md) | Relatório 107 — contas quitadas (valores por grupo contábil) |
| 51 | [report107_todas_contas](report107_todas_contas.md) | Relatório 107 — todas as contas (layout ANS/TISS) |
| 52 | [report108_controle_gerencial_eventos_liquidar](report108_controle_gerencial_eventos_liquidar.md) | Relatório 108 — eventos a liquidar (passivo, prazos) |
| 53 | [report108_todas_contas](report108_todas_contas.md) | Relatório 108 — todas as contas |
| 54 | [tb_custeio_planos_geap](tb_custeio_planos_geap.md) | Custeio de planos por conveniada × faixa etária (mensalidades) |
| 55 | [tmp_excel_gsp_nov24](tmp_excel_gsp_nov24.md) | Temporária (planilha GSP nov/2024) — acesso negado, não usar |
| 56 | [tmp_excel_nov24_cmp](tmp_excel_nov24_cmp.md) | Temporária (planilha CMP nov/2024) — acesso negado, não usar |
| 57 | [ts_v1_autorizacao](ts_v1_autorizacao.md) | Autorizações (pedidos) — volume, grupos, situações |
| 58 | [ts_v1_autorizacao_base_sla](ts_v1_autorizacao_base_sla.md) | Base de SLA de autorizações (durações de análise) |
| 59 | [ts_v1_autorizacao_itens](ts_v1_autorizacao_itens.md) | Itens de autorizações (procedimentos por pedido) |
| 60 | [v1_geap_base_beneficiario](v1_geap_base_beneficiario.md) | Base de beneficiários v1 (município IBGE, hash do nome) |
| 61 | [viw_rpt_report002](viw_rpt_report002.md) | View Relatório 002 — GSP para pagamento (dados bancários, OL) |

## Convenções

- Cada arquivo segue o padrão: header (database/workgroup/região), descrição,
  estrutura de colunas (nome/tipo/descrição), amostra de dados, observações e
  consultas SQL de referência.
- Colunas "1" (chaves, ex.: `nroinscricao`, `uf`, `data`) podem não aparecer no
  `DESCRIBE`, mas estão nos dados — documentadas a partir do `SELECT *`.
- Tabelas com `_snapshot` = fotos mensais (partição `data_snapshot`).
- Tabelas `tmp_*` são temporárias e devem ser evitadas em produção.

## Grupos temáticos

- **Receita/carteira**: `carteira_beneficiario*`, `desempenho_carteira*`,
  `arrecadacao_*`, `receita_historico_calculo`, `potencial_conveniadas`,
  `tb_custeio_planos_geap`, `faixa_etaria*`, `v1_geap_base_beneficiario`
- **Despesa/pagamento**: `faturamento_*`, `guia*`, `item`, `pagamento`,
  `remessa*`, `despesa_item`, `contas`, `report107_*`, `report108_*`,
  `viw_rpt_report002`
- **OPME**: `opme*`, `faturamento_opme_*`, `remessa_inpart`
- **Autorização**: `autorizacao`, `pedido_datas`, `ts_v1_autorizacao*`
- **Dimensões**: `dim_*` (calendario, conveniada, custeio, geografica, lotacao,
  plano, servico, status/sub/tipo documento, vinculo), `cep_*`
- **Integração Iron**: `beneficiarios_iron`, `envio_beneficiarios_iron`,
  `integracao_envio_iron`, `iron_pessoa`
- **Cadastro**: `beneficiario*`, `conveniada`, `prestador`

## Chaves de junção comuns

| Relação | Chaves |
|---|---|
| Beneficiário | `nroinscricao` (+ `seqcliente` → `idcliente`) |
| Carteira | `num_carteira` / `nrocartao` / `num_associado` |
| Conveniada | `nroconveniada` / `sglconveniada` |
| Plano | `nroplano` (dim: `dim_plano`) |
| Prestador | `nrocontratado` / `cod_prestador` (dim: `prestador`, `geap_nrocontratado`) |
| Procedimento | `nroservico` / `cod_procedimento` (dim: `dim_servico`) |
| GSP/Conta | `nrogsp` (cuidado com tipo decimal/double — cast em joins) |
| Autorização | `nrosenhaautorizacao` / `senhaconvenio` |
