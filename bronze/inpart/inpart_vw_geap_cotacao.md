# inpart_vw_geap_cotacao

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Cabeçalho das cotações de OPME: solicitação de materiais para cirurgia, com
beneficiário (`codigoassociado` = carteira, `senhaconvenio` = autorização
GEAP), médico solicitante (`idmedico`), procedimentos e CID-10, modalidade
(Pré-cirúrgico, Reverso, Intra-operatório), tipo (Manual/Automática) e status
(Aberta, Sem Continuidade, Finalizada...). Chave: `chavecotacao`.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | chavecotacao | string | Chave = `numerocotacao`-`idcliente`-`idconvenio` |
| 2 | idcliente | int | Id do hospital cliente no Inpart (FK `inpart_vw_geap_hospital`) |
| 3 | convenio | string | Nome do convênio (GEAP AUTOGESTAO EM SAUDE) |
| 4 | numeroguia | string | Número da guia de origem |
| 5 | codigoassociado | string | Número da carteira do beneficiário |
| 6 | senhaconvenio | string | Senha/autorização GEAP (ex.: `11526445-1`) |
| 7 | datacirurgia | string | Data da cirurgia (ISO com T) |
| 8 | datacotacao | string | Data da cotação (ISO com T) |
| 9 | idmedico | int | Id do médico solicitante (FK `inpart_vw_geap_medico`) |
| 10 | procedimentos | string | Descrição dos procedimentos solicitados |
| 11 | cid_10 | string | Diagnóstico CID-10 |
| 12 | liminar | string | Indica liminar judicial (Não/Sim) |
| 13 | nip | string | Indica NIP (Não/Sim) |
| 14 | tipocirurgia | string | Eletiva/Urgência |
| 15 | departamento | string | Departamento |
| 16 | numerocotacao | int | Número sequencial da cotação |
| 17 | paciente | string | Nome do paciente |
| 18 | tipo | string | Manual/Automática |
| 19 | status | string | Status da cotação (Aberta, Sem Continuidade...) |
| 20 | idconvenio | int | Id do convênio (2262 = GEAP) |
| 21 | dtpedidomedico | string | Data do pedido médico |
| 22 | codreserva | string | Código de reserva |
| 23 | equipe | string | Equipe cirúrgica |
| 24 | especialidade | string | Especialidade |
| 25 | escolhidos | integer | Flag itens escolhidos |
| 26 | pllines | string | Quantidade de linhas de tabela de preço |
| 27 | prazodiferenciado | string | Prazo diferenciado (Não/Sim) |
| 28 | divtecnica | string | Divergência técnica (Não/Sim) |
| 29 | pacienteinternado | string | Paciente internado (Não/Sim) |
| 30 | modalidadecotacao | string | Pré-cirúrgico/Intra-operatório/Reverso |
| 31 | submodalidadecotacao | string | Submodalidade (ex.: Reverso) |
| 32 | geapresolve | string | Flag GEAP resolve |
| 33 | os | string | Flag ordem de serviço |
| 34 | buco | string | Flag buco (cirurgia bucomaxilofacial) |
| 35 | dtcotacao | timestamp(3) | Data da cotação (`YYYY-MM-DD HH:MM:SS.mmm`) |
| 36 | dataultimaalteracao | timestamp(3) | Última alteração |
| 37 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| chavecotacao | numerocotacao | idcliente | codigoassociado | senhaconvenio | idmedico | status | modalidadecotacao |
|---|---|---|---|---|---|---|---|
| 44236-49550-2262 | 44236 | 49550 | 1101013626840094 | 11526445-1 | 135066679 | Aberta | Pré-cirúrgico |
| 15810-49550-2262 | 15810 | 49550 | 701013952630063 | 9503508-1 | 135058297 | Sem Continuidade | Pré-cirúrgico |

## Observações

- Junção com itens: `inpart_vw_geap_cotacao_item` por `chavecotacao`
  (+ `iddistribuidor`).
- Junção com pedidos: `inpart_vw_geap_pedido` por `chavecotacao`.
- `codigoassociado` corresponde à carteira GEAP (`nrocartao`/`nvcarteira`).
- Uma cotação pode ter múltiplas linhas (uma por distribuidor/item).

## Consultas de referência

```sql
-- Cotações abertas com beneficiário e autorização
SELECT chavecotacao, numerocotacao, codigoassociado, senhaconvenio,
       paciente, procedimentos, status
FROM bronze.inpart_vw_geap_cotacao
WHERE status = 'Aberta'
ORDER BY dtcotacao DESC;
```
