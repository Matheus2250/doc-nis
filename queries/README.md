# Queries

Documentação de consultas analíticas de uso recorrente no Athena.

> Os arquivos SQL originais ficam em `queries\sql\` (nome normalizado, sem
> acentos/espaços). Parte deles foi **reconstruída a partir da documentação**
> após a remoção da pasta original `Query's` — esses arquivos trazem a nota
> "RECONSTRUÍDO" no cabeçalho.
>
> Todos os 78 arquivos Athena foram **validados via EXPLAIN em 2026-08-08**
> (detalhes e correções em `..\relatorio_validacao.md`); arquivos corrigidos
> trazem "Validado via EXPLAIN" no cabeçalho. Os 7 marcados como 🟡 no
> relatório exigem preencher listas de códigos antes de executar.

## Remessas TMS × SISGEAP

| Arquivo | SQL | Objetivo |
|---|---|---|
| `remessa_reconciliacao_tms_sisgeap.md` | `sql\remessa_reconciliacao_tms_sisgeap.sql` | Reconciliação de remessas TMS × SISGEAP para resolução de demandas de remessa (situação, valores, recursos e devoluções) |

## Índice geral

| Arquivo | SQL | Objetivo |
|---|---|---|
| `analise_iron_por_competencia.md` | `sql\analise_iron_por_competencia.sql` | Perfil demográfico + utilização 12M por beneficiário IRON de uma competência |
| `analise_remessas_final_sigeapxtms.md` | `sql\analise_remessas_final_sigeapxtms.sql` | Espelho TMS × SISGEAP de remessas do contratado 27002110 (situação, valores, recursos, devoluções) |
| `aps_risco.md` | `sql\aps_risco.sql` | Score de risco anual (preventivos, cardiovascular, consultas, internações) por beneficiário APS |
| `autorizacao_por_cbo_solicitante.md` | `sql\autorizacao_por_cbo_solicitante.sql` | Autorizações TMS de consulta eletiva/SP-SADT com especialidade traduzida do CBO |
| `aws_autorizacao.md` | `sql\aws_autorizacao.sql` | Itens de autorização para 19 códigos de procedimentos fixos |
| `aws_carteira_aps_iron.md` | `sql\aws_carteira_aps_iron.sql` | Série mensal da carteira APS Iron (captação acumulada + enquadramento A–E) |
| `aws_classificacoes.md` | `sql\aws_classificacoes.sql` | Classifica eventos com internação, imunoterapia, oncologia, exame, diárias e caráter |
| `aws_condicoes_de_saude.md` | `sql\aws_condicoes_de_saude.sql` | 22 flags de condições crônicas por beneficiário ativo + total de comorbidades |
| `aws_conflito_aps.md` | `sql\aws_conflito_aps.sql` | Classificação de eventos de faturamento por tipo para análise de conflitos APS |
| `aws_consultas_iron.md` | `sql\aws_consultas_iron.sql` | Consultas concluídas da plataforma IRON vinculadas ao beneficiário GEAP |
| `aws_descredenciamento_hospitalar.md` | `sql\aws_descredenciamento_hospitalar.sql` | Faturamento classificado dos 48 contratados descredenciados (diárias, UTI, faixa etária) |
| `aws_dimensao_contratado.md` | `sql\aws_dimensao_contratado.sql` | Dimensão de contratados: cadastro + classe + grupo econômico + status do contrato |
| `aws_dimensao_localizacao.md` | `sql\aws_dimensao_localizacao.sql` | Prova de conceito do dicionário de cidades `geap_d044_cidade` |
| `aws_enquadramento_aps_iron.md` | `sql\aws_enquadramento_aps_iron.sql` | Enquadramento IRON A–E por beneficiário na competência (com regra de validação ativo/cancelado) |
| `aws_estudo_iron_12m.md` | `sql\aws_estudo_iron_12m.sql` | Uso de saúde 720 dias antes × depois da captação APS IRON |
| `aws_faturamento.md` | `sql\aws_faturamento.sql` | Extrato de `faturamento_consolidado` classificado por TpoEvento, exame, caráter e assistência |
| `aws_faturamento_nis_basica.md` | `sql\aws_faturamento_nis_basica.sql` | Extrato simplificado por item de um beneficiário/contratado específicos |
| `aws_inscricao_aps_mailing.md` | `sql\aws_inscricao_aps_mailing.sql` | Mailing de ativos inscritos em APS (SÍRIO/IRON/AMPARO) com conflitos e contatos |
| `aws_internacoes_acima_de_15_dias_2026.md` | `sql\aws_internacoes_acima_de_15_dias_2026.sql` | Internações > 15 dias relacionadas a 2026, com endereço e tipo de internação |
| `aws_internados_hoje.md` | `sql\aws_internados_hoje.sql` | Beneficiários internados hoje (internação ativa × alta de contas/app e limite de diárias) |
| `aws_laboratorios.md` | `sql\aws_laboratorios.sql` | Faturamento de laboratórios (classe 21): valores, glosa, SIP e grupo econômico |
| `aws_mailing_indicadores_onco.md` | `sql\aws_mailing_indicadores_onco.sql` | Mailing de rastreio oncológico (mamografia, HPV, SOF, colonoscopia) com elegibilidade |
| `aws_nip.md` | `sql\aws_nip.sql` | Lista geral de NIPs desde 2023 (motivos, situação GEAP) — base das demandas NIP |
| `aws_pedidos_ultimos_90_dias.md` | `sql\aws_pedidos_ultimos_90_dias.sql` | Pedidos de autorização (int/SADT) dos últimos 90 dias classificados por tipo de evento |
| `aws_perfil_aps_digital.md` | `sql\aws_perfil_aps_digital.sql` | Perfil de saúde (enquadramento A–E, comorbidades, antiguidade) dos usuários da APS digital |
| `aws_pgc_id.md` | `sql\aws_pgc_id.sql` | Identificação de clientes PGC/Domiciliar desde 2025, com flag de oncologia |
| `aws_sla_nip.md` | `sql\aws_sla_nip.sql` | SLA dos questionamentos NIP por etapa em dias úteis (semáforo por horas restantes) |
| `aws_sla_os.md` | `sql\aws_sla_os.sql` | SLA de OS em dias úteis (com feriados) e status dentro/fora do prazo |
| `aws_sla_os_prazos_por_motivo.md` | `sql\aws_sla_os_prazos_por_motivo.sql` | Variante do SLA de OS com os prazos brutos abertos por NmeTpoCaso/NmeMtvAtendimento/NmeMtvAtendimentoItem |
| `aws_tipo_exames.md` | `sql\aws_tipo_exames.sql` | Fragmento CASE que classifica exames (NroGrpSIP=20) |
| `aws_tipos_de_evento_iron.md` | `sql\aws_tipos_de_evento_iron.sql` | Eventos do captado IRON com métricas antes/pós captação e status do vínculo |
| `aws_tipos_de_evento_sirio.md` | `sql\aws_tipos_de_evento_sirio.sql` | Eventos dos captados Sírio antes vs depois da inscrição na APS (janela espelhada) |
| `aws_tipos_de_eventos_aps_geral.md` | `sql\aws_tipos_de_eventos_aps_geral.sql` | Eventos da população APS classificados por tipo com scores de risco |
| `aws_total_beneficiario_corporativo_aberto.md` | `sql\aws_total_beneficiario_corporativo_aberto.sql` | Beneficiários da carteira ouro por cidade e plano desde 202401 |
| `aws_total_beneficiario_por_cidade.md` | `sql\aws_total_beneficiario_por_cidade.sql` | Beneficiários ativos por UF/cidade com fallback mês corrente → anterior |
| `aws_total_beneficiarios_aps.md` | `sql\aws_total_beneficiarios_aps.sql` | Total de beneficiários ativos captados (Sírio/IRON/Amparo) por UF |
| `aws_trilha_oncologica.md` | `sql\aws_trilha_oncologica.sql` | Solicitações de autorização classificadas em trilhas oncológicas |
| `aws_vinculacao_nip.md` | `sql\aws_vinculacao_nip.sql` | Vínculos NIP ↔ registros ANS atualizados desde 2023 |
| `aws_viw_beneficiario.md` | `sql\aws_viw_beneficiario.sql` | Amostra da view `geap_vw_beneficiario` (dados básicos do beneficiário) |
| `base_integracao_iron.md` | `sql\base_integracao_iron.sql` | Payload de integração IRON em 5 blocos (inclusão, inativação, reativação, atualização) |
| `beneficiarios_ativos_prata.md` | `sql\beneficiarios_ativos_prata.sql` | Carteira de beneficiários ≤ 14 anos, ativos/suspensos, sem reciprocidade |
| `calabreso.md` | `sql\calabreso.sql` | Reconciliação de remessas com recurso consolidado (prioridade SISGEAP) |
| `carteira_sirio.md` | `sql\carteira_sirio.sql` | Série mensal de CPFs cadastrados na APS Sírio (DF/SP) |
| `cids_oncologia.md` | `sql\cids_oncologia.sql` | Beneficiários com CID oncológico (C00–C97/D45–D69) agregados por beneficiário |
| `detalhamento_assistencial_conveniada.md` | `sql\detalhamento_assistencial_conveniada.sql` | Relatório de detalhamento assistencial (frequências e % de despesa) de uma conveniada, por período |
| `faturamento_com_aps.md` | `sql\faturamento_com_aps.sql` | Faturamento linha a linha de idosos (≥ 60) com identificação de APS Sírio/Iron |
| `faturamento_consolidado_base.md` | `sql\faturamento_consolidado_base.sql` | Base item a item do faturamento SISGEAP (7 origens) enriquecida |
| `faturamento_opme.md` | `sql\faturamento_opme.sql` | Cruzamento de autorizações de OPME (TMS) com remessa e prestador |
| `idosos_cids_demencia.md` | `sql\idosos_cids_demencia.sql` | Utilização de idosos 60+ com CIDs de demência (F00–F09) |
| `indicadores_rastreio_oncologia_aws.md` | `sql\indicadores_rastreio_oncologia_aws.sql` | Indicadores de rastreio oncológico por faixa etária e janela 12m/24m |
| `inpart.md` | `sql\inpart.sql` | Base analítica Inpart: cotação, pedido, histórico e hospital de OPME |
| `motivo_de_glosa.md` | `sql\motivo_de_glosa.sql` | Motivos de glosa de contas e itens de remessas TMS específicas |
| `nutricao_por_estado.md` | `sql\nutricao_por_estado.sql` | Beneficiários distintos com faturamento desde 2025 nos contratados de nutrição |
| `oncologia.md` | `sql\oncologia.sql` | Base de faturamento oncológico (subgrupos SIP 3030/3035/8102–8104) |
| `painel_atencao_a_saude_dimensao_beneficiarios_programas.md` | `sql\painel_atencao_a_saude_dimensao_beneficiarios_programas.sql` | Dimensão de beneficiários dos programas (PGC, Tratamento Seriado, Hiperdia, Internação Domiciliar) |
| `painel_atencao_a_saude_dimensao_calendario_programas.md` | `sql\painel_atencao_a_saude_dimensao_calendario_programas.sql` | Dimensão de datas do painel (hierarquia ano/mês/semana/trimestre) |
| `painel_atencao_a_saude_dimensao_servicos_programas_assistenciais.md` | `sql\painel_atencao_a_saude_dimensao_servicos_programas_assistenciais.sql` | Dimensão de serviços dos programas assistenciais (catálogo SIP) |
| `painel_atencao_a_saude_dwgeap_geprom_fato_auxilio_financeiro.md` | `sql\painel_atencao_a_saude_dwgeap_geprom_fato_auxilio_financeiro.sql` | Fato de auxílio financeiro (T-SQL, 65 serviços, desde 2017) |
| `painel_atencao_a_saude_fato_hiperdia.md` | `sql\painel_atencao_a_saude_fato_hiperdia.sql` | Fato de Hiperdia (T-SQL, 11 serviços, desde 2017) |
| `painel_atencao_a_saude_fato_internacao_domiciliar.md` | `sql\painel_atencao_a_saude_fato_internacao_domiciliar.sql` | Fato de internação domiciliar (T-SQL sobre `GEPROM.GUIAS_ID`) |
| `painel_atencao_a_saude_fato_pgc.md` | `sql\painel_atencao_a_saude_fato_pgc.sql` | Fato PGC (guias quitadas, 34 serviços, janela 2017+) |
| `painel_atencao_a_saude_fato_tratamento_seriado.md` | `sql\painel_atencao_a_saude_fato_tratamento_seriado.sql` | Fato de tratamento seriado (16 serviços) |
| `painel_atencao_a_saude_guias_auxilio_financeiro.md` | `sql\painel_atencao_a_saude_guias_auxilio_financeiro.sql` | Extração prata de Auxílio Financeiro (65 serviços, 2021+) |
| `painel_atencao_a_saude_guias_hiperdia.md` | `sql\painel_atencao_a_saude_guias_hiperdia.sql` | Extração prata de Hiperdia (11 serviços, janela com teto) |
| `painel_atencao_a_saude_guias_id.md` | `sql\painel_atencao_a_saude_guias_id.sql` | Extração prata de guias de internação domiciliar |
| `painel_atencao_a_saude_guias_pgc.md` | `sql\painel_atencao_a_saude_guias_pgc.sql` | Extração prata de PGC (34 serviços, 2021+) |
| `painel_atencao_a_saude_guias_tratamento_seriado.md` | `sql\painel_atencao_a_saude_guias_tratamento_seriado.sql` | Extração prata de tratamento seriado (16 serviços, 2021+) |
| `painel_atencao_a_saude_stg_geprom_guias_id.md` | `sql\painel_atencao_a_saude_stg_geprom_guias_id.sql` | Staging `GEPROM.GUIAS_ID`: guias quitadas/faturadas × autorizações de internação domiciliar |
| `partos.md` | `sql\partos.sql` | Itens de parto (normal × cesáreo) desde 2024, com conta TMS e solicitante |
| `pedidos_pendentes_por_crm_solicitante.md` | `sql\pedidos_pendentes_por_crm_solicitante.sql` | Pedidos pendentes de análise filtrados por lista de médicos solicitantes (CRM+UF) |
| `pedidos_por_criticas_dia.md` | `sql\pedidos_por_criticas_dia.sql` | Pedidos de autorização com crítica (motivo 319) de um dia específico |
| `pedidos_por_tipo_de_tratamento.md` | `sql\pedidos_por_tipo_de_tratamento.sql` | Pedidos de autorização TMS dos tratamentos 7/26 sem internação |
| `pedidos_regulados_por_usuario.md` | `sql\pedidos_regulados_por_usuario.sql` | Itens de pedidos regulados por um usuário desde 2025 |
| `populacao_elegivel_rastreio_oncologico.md` | `sql\populacao_elegivel_rastreio_oncologico.sql` | Denominadores (mulheres 50-69, mulheres 25-60, total > 50 anos) para cobertura de rastreio oncológico |
| `prata_beneficiarios_iron.md` | `sql\prata_beneficiarios_iron.sql` | Extrato mensal de beneficiários enquadrados A–E (query-fonte de `prata.beneficiarios_iron`) |
| `prata_envio_beneficiario_iron.md` | `sql\prata_envio_beneficiario_iron.sql` | Base de envio de beneficiários à Iron (query-fonte de `prata.envio_beneficiarios_iron`) |
| `programas_assistenciais_nutricao.md` | `sql\programas_assistenciais_nutricao.sql` | Eventos de nutrição (3.079 serviços) de beneficiários PGC/Internação Domiciliar |
| `regulacao_sigeap.md` | `sql\regulacao_sigeap.sql` | Solicitações de autorização da regulação TISS (RT001/RT003) para 19 serviços |
| `remessas_ajustadas.md` | `sql\remessas_ajustadas.sql` | Espelho de remessas TS × SISGEAP a partir de `prata.guia_prestador` |
| `remessas_devolvidas.md` | `sql\remessas_devolvidas.sql` | Remessas devolvidas por prestador em `ts_ctm_nr` |
| `remessas_gerais.md` | `sql\remessas_gerais.sql` | Remessas de um contratado agregadas por GSP com batimento TMS e situação |
| `remessas_ordenadas_kleber.md` | `sql\remessas_ordenadas_kleber.sql` | Status de remessas TMS com pares original × recurso e glosa calculada |
| `saude_mental.md` | `sql\saude_mental.sql` | Base de eventos de saúde mental (CID F, terapias PSI, CBO) |
| `tabela_opme.md` | `sql\tabela_opme.sql` | Consolidação de pedidos OPME entre SISGEAP (leilões) e Inpart (cotações) |
| `tea_estado_x_cidade.md` | `sql\tea_estado_x_cidade.sql` | Contagem de beneficiários TEA distintos por UF/cidade |
| `tipo_evento.md` | `sql\tipo_evento.sql` | Fragmento do CASE de classificação `TpoEvento` |
| `vw_base_beneficiario_ouro.md` | `sql\vw_base_beneficiario_ouro.sql` | Base "ouro" de beneficiários ativos + cancelados, com nome em MD5 |

Convenções:

- Queries são documentadas em `.md` e o SQL fica em `sql\` (mesmo nome, extensão `.sql`).
- Parâmetros de negócio (contratado, remessa, datas) ficam sempre destacados.
- Tabelas sem documentação própria em `bronze\`/`prata\` são descritas minimamente no
  próprio documento da query.
