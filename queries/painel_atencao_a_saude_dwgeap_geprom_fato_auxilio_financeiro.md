# Query: DWGEAP/GEPROM — FATO_AUXILIO_FINANCEIRO (extração SQL Server)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\DWGEAP.GEPROM.FATO_AUXILIO_FINANCEIRO.sql`
> Uso: script **T-SQL (SQL Server)** de extração do fato de **auxílio financeiro** do
> DW GEAP (schema `GEPROM`): itens de guias **quitadas** (`GUIA_QUITADA`) cujos
> serviços estejam na lista de auxílio financeiro (65 códigos), desde 2017-01-01 —
> a fonte do fato que alimenta o painel de atenção à saúde.

> **Atenção: este arquivo NÃO é Athena/Presto** — é T-SQL (variáveis `DECLARE/@SET`,
> `GETDATE()`), executado no SQL Server do DW (`GUIA_QUITADA.DBO.*`).

---

## 1. Objetivo

Extrair as linhas de fato de auxílio financeiro: para cada item de guia quitada
(`FT003_ITEM`) com serviço de auxílio financeiro, trazer as chaves do modelo
(UA, cliente, contratado, serviço, GSP) e as medidas (valor da guia, valor do item,
quantidade), com a data de atendimento e de quitação. Permite responder:

- "Quanto foi pago de auxílio financeiro por mês/contratado/UF?"
- "Quantos itens e qual o valor médio por serviço de auxílio?"
- "Quais guias de auxílio financeiro foram quitadas no período?"

---

## 2. Fluxo geral

```
DECLARE @DATA_INICIO DATE = '2017-01-01'   (parâmetro da extração)

FT003_ITEM (item de guia quitada)
  INNER JOIN FT001_GUIA   (NROGSP)
  INNER JOIN D024_CONTRATADO (NROCONTRATADO)
  INNER JOIN D030_CLIENTE  (NROINSCRICAO + SEQCLIENTE)
  INNER JOIN SS13_UNIDADE_ADMINISTRATIVA (NROUA)
  INNER JOIN PS01_SERVICO  (NROSERVICO)
  LEFT  JOIN D034_OBS_CLIENTE (NROOBS)  ← join morto (nada selecionado)

WHERE FT003_ITEM.NROSERVICO IN (65 códigos de auxílio financeiro)
  AND FT003_ITEM.DTAATENDIMENTO BETWEEN @DATA_INICIO AND GETDATE()

→ FATO_AUXILIO_FINANCEIRO (11 colunas)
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
- Janela temporal: `DTAATENDIMENTO BETWEEN @DATA_INICIO AND GETDATE()` — do parâmetro
  até a **data corrente** de execução.
- Medidas: `VLRGUIA = FT001_GUIA.VLRCALCULADO` (valor da guia inteira),
  `VLRITEM = FT003_ITEM.VLRCALCULADO` (valor do item), `QTDSERVICO`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `@DATA_INICIO = '2017-01-01'` | `DECLARE`/`SET` | **parâmetro editável** — início da janela |
| `FT003_ITEM.NROSERVICO IN (65 códigos)` | WHERE | **hardcoded** — lista de serviços de auxílio financeiro (ex.: `97060046`, `97030201`…`97030457`, `97100030`, `97910163`, `97960098`, códigos `9xxxxxxx`) |
| `FT003_ITEM.DTAATENDIMENTO BETWEEN @DATA_INICIO AND GETDATE()` | WHERE | janela até a data de execução (incremental) |

---

## 7. Regras de negócio

- **VLRGUIA vs VLRITEM**: a guia pode ter vários itens — `VLRGUIA` se repete em cada
  item; somar `VLRITEM`/`QTDSERVICO` para valores por item.
- **Somente guias quitadas**: a origem `GUIA_QUITADA` já restringe a guias pagas;
  `DTAQUITADA` registra quando.
- **Janela incremental**: `GETDATE()` faz a extração sempre até hoje — reprocessamento
  depende da janela do DW.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroUa` | Unidade administrativa |
| `NROINSCRICAO`, `SEQCLIENTE` | Chaves do cliente (beneficiário) |
| `NROCONTRATADO` | Contratado/prestador |
| `NROSERVICO` | Serviço (auxílio financeiro) |
| `NROGSP` | Guia de solicitação de pagamento |
| `DTAATENDIMENTO`, `DTAQUITADA` | Data de atendimento e de quitação |
| `VLRGUIA` | Valor calculado da guia (`FT001_GUIA.VLRCALCULADO`) |
| `VLRITEM` | Valor calculado do item (`FT003_ITEM.VLRCALCULADO`) |
| `QTDSERVICO` | Quantidade do item |

---

## 9. Cuidados e limitações

1. **Não é Athena** — T-SQL; executar no SQL Server do DW (ou portar para Presto com
   `CAST`/`CURRENT_DATE` no lugar de `GETDATE()`).
2. **Join morto `D034_OBS_CLIENTE`** — sem colunas selecionadas; pode ser removido.
3. **Lista de 65 serviços hardcoded** — novos códigos de auxílio financeiro exigem
   atualização manual da lista.
4. **`VLRGUIA` repetido por item** — cuidado ao somar: soma de `VLRGUIA` infla o
   total; usar `VLRITEM`.
5. **Sem dados de beneficiário** (nome, cidade, plano) — a extração é só de chaves +
   medidas; enriquecer via dimensões do DW.
6. **`GETDATE()`** — resultado muda a cada execução; materializar o fato com data de
   carga para consistência.

---

## 10. Como usar numa demanda

1. Rode no SQL Server do DW (bancos `GUIA_QUITADA`, `CADASTRO_CONTRATADO`, etc.) e
   carregue o resultado no `GEPROM.FATO_AUXILIO_FINANCEIRO`.
2. Para mudar a janela: edite `@DATA_INICIO` (hoje `'2017-01-01'`).
3. Para revisar a cobertura: compare com o `faturamento_consolidado` no Athena
   (mesma lista de serviços, `NroTpoGsp`/`vlrcalculado`), cuidando da diferença de
   nomes (`Dtaatendimento` vs `dtaatendimento`).
4. Leia o resultado: some `VLRITEM` por `NROSERVICO`/mês; acompanhe `DTAQUITADA`
   para medir tempo guia→quitação.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_fato_hiperdia.md` — mesmo padrão de extração T-SQL (Hiperdia)
- `prata\faturamento_consolidado.md` — equivalente Athena para cruzamento/validação
- `prata\guia.md` — contexto de guias (`NroGsp`, valores calculados)
- `bronze\geap_d024_contratado.md` — cadastro do contratado (nome/UF para enriquecer)
