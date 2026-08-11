# Query: Fato PGC — Programa de Gerenciamento de Crônicos (Painel Atenção à Saúde)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\FATO_PGC.sql`
> Uso: montar a **fato de guias PGC** (Programa de Gerenciamento de Crônicos)
> do Painel Atenção à Saúde: guias quitadas do banco `GUIA_QUITADA` cujos
> procedimentos pertencem à lista de serviços PGC.

---

## 1. Objetivo

A query cruza as guias quitadas (`FT001_GUIA`) com seus itens (`FT003_ITEM`) e as
dimensões de contratado, cliente, unidade administrativa e serviço, retornando
apenas itens cujo `NROSERVICO` está na **lista de códigos PGC** (34 códigos).

O resultado permite responder, por exemplo:
- "Quanto foi pago em guias PGC por contratado, UF e serviço?"
- "Quais beneficiários utilizaram serviços PGC e com qual valor de guia × item?"
- "Qual o ticket médio (valor da guia vs. soma dos itens) do programa?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (T-SQL, 1 SELECT com joins):

```
FT003_ITEM (GUIA_QUITADA) ── item da guia (NROSERVICO, VLRCALCULADO, QTDSERVICO)
   │ INNER JOIN FT001_GUIA (GUIA_QUITADA)     ON NROGSP
   │ INNER JOIN D024_CONTRATADO               ON NROCONTRATADO
   │ INNER JOIN D030_CLIENTE                  ON NROINSCRICAO + SEQCLIENTE
   │ INNER JOIN SS13_UNIDADE_ADMINISTRATIVA   ON NROUA
   │ INNER JOIN PS01_SERVICO                  ON NROSERVICO (item)
   └ LEFT JOIN D034_OBS_CLIENTE               ON NROOBS (join morto — coluna
                                                          comentada no SELECT)

WHERE NROSERVICO IN (34 códigos PGC)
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
| `D030_CLIENTE` | CADASTRO_CLIENTE | Dimensão de cliente (beneficiário): inscrição + sequencial | — |
| `SS13_UNIDADE_ADMINISTRATIVA` | DBSECURITY | Dimensão de Unidade Administrativa (UA) | — |
| `PS01_SERVICO` | PLANO_SAUDE | Catálogo de serviços (descrição do procedimento) | — |
| `D034_OBS_CLIENTE` | PLANO_SAUDE | Observações do cliente — **join morto** (coluna `DESRESUMO` comentada) | — |

> No Athena/prata, a mesma informação (incluindo guias não-quitadas) é servida
> por `prata.faturamento_consolidado` — ver `painel_atencao_a_saude_guias_pgc.md`.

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
- Todos os joins são **INNER** (apenas itens com todas as dimensões resolvidas);
  o `D034_OBS_CLIENTE` é LEFT JOIN mas nenhuma coluna dele é selecionada
  (o `'SITUAÇÃO DO BENEFICIARIO' = D034_OBS_CLIENTE.DESRESUMO` está comentado) —
  **join morto**.
- O filtro da lista PGC é aplicado no **item** (`FT003_ITEM.NROSERVICO`), não na
  guia: uma guia pode ter itens fora do programa que ficam de fora.
- `VLRGUIA` repete o valor total da guia em **todas** as linhas de item daquela
  GSP (um item por linha — não há agregação).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `FT003_ITEM.NROSERVICO IN (34 códigos)` | WHERE | **hardcoded** — lista de serviços PGC (97890014 ... 97960209); idêntica à da query prata `Guias PGC` |
| `FT003_ITEM.DTAATENDIMENTO >= '2017-01-01'` | WHERE | **hardcoded** — marco inicial do programa (sem limite superior) |
| `FT003_ITEM.VLRCALCULADO > 0` | WHERE | exclui itens sem valor calculado |
| `'SITUAÇÃO DO BENEFICIARIO' = DESRESUMO` | SELECT | **comentado** — descomentar para trazer a observação do cliente (e aí o join D034 deixa de ser morto) |

---

## 7. Regras de negócio

- **Domínio PGC**: definido exclusivamente pela lista de `NROSERVICO` (34 códigos
  na faixa 978xxxxx/979xxxxx/97860115/97880060). Qualquer código novo do programa
  precisa ser acrescentado manualmente nas duas versões (esta e a prata).
- **Só guias quitadas**: origem é apenas o banco `GUIA_QUITADA` — guias em
  faturamento (`FATURAMENTO_OK`) não entram.
- **Valores**: `VLRGUIA` (cabeçalho) e `VLRITEM` (linha) vêm de `VLRCALCULADO`
  nas duas tabelas — guia com itens parciais mostra valor da guia ≥ soma dos
  itens selecionados (itens fora da lista PGC não aparecem).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NROUA` | Unidade Administrativa da guia |
