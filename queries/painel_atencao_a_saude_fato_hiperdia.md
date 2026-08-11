# Query: DWGEAP/GEPROM — FATO_HIPERDIA (extração SQL Server)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\FATO_HIPERDIA.sql`
> Uso: script **T-SQL (SQL Server)** de extração do fato de **Hiperdia** do DW GEAP
> (schema `GEPROM`): itens de guias **quitadas** (`GUIA_QUITADA`) com os 11 serviços
> do programa Hiperdia, a partir de 2017-01-01 — a fonte do fato que alimenta o
> painel de atenção à saúde.

> **Atenção: este arquivo NÃO é Athena/Presto** — é T-SQL (SQL Server), executado
> nos bancos `GUIA_QUITADA.DBO.*` do DW.

---

## 1. Objetivo

Extrair as linhas de fato do programa Hiperdia: para cada item de guia quitada
(`FT003_ITEM`) com serviço de Hiperdia, trazer as chaves do modelo (UA, cliente,
contratado, serviço, GSP) e as medidas (valor da guia, valor do item, quantidade),
com data de atendimento e de quitação. Permite responder:

- "Quanto foi pago de Hiperdia por mês/contratado/UF?"
- "Quantos itens e qual o valor médio por serviço de Hiperdia?"
- "Quais guias de Hiperdia foram quitadas desde 2017?"

---

## 2. Fluxo geral

```
FT003_ITEM (item de guia quitada)
  INNER JOIN FT001_GUIA   (NROGSP)
  INNER JOIN D024_CONTRATADO (NROCONTRATADO)
  INNER JOIN D030_CLIENTE  (NROINSCRICAO + SEQCLIENTE)
  INNER JOIN SS13_UNIDADE_ADMINISTRATIVA (NROUA)
  INNER JOIN PS01_SERVICO  (NROSERVICO)
  LEFT  JOIN D034_OBS_CLIENTE (NROOBS)  ← join morto (nada selecionado)

WHERE FT003_ITEM.NROSERVICO IN (11 códigos Hiperdia)
  AND FT003_ITEM.DTAATENDIMENTO >= '2017-01-01'

→ FATO_HIPERDIA (11 colunas)
```

---

## 3. Tabelas envolvidas

| Tabela (SQL Server) | Papel na query | Volume real |
|---|---|---|
| `GUIA_QUITADA.DBO.FT003_ITEM` | Itens das guias quitadas (medidas: `VLRCALCULADO`, `QTDSERVICO`, `DTAATENDIMENTO`) | — |
| `GUIA_QUITADA.DBO.FT001_GUIA` | Guia quitada: `NROGSP`, `NROCONTRATADO`, `NROINSCRICAO`, `SEQCLIENTE`, `NROUA`, `VLRCALCULADO`, `DTAQUITADA` | — |
| `CADASTRO_CONTRATADO.DBO.D024_CONTRATADO` | Cadastro do contratado (`NROCONTRATADO`) | — |
| `CADASTRO_CLIENTE.DBO.D030_CLIENTE` | Cadastro do cliente (`NROINSCRICAO`+`SEQCLIENTE`) | — |
| `DBSECURITY.DBO.SS13_UNIDADE_ADMINISTRATIVA` | Unidade administrativa (`NROUA`) | — |
| `PLANO_SAUDE.DBO.PS01_SERVICO` | Catálogo do serviço (`NROSERVICO`) | — |
| `PLANO_SAUDE.DBO.D034_OBS_CLIENTE` | Observações do cliente (`NROOBS`) — **join morto**, nada selecionado | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Item → guia | `FT001_GUIA.NROGSP = FT003_ITEM.NROGSP` |
| Guia → contratado | `D024_CONTRATADO.NROCONTRATADO = FT001_GUIA.NROCONTRATADO` |
| Guia → cliente | `D030_CLIENTE.NROINSCRICAO = FT001_GUIA.NROINSCRICAO` e `SEQCLIENTE` |
| Guia → UA | `SS13_UNIDADE_ADMINISTRATIVA.NROUA = FT001_GUIA.NROUA` |
| Item → serviço | `PS01_SERVICO.NROSERVICO = FT003_ITEM.NROSERVICO` |
| Cliente → obs | `D034_OBS_CLIENTE.NROOBS = D030_CLIENTE.NROOBS` (não usado) |

---

## 5. Detalhamento

