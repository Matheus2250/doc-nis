# contas

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Contas médicas (guias) recebidas dos prestadores, no nível de **item de conta**:
traz o número da guia, remessa, lote, tipo de guia, item, prestador, serviço,
beneficiário e os valores informado/glosado/previsto/participação, além de
quantidades solicitadas/glosadas/previstas, CIDs e dados do profissional
solicitante. É a base para análise de glosas, honorários e contas a pagar.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | numero_guia_geap | decimal(12,0) | Número da guia GEAP (coluna 1, não retornada pelo DESCRIBE) |
| 2 | numero_guia_prestador | varchar | Número da guia informado pelo prestador |
| 3 | numero_guia_tms | double | Número da guia no TopSaúde |
| 4 | numero_remessa | double | Número da remessa |
| 5 | numero_agendamento_despesa | varchar | Número do agendamento da despesa |
| 6 | numero_lote | integer | Número do lote |
| 7 | numero_tipo_guia | double | Código do tipo de guia |
| 8 | nome_tipo_guia | varchar | Nome do tipo de guia (ex.: Outros) |
| 9 | numero_folha | integer | Número da folha |
| 10 | numero_item | double | Número do item da conta |
| 11 | identificacao_interna_item | decimal(38,18) | Identificação interna do item |
| 12 | numero_prestador | integer | Código do prestador |
| 13 | numero_servico | varchar | Código do serviço/procedimento |
| 14 | numero_beneficiario | varchar | Número da carteira do beneficiário |
| 15 | data_emissao_guia | timestamp(3) | Data de emissão da guia |
| 16 | data_entrada_tms | timestamp(3) | Data de entrada no TopSaúde |
| 17 | data_importacao | timestamp(3) | Data de importação |
| 18 | data_entrada_guia_geap | timestamp(3) | Data de entrada da guia na GEAP |
| 19 | data_atualizacao | date | Data da última atualização |
| 20 | valor_informado_prestador | decimal(19,4) | Valor total informado pelo prestador |
| 21 | valor_glosado | decimal(20,4) | Valor glosado |
| 22 | valor_previsto | decimal(21,4) | Valor previsto (aprovado) |
| 23 | valor_participacao | decimal(19,4) | Valor de participação (coparticipação) |
| 24 | quantidade_servicos_solicitados | decimal(12,4) | Quantidade de serviços solicitados |
| 25 | quantidade_servicos_glosados | decimal(15,4) | Quantidade de serviços glosados |
| 26 | quantidade_servicos_previstos | decimal(14,4) | Quantidade de serviços previstos |
| 27 | cid_principal | varchar | CID principal |
| 28 | cid_2 | varchar | CID secundária |
| 29 | cid_3 | varchar | CID terciária |
| 30 | cid_obito | varchar | CID de óbito |
| 31 | numero_declaracao_obito | varchar | Número da declaração de óbito |
| 32 | numero_profissional_solicitante | varchar | Registro do profissional solicitante |
| 33 | nome_profissional_solicitante | varchar | Nome do profissional solicitante |
| 34 | conselho_profissional_solicitante | varchar | Conselho profissional |
| 35 | cbo_solicitante | varchar | CBO do solicitante |
| 36 | cbo_executante | varchar | CBO do executante |
| 37 | carater_atendimento | varchar | Caráter do atendimento |
| 38 | tipo_atendimento | double | Código do tipo de atendimento |
| 39 | origem | varchar(7) | Sistema de origem ('SISGEAP') |

## Amostra de dados (2 linhas)

| numero_guia_geap | numero_lote | numero_tipo_guia | numero_prestador | numero_servico | valor_informado_prestador | valor_glosado | valor_previsto | origem |
|---|---|---|---|---|---|---|---|---|
| 4513829133 | 19246552 | 9.0 | 23026456 | 1200050645 | 4790.0000 | 0.0000 | 4790.0000 | SISGEAP |
| 4513917507 | 21824711 | 9.0 | 23027177 | 70182060 | 2695.0000 | 0.0000 | 2695.0000 | SISGEAP |

## Observações

- `numero_guia_geap` é o identificador principal (não retornado pelo DESCRIBE,
  mas presente nos dados).
- Uma guia pode ter vários itens (`numero_item`) — agregar por guia quando
  necessário.
- `valor_previsto` = valor aprovado após análise; `valor_glosado` = valor não
  aprovado. Relação típica: informado = previsto + glosado (validar em análises).
- Tabela grande — filtrar por data/guia sempre que possível (a amostra escaneou
  ~1,25 GB).

## Consultas de referência

```sql
-- Resumo de glosa por prestador (mês)
SELECT numero_prestador,
       SUM(valor_informado_prestador) AS total_informado,
       SUM(valor_glosado) AS total_glosado,
       ROUND(SUM(valor_glosado) / NULLIF(SUM(valor_informado_prestador), 0) * 100, 2) AS pct_glosa
FROM prata.contas
WHERE data_atualizacao >= DATE '2026-07-01'
GROUP BY numero_prestador
HAVING SUM(valor_informado_prestador) > 0
ORDER BY total_glosado DESC
LIMIT 20;

-- Itens de uma guia
SELECT numero_item, numero_servico, valor_informado_prestador, valor_glosado, cid_principal
FROM prata.contas
WHERE numero_guia_geap = '4513829133';
```