| `NROINSCRICAO`, `SEQCLIENTE` | Identificação do beneficiário (inscrição + sequencial) |
| `NROCONTRATADO` | Prestador contratado |
| `NROSERVICO` | Procedimento do item |
| `DTAQUITADA` | Data de quitação da guia |
| `NROGSP` | Número da guia de solicitação de pagamento |
| `DTAATENDIMENTO` | Data de atendimento do item |
| `VLRGUIA` | Valor calculado total da guia (`FT001_GUIA.VLRCALCULADO`) |
| `VLRITEM` | Valor calculado do item (`FT003_ITEM.VLRCALCULADO`) |
| `QTDSERVICO` | Quantidade do serviço no item |

---

## 9. Cuidados e limitações

1. **Só guias quitadas**: `FATURAMENTO_OK` não entra; para o cenário completo
   (faturadas + quitadas) usar `STG.GEPROM.GUIAS_ID` ou a versão prata
   (`painel_atencao_a_saude_guias_pgc.md`).
2. **`VLRGUIA` repetido por item**: sem agregação, somar `VLRGUIA` na saída
   infla o total — agregar por `NROGSP` ou usar `VLRITEM`.
3. **Join morto D034**: o LEFT JOIN com `D034_OBS_CLIENTE` não influencia o
   resultado enquanto `DESRESUMO` estiver comentado.
4. **Filtro de data sem limite superior**: varre todo o histórico desde 2017;
   acrescentar teto (`AND DTAATENDIMENTO <= ...`) para janelas curtas.
5. **Lista hardcoded em duas queries**: manter `FATO_PGC` (T-SQL) e
   `Guias PGC` (prata) com a mesma lista para os números não divergirem.
6. **Duplicidade de item**: uma GSP com vários itens PGC gera várias linhas —
   somar `QTDSERVICO`/`VLRITEM` com cuidado (chave natural: GSP + item).
7. **Acentos corrompidos** no arquivo original (ex.: `'SITUA��O DO BENEFICIARIO'`)
   — o arquivo está com encoding legado; normalizar ao descomentar.

---

## 10. Como usar numa demanda

1. Para janela de tempo, adicione limite superior em `DTAATENDIMENTO` (a query
   já parte de 2017-01-01).
2. Se a demanda pedir situação do beneficiário, descomente a linha
   `'SITUAÇÃO DO BENEFICIARIO' = D034_OBS_CLIENTE.DESRESUMO`.
3. Para totais do programa, agregue por `NROCONTRATADO`/`NROUA`/`NROSERVICO`
   usando `SUM(VLRITEM)` — nunca `SUM(VLRGUIA)` sem `DISTINCT NROGSP`.
4. Para comparar com a camada prata (Athena), rode `Guias PGC.txt` e cruze por
   `NROGSP`/`NROSERVICO` — observe que a prata usa `DTAATENDIMENTO >= 2021`.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_guias_pgc.md` — mesma fato na camada prata (`faturamento_consolidado`, mesma lista de 34 serviços, janela 2021+)
- `queries\painel_atencao_a_saude_fato_tratamento_seriado.md` — mesmo esqueleto T-SQL para outro programa (lista de 16 serviços)
- `prata\faturamento_consolidado.md` — tabela prata equivalente (itens de GSP quitada)
- `prata\dim_servico.md` — catálogo de serviços (descrição dos códigos PGC)
- `prata\dim_geografica.md` — dimensão de UA/UF
