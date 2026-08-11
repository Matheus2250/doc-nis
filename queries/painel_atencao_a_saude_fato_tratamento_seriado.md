# Query: Fato Tratamento Seriado (Painel Atenção à Saúde)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\FATO_TRATAMENTO_SERIADO.sql`
> Uso: montar a **fato de guias de tratamento seriado** do Painel Atenção à
> Saúde: guias quitadas cujos procedimentos pertencem à lista de serviços de
> tratamento seriado (16 códigos).

---

## 1. Objetivo

Mesmo esqueleto do `FATO_PGC`: cruza itens de guias quitadas (`FT003_ITEM`) com o
cabeçalho da guia (`FT001_GUIA`) e as dimensões de contratado, cliente, UA e
serviço, filtrando pelos códigos de **tratamento seriado** (16 serviços na faixa
9787xxxx/9782xxxx/9792xxxx/9793xxxx).

O resultado permite responder, por exemplo:
- "Quanto foi pago em tratamentos seriados (ex.: hemodiálise, quimioterapia)
  por contratado e por serviço?"
- "Quantas sessões (soma de `QTDSERVICO`) foram realizadas por beneficiário?"
- "Qual a diferença entre valor da guia e valor dos itens de sessão?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (T-SQL, 1 SELECT com joins — idêntico ao FATO_PGC):

