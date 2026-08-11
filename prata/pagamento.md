# pagamento

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Pagamentos de guias (TMS/SISGEAP) no nível de item: valores informado,
glosado, previsto, calculado, pago e participação, com quantidades e dados de
CID, profissional solicitante e atendimento. Base para análise de pagamentos
efetivos e participação do beneficiário.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | numero_guia_geap | decimal(12,0) | Número da guia GEAP |
| 2 | numero_guia_prestador | string | Número da guia do prestador |
| 3 | numero_guia_tms | double | Número da guia no TMS |
| 4 | numero_remessa | decimal(38,18) | Número da remessa |
| 5 | numero_agendamento_despesa | varchar | Número do agendamento de despesa |
| 6 | numero_pagamento | double | Número do pagamento |
| 7 | numero_lote | bigint | Número do lote |
| 8 | numero_tipo_guia | double | Tipo de guia (código) |
| 9 | nome_tipo_guia | string | Tipo de guia (Outros...) |
| 10 | numero_folha | int | Número da folha |
| 11 | numero_item | double | Número do item |
| 12 | identificacao_interna_item | decimal(38,18) | Identificação interna do item |
| 13 | numero_prestador | int | Código do prestador |
| 14 | numero_servico | varchar | Código do serviço |
| 15 | numero_beneficiario | decimal(16,0) | Número do beneficiário (carteira) |
| 16 | data_emissao_guia | timestamp | Data de emissão da guia |
| 17 | data_entrada_tms | timestamp | Data de entrada no TMS |
| 18 | data_importacao | timestamp | Data de importação |
| 19 | data_entrada_guia_geap | varchar | Data de entrada da guia no GEAP |
| 20 | data_reconhecimento_contabil | timestamp | Data do reconhecimento contábil |
| 21 | data_pagamento | timestamp | Data do pagamento |
| 22 | data_atualizacao | timestamp | Data de atualização |
| 23 | valor_informado_prestador | decimal(19,4) | Valor informado pelo prestador |
| 24 | valor_glosado | decimal(20,4) | Valor glosado |
| 25 | valor_previsto | decimal(19,4) | Valor previsto |
| 26 | valor_calculado | decimal(19,4) | Valor calculado |
| 27 | valor_pago | decimal(19,4) | Valor pago |
| 28 | valor_participacao | decimal(19,4) | Participação (coparticipação) |
| 29 | quantidade_servicos_solicitados | decimal | Qtd de serviços solicitados |
| 30 | quantidade_servicos_glosados | decimal | Qtd de serviços glosados |
| 31 | quantidade_servicos_previstos | decimal | Qtd de serviços previstos |
| 32 | quantidade_servicos_pago | decimal | Qtd de serviços pagos |
| 33 | cid_principal | string | CID principal |
| 34 | cid_2 | string | CID secundário |
| 35 | cid_3 | string | CID terciário |
| 36 | cid_obito | string | CID de óbito |
| 37 | numero_declaracao_obito | string | Número da declaração de óbito |
| 38 | numero_profissional_solicitante | varchar | Registro do profissional solicitante |
| 39 | nome_profissional_solicitante | string | Nome do profissional solicitante |
| 40 | conselho_profissional_solicitante | string | Conselho do profissional |
| 41 | cbo_solicitante | string | CBO do solicitante |
| 42 | cbo_executante | string | CBO do executante |
| 43 | carater_atendimento | string | Caráter do atendimento |
| 44 | tipo_atendimento | double | Tipo de atendimento |
| 45 | origem | string | Origem (SISGEAP) |

## Amostra de dados (2 linhas)

| numero_guia_geap | numero_lote | nome_tipo_guia | valor_informado_prestador | valor_pago | quantidade_servicos_pago | origem |
|---|---|---|---|---|---|---|
| 4513829133 | 19246552 | Outros | 4790.0000 | 4790.0000 | 2.0000 | SISGEAP |
| 4513917507 | 21824711 | Outros | 2695.0000 | 2695.0000 | 1.0000 | SISGEAP |

## Observações

- Estrutura obtida via `SELECT * LIMIT 2` (DESCRIBE não executado).
- Tabela grande (scan ~1.6 GB na amostra) — sempre filtrar por data.
- `valor_participacao` = coparticipação descontada do beneficiário.
- `numero_beneficiario` é a carteira; join com beneficiário via nroinscricao
  não direto — usar prefixo/dígitos da carteira.

## Consultas de referência

```sql
-- Pagamentos por mês
SELECT date_format(data_pagamento, '%Y-%m') AS mes, SUM(valor_pago) AS total
FROM prata.pagamento
WHERE data_pagamento >= TIMESTAMP '2026-01-01'
GROUP BY 1
ORDER BY 1;

-- Participação (coparticipação) mensal
SELECT date_format(data_pagamento, '%Y-%m') AS mes,
       SUM(valor_participacao) AS total_participacao
FROM prata.pagamento
WHERE data_pagamento >= TIMESTAMP '2026-01-01'
GROUP BY 1
ORDER BY 1;
```
