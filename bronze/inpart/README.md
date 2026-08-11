# Documentação do banco `bronze` — Domínio `inpart` (Inpart Saúde)

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Conta AWS | `180294188860` |
| Tabelas documentadas | 19 / 19 |
| Origem | Banco `InpartSaude` (coluna `database_pred` = `InpartSaude`) |

Domínio com as 19 views de integração entre a GEAP e o **Inpart Saúde**
(plataforma de cotação/negociação de OPME — órteses, próteses e materiais).
Todas as tabelas têm prefixo `inpart_vw_geap_*` e representam a visão
exportada do sistema Inpart para o lakehouse Predicta.

## Índice de tabelas

| # | Tabela | Resumo |
|---|---|---|
| 1 | [inpart_vw_geap_codigo_fornecedor_uf](inpart_vw_geap_codigo_fornecedor_uf.md) | Código externo do fornecedor (distribuidor) por UF |
| 2 | [inpart_vw_geap_convenio](inpart_vw_geap_convenio.md) | Convênios (2262 = GEAP Autogestão) |
| 3 | [inpart_vw_geap_cotacao](inpart_vw_geap_cotacao.md) | Cotações de OPME (cabeçalho) |
| 4 | [inpart_vw_geap_cotacao_distribuidor](inpart_vw_geap_cotacao_distribuidor.md) | Participação/andamento da cotação por distribuidor |
| 5 | [inpart_vw_geap_cotacao_historico](inpart_vw_geap_cotacao_historico.md) | Histórico de ações da cotação (auditoria) |
| 6 | [inpart_vw_geap_cotacao_item](inpart_vw_geap_cotacao_item.md) | Itens da cotação (produtos, valores negociados) |
| 7 | [inpart_vw_geap_cotacao_item_preco_medio](inpart_vw_geap_cotacao_item_preco_medio.md) | Itens da cotação com preços médios de referência |
| 8 | [inpart_vw_geap_distribuidor](inpart_vw_geap_distribuidor.md) | Distribuidores (fornecedores) Inpart |
| 9 | [inpart_vw_geap_distribuidor_geap](inpart_vw_geap_distribuidor_geap.md) | Distribuidores sob o código GEAP (nrocontratado) |
| 10 | [inpart_vw_geap_fabricante](inpart_vw_geap_fabricante.md) | Fabricantes de OPME |
| 11 | [inpart_vw_geap_hospital](inpart_vw_geap_hospital.md) | Hospitais clientes (cdexterno = nrocontratado GEAP) |
| 12 | [inpart_vw_geap_integracao_exportacao](inpart_vw_geap_integracao_exportacao.md) | Agenda de exportações para a GEAP (webservice) |
| 13 | [inpart_vw_geap_integracao_exportacao_log](inpart_vw_geap_integracao_exportacao_log.md) | Log das exportações (payload SOAP/XML, erros) |
| 14 | [inpart_vw_geap_item](inpart_vw_geap_item.md) | Catálogo de itens OPME (ANVISA, preço tabela) |
| 15 | [inpart_vw_geap_medico](inpart_vw_geap_medico.md) | Médicos solicitantes |
| 16 | [inpart_vw_geap_pedido](inpart_vw_geap_pedido.md) | Pedidos de OPME gerados a partir das cotações |
| 17 | [inpart_vw_geap_pedido_historico](inpart_vw_geap_pedido_historico.md) | Histórico de ações do pedido (auditoria) |
| 18 | [inpart_vw_geap_pedido_item](inpart_vw_geap_pedido_item.md) | Itens do pedido (quantidades, valores, status) |
| 19 | [inpart_vw_geap_usuario](inpart_vw_geap_usuario.md) | Usuários Inpart (perfis, e-mail) |

## Chaves de junção (domínio Inpart)

| Relação | Chaves |
|---|---|
| Cotação | `chavecotacao` = `numerocotacao`-`idcliente`-`idconvenio` (ex.: `44236-49550-2262`) |
| Pedido | `chavepedido` = `nro pedido`-`idcliente`-`idconvenio` (ex.: `19-50732-2262`) |
| Cotação × distribuidor | `chavecotacao` + `iddistribuidor` |
| Cotação × item | `chavecotacao` + `iddistribuidor` + `idfabricante` (+ `cdprodutofabricante`) |
| Pedido × item | `chavepedido` + `cdprodutoinpart` |
| Hospital (Inpart) × GEAP | `idcliente` → `cdexterno` = `nrocontratado` (tabelas GEAP) |
| Distribuidor (Inpart) × GEAP | `iddistribuidor` → `geap_distribuidor_geap.iddistribuidor` (com `codigo` = nrocontratado) |
| Convênio | `idconvenio` = 2262 (GEAP Autogestão) |
| Beneficiário | `codigoassociado` (número da carteira) / `senhaconvenio` (autorização `senhaconvenio` GEAP) |

## Fluxo de negócio

1. Médico solicita OPME → **cotação** (`inpart_vw_geap_cotacao`) com
   modalidade Pré-cirúrgico/Reverso/Intra-operatório, vinculada a guia
   (`numeroguia`) e autorização (`senhaconvenio`).
2. Distribuidores participam (`cotacao_distribuidor`); itens negociados
   (`cotacao_item`/`cotacao_item_preco_medio`); ações registradas
   (`cotacao_historico`).
3. Vencedor → **pedido** (`inpart_vw_geap_pedido`), itens com quantidades
   enviada/recebida/utilizada/faturada (`pedido_item`) e histórico
   (`pedido_historico`).
4. Exportação para a GEAP via webservice (`integracao_exportacao` +
   `integracao_exportacao_log`, payload SOAP em `strenviado`).

## Relações

Mapa completo das junções entre estas tabelas (com chaves, cardinalidades
validadas e cuidados com JOINs) em `../../relações/inpart.md`.

## Observações

- Estruturas obtidas via `SELECT * LIMIT 2`; tipos não confirmados por
  `DESCRIBE` (valores monetários são `string`/`decimal` conforme a amostra).
- `database_pred` = `InpartSaude` em todas, exceto `inpart_vw_geap_item`
  (não possui a coluna).
- Datas aparecem em dois formatos: ISO com `T` (`2026-07-21T18:07:45`) e
  `YYYY-MM-DD HH:MM:SS.mmm`.
- `inpart_vw_geap_integracao_exportacao_log.strenviado` contém XML SOAP
  completo (materiais, NF) — coluna grande, evitar `SELECT *` em massa.
- `inpart_vw_geap_medico` tem linhas duplicadas (mesmo `idmedico` com
  atualizações) — deduplicar por `idmedico` + `dataultimaalteracao`.
- `inpart_vw_geap_item` e `inpart_vw_geap_distribuidor_geap` não possuem
  `dataultimaalteracao`/`dtcotacao` em toda a amostra — usar com cautela
  para séries temporais.