```
FT003_ITEM (GUIA_QUITADA) ── item (NROSERVICO, VLRCALCULADO, QTDSERVICO)
   │ INNER JOIN FT001_GUIA (GUIA_QUITADA)     ON NROGSP
   │ INNER JOIN D024_CONTRATADO               ON NROCONTRATADO
   │ INNER JOIN D030_CLIENTE                  ON NROINSCRICAO + SEQCLIENTE
   │ INNER JOIN SS13_UNIDADE_ADMINISTRATIVA   ON NROUA
   │ INNER JOIN PS01_SERVICO                  ON NROSERVICO (item)
   └ LEFT JOIN D034_OBS_CLIENTE               ON NROOBS (join morto)

WHERE NROSERVICO IN (16 códigos tratamento seriado)
  AND DTAATENDIMENTO >= '2017-01-01'
  AND VLRCALCULADO > 0
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `FT003_ITEM` | GUIA_QUITADA | Itens das guias quitadas (procedimento, valor, quantidade) | — |
| `FT001_GUIA` | GUIA_QUITADA | Cabeçalho da guia quitada (GSP, contratado, cliente, UA, valor da guia) | — |
| `D024_CONTRATADO` | CADASTRO_CONTRATADO | Dimensão de prestador/contratado | — |
| `D030_CLIENTE` | CADASTRO_CLIENTE | Dimensão de cliente (beneficiário) | — |
| `SS13_UNIDADE_ADMINISTRATIVA` | DBSECURITY | Dimensão de Unidade Administrativa (UA) | — |
| `PS01_SERVICO` | PLANO_SAUDE | Catálogo de serviços | — |
| `D034_OBS_CLIENTE` | PLANO_SAUDE | Observações do cliente — **join morto** (nenhuma coluna selecionada) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Item × guia | `FT001_GUIA.NROGSP = FT003_ITEM.NROGSP` |
| Guia × contratado | `D024_CONTRATADO.NROCONTRATADO = FT001_GUIA.NROCONTRATADO` |
| Guia × cliente | `D030_CLIENTE.NROINSCRICAO = FT001_GUIA.NROINSCRICAO` **e** `D030_CLIENTE.SEQCLIENTE = FT001_GUIA.SEQCLIENTE` |
| Guia × UA | `SS13_UNIDADE_ADMINISTRATIVA.NROUA = FT001_GUIA.NROUA` |
| Item × serviço | `PS01_SERVICO.NROSERVICO = FT003_ITEM.NROSERVICO` |
| Cliente × obs (morto) | `D034_OBS_CLIENTE.NROOBS = D030_CLIENTE.NROOBS` |

---

## 5. Detalhamento

### SELECT final (única etapa)
- Junções INNER em cadeia a partir do item; dimensões resolvidas para todas as
  linhas (item sem contratado/cliente/UA/serviço cadastrado é descartado).
- `D034_OBS_CLIENTE` é LEFT JOIN sem coluna no SELECT — **join morto**.
- Sem agregação: uma linha por item de guia; `VLRGUIA` se repete em cada item
  da mesma GSP.
- Filtro da lista de serviços no nível de **item**.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `FT003_ITEM.NROSERVICO IN (16 códigos)` | WHERE | **hardcoded** — lista de tratamento seriado (97870803 ... 97930180); idêntica à da query prata `Guias Tratamento Seriado` |
| `FT003_ITEM.DTAATENDIMENTO >= '2017-01-01'` | WHERE | **hardcoded** — marco inicial (sem limite superior) |
| `FT003_ITEM.VLRCALCULADO > 0` | WHERE | exclui itens sem valor calculado |

---

## 7. Regras de negócio

- **Domínio tratamento seriado**: definido pela lista de 16 `NROSERVICO`
  (ex.: 97870803, 97870811 e 9792xxxxx/9793xxxxx = sessões seriadas).
  Códigos novos precisam ser acrescentados manualmente nas duas versões
  (T-SQL e prata).
- **Só guias quitadas**: origem `GUIA_QUITADA`; guias em `FATURAMENTO_OK` não
  entram.
- **Valores**: `VLRGUIA` (cabeçalho) × `VLRITEM` (linha), ambos de
  `VLRCALCULADO`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `DTAATENDIMENTO` | Data de atendimento do item |
| `NROSERVICO` | Procedimento do item |
| `NROUA` | Unidade Administrativa da guia |
| `NROCONTRATADO` | Prestador contratado |
| `NROINSCRICAO`, `SEQCLIENTE` | Identificação do beneficiário |
| `NROGSP` | Número da guia de solicitação de pagamento |
| `VLRGUIA` | Valor calculado total da guia |
| `VLRITEM` | Valor calculado do item |
| `DTAQUITADA` | Data de quitação da guia |
| `QTDSERVICO` | Quantidade de sessões/serviços do item |

---

## 9. Cuidados e limitações

1. **Só guias quitadas**: para incluir faturadas, usar `STG.GEPROM.GUIAS_ID`
   (base `FATURAMENTO_OK` + `QUITADA`) ou a versão prata.
2. **`VLRGUIA` repetido por item**: somar `VLRGUIA` sem `DISTINCT NROGSP`
   superestima o total; somar `VLRITEM` para o total de itens.
3. **Join morto D034**: LEFT JOIN sem efeito enquanto nenhuma coluna do
   `D034_OBS_CLIENTE` for selecionada.
4. **Sem teto de data**: varre todo o histórico ≥ 2017; adicionar limite
   superior quando a janela for curta.
5. **Lista hardcoded em duas queries**: manter `FATO_TRATAMENTO_SERIADO` e
   `Guias Tratamento Seriado` sincronizadas (a prata usa janela 2021+).
6. **Uma linha por item**: sessões repetidas do mesmo serviço na mesma guia
   aparecem como linhas separadas — chave natural GSP + item.

---

## 10. Como usar numa demanda

1. Ajuste a janela de tempo (a query parte de 2017-01-01, sem teto).
2. Agregue `SUM(VLRITEM)` e `SUM(QTDSERVICO)` por `NROCONTRATADO`/`NROUA`/
   `NROSERVICO` para totais do programa.
3. Para comparar com Athena, rode `Guias Tratamento Seriado.txt`
   (`faturamento_consolidado`) e cruze por `NROGSP`/`NROSERVICO` — diferença
   esperada pelo corte de data (2017 vs 2021) e pela base (só quitada vs
   consolidado).
4. Para incluir sessões ainda em faturamento, substitua a origem por
   `STG.GEPROM.GUIAS_ID`.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_guias_tratamento_seriado.md` — mesma fato na camada prata (`faturamento_consolidado`, mesma lista de 16 serviços, janela 2021+)
- `queries\painel_atencao_a_saude_fato_pgc.md` — mesmo esqueleto T-SQL para o programa PGC
- `prata\faturamento_consolidado.md` — tabela prata equivalente
- `prata\dim_servico.md` — catálogo de serviços (descrição dos códigos de tratamento seriado)
- `prata\dim_geografica.md` — dimensão de UA/UF
