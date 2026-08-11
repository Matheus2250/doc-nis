# Query: Faturamento Básico por NIS (Extrato Simplificado)

> Arquivo: `queries\Query's\AWS - Faturamento NIS básica.txt`
> Uso: extrair o **extrato simplificado** dos itens faturados de um beneficiário
> (`nroinscricao`) em um contratado, mês a mês — para conferência pontual de despesas.

---

## 1. Objetivo

Consulta leve de reconhecimento: lista as despesas faturadas de **um beneficiário
específico** (inscrição `1299568`) no contratado `23021071`, a partir de 01/01/2025,
com os principais identificadores e valores (informado, calculado, glosa, participação).
Não classifica nem agrega — é a "NIS básica" (nível de item).

Permite responder: "o que esse beneficiário consumiu e quanto custou?", "existe glosa ou
participação?", "em quais meses e prestadores".

---

## 2. Fluxo geral (estágios)

```
prata.faturamento_consolidado (F)
   LEFT JOIN bronze.geap_d030_cliente (nroinscricao + seqcliente)   ← join morto
WHERE nrocontratado = 23021071
  AND F.nroinscricao = 1299568
  AND dtaatendimento BETWEEN 2025-01-01 AND current_date
ORDER BY anoatendimento, mesatendimento
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Driver: itens faturados do beneficiário | — |
| `geap_d030_cliente` | bronze | Cadastro do cliente; **join morto** (nenhuma coluna usada) | — |

---

## 4. Chaves de junção

| Relação | Chave |
|---|---|
| Faturamento × cliente | `F.nroinscricao = D030.Nroinscricao AND F.SeqCliente = D030.SeqCliente` (não usada) |

---

## 5. Detalhamento (estágios)

- **SELECT DISTINCT**: 26 colunas diretas de `F` (sem derivações além de
  `year(dtaatendimento)`/`month(dtaatendimento)`).
- **LEFT JOIN `D030`**: join de enriquecimento que **não é usado** — nenhuma coluna de
  `geap_d030_cliente` entra no SELECT nem no WHERE (não filtra nada).
- **ORDER BY**: `anoatendimento, mesatendimento` (cronológico).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nrocontratado = 23021071` | WHERE | hardcoded — prestador |
| `F.nroinscricao = 1299568` | WHERE | hardcoded — beneficiário |
| `date(F.dtaatendimento) BETWEEN date '2025-01-01' AND current_date` | WHERE | hardcoded — janela até hoje |
| `nroservico = 90537939` | comentado | filtrar por procedimento específico |
| `ufprestador = 'DF'` | comentado | filtrar por UF do prestador |

---

## 7. Regras de negócio

- **`anoatendimento`/`mesatendimento`**: derivados de `dtaatendimento` via
  `YEAR`/`MONTH` (sem janela AAAAMM como em outras queries).
- **`DISTINCT`**: elimina linhas duplicadas idênticas (não agrega valores).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nrogsp` | GSP do item |
| `anoatendimento`, `mesatendimento` | Ano e mês do atendimento |
| `nroservico`, `nmeservico` | Código e nome do procedimento |
| `nrotpogsp` | Tipo da GSP |
| `qtdpaga`, `vlrtotalinformadoprestador`, `vlrcalculado`, `vlrglosa`, `vlrparticipacao` | Quantidade e valores (informado/calculado/glosa/participação) |
| `nroinscricao`, `seqcliente`, `idcliente`, `faixaetaria`, `idade`, `nmecliente` | Beneficiário |
| `nrocontratado`, `nmecontratado`, `sglconveniada`, `ufprestador`, `cidadeprestador`, `nmefantasia` | Prestador/conveniada |
| `autorizacao`, `carateratendimento_reg` | Autorização e caráter (registro) |

---

## 9. Cuidados e limitações

1. **Beneficiário e contratado hardcoded** (`1299568` / `23021071`) — trocar para a
   demanda (2 ocorrências).
2. **Join `D030` morto**: não influencia resultado; remover se não for evoluir a query.
3. **Sem `vlrtotalinformadoprestador` agregado**: valores por item; totalizar fora da query.
4. **Janela curta**: 2025-01-01 → hoje; para histórico maior, ajustar o `BETWEEN`.
5. **`carateratendimento_reg`** pode estar NULL se o registro não preencheu; a query não
   faz coalesce com `carateratendimento_fat` (ao contrário de `AWS - Faturamento`).

---

## 10. Como usar numa demanda

1. Substitua `nroinscricao` e `nrocontratado` pelos da demanda.
2. Descomente `nroservico = ...` e/ou `ufprestador = 'DF'` se o recorte for por
   procedimento/UF.
3. Para totalizar: agregue `SUM(vlrcalculado)`, `SUM(vlrglosa)` por `anoatendimento/mes`
   fora da query.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica das colunas de valores
- `relações\despesa.md` — junções de faturamento (beneficiário × guia)
- `prata\beneficiario.md` — cadastro do beneficiário (contexto da `nroinscricao`)
- `queries\aws_faturamento.md` — versão completa com classificação de eventos