- Um único `SELECT` com 6 INNER JOINs (guia, contratado, cliente, UA, serviço) e
  1 LEFT JOIN (observações — **sem coluna selecionada, não influencia o resultado**).
- Filtro de serviços no item (`FT003_ITEM.NROSERVICO IN (...)`), não na guia.
- Janela temporal fixa: `FT003_ITEM.DTAATENDIMENTO >= '2017-01-01'` (sem limite
  superior — diferente do FATO_AUXILIO_FINANCEIRO, que usa `GETDATE()`).
- Medidas: `VLRGUIA = FT001_GUIA.VLRCALCULADO`, `VLRITEM = FT003_ITEM.VLRCALCULADO`,
  `QTDSERVICO`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `FT003_ITEM.NROSERVICO IN (11 códigos)` | WHERE | **hardcoded** — serviços Hiperdia: `97850012, 97850322, 97850330, 97850446, 97960179, 97960187, 98920006, 98920014, 98920022, 98920030, 97060046` |
| `FT003_ITEM.DTAATENDIMENTO >= '2017-01-01'` | WHERE | **hardcoded** — janela aberta (sem data final) |

---

## 7. Regras de negócio

- **VLRGUIA vs VLRITEM**: `VLRGUIA` se repete em cada item da mesma guia; somar
  `VLRITEM`/`QTDSERVICO` para totais por item.
- **Somente guias quitadas**: a origem `GUIA_QUITADA` restringe a guias pagas;
  `DTAQUITADA` registra a quitação.
- **Janela aberta**: sem `GETDATE()` — traz todo o histórico desde 2017; o fato
  precisa ser reprocessado para capturar dados novos.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NROUA` | Unidade administrativa |
| `NROINSCRICAO`, `SEQCLIENTE` | Chaves do cliente (beneficiário) |
| `NROCONTRATADO` | Contratado/prestador |
| `NROSERVICO` | Serviço (Hiperdia) |
| `NROGSP` | Guia de solicitação de pagamento |
| `DTAATENDIMENTO`, `DTAQUITADA` | Data de atendimento e de quitação |
| `VLRGUIA` | Valor calculado da guia (`FT001_GUIA.VLRCALCULADO`) |
| `VLRITEM` | Valor calculado do item (`FT003_ITEM.VLRCALCULADO`) |
| `QTDSERVICO` | Quantidade do item |

---

## 9. Cuidados e limitações

1. **Não é Athena** — T-SQL; executar no SQL Server do DW (ou portar para Presto).
2. **Join morto `D034_OBS_CLIENTE`** — sem colunas selecionadas; pode ser removido.
3. **Lista de 11 serviços hardcoded** — novos serviços de Hiperdia exigem atualização
   manual (idem nas dimensões do painel, que usam os mesmos códigos).
4. **`VLRGUIA` repetido por item** — somar `VLRITEM`, não `VLRGUIA`, para totais por item.
5. **Sem limite superior de data** (`>= '2017-01-01'`) — execução varre o histórico
   completo de guias quitadas; em reexecuções, considerar janela incremental.
6. **Sem dados de beneficiário** (nome, cidade, plano) — apenas chaves + medidas;
   enriquecer via dimensões.

---

## 10. Como usar numa demanda

1. Rode no SQL Server do DW (bancos `GUIA_QUITADA`, `CADASTRO_CONTRATADO`, etc.) e
   carregue o resultado no `GEPROM.FATO_HIPERDIA`.
2. Para limitar a janela: acrescente `AND FT003_ITEM.DTAATENDIMENTO <= '<data>'`.
3. Para revisar a cobertura: compare com o `faturamento_consolidado` no Athena
   (mesma lista de serviços) — conferindo a diferença de nomenclatura de colunas.
4. Leia o resultado: some `VLRITEM` por `NROSERVICO`/período; cruze com as dimensões
   do painel (`SKSERVICO`, `SK_BENEFICIARIO`).

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_dwgeap_geprom_fato_auxilio_financeiro.md` —
  mesmo padrão de extração T-SQL (Auxílio Financeiro)
- `queries\painel_atencao_a_saude_dimensao_servicos_programas_assistenciais.md` —
  dimensão de serviços (lista Hiperdia equivalente)
- `queries\painel_atencao_a_saude_dimensao_beneficiarios_programas.md` —
  dimensão de beneficiários do mesmo painel
- `prata\faturamento_consolidado.md` — equivalente Athena para validação
- `prata\guia.md` — contexto de guias (`NroGsp`, valores calculados)
