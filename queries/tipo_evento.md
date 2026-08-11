# Query: Tipo de Evento (fragmento de classificação — CASE TpoEvento)

> Arquivo: `queries\Query's\Tipo Evento.txt`
> Uso: **fragmento SQL** — a coluna derivada `TpoEvento` que classifica cada linha de
> faturamento em categoria de evento (Internação, Consulta, TEA, Oncologia, Terapias,
> PGC, APS, Exames, Odontologia, MAT/MED, OPME, Outros). Deve ser embutida em um
> `SELECT` sobre `faturamento_consolidado` com os joins de catálogo SIP e a CTE de
> internações.

---

## 1. Objetivo

Padronizar a classificação de eventos do faturamento em categorias de negócio.
O arquivo contém **apenas o CASE** (sem FROM/WHERE) — é o mesmo `TpoEvento` usado
na query de Saúde Mental, em versão isolada com duas diferenças: inclui o ramo
`'APS'` (6 serviços) e classifica oncologia por subgrupo SIP (não por CTE de
autorização). O resultado permite responder:

- "Qual a distribuição dos eventos por tipo (consultas, terapias, PGC, exames,
  internações, OPME)?"
- "Quanto do atendimento é TEA vs terapias não-TEA?"

---

## 2. Fluxo geral

Fragmento único (`CASE WHEN ... END AS TpoEvento`), sem CTEs. Pré-requisitos de
execução (definidos fora do arquivo):

```
FROM prata.faturamento_consolidado F
LEFT JOIN bronze.geap_ps01_servico  PS01 ON F.NroServico = PS01.NroServico
LEFT JOIN bronze.geap_ps50_sub_grupo_sip PS50 ON PS01.NroSubGrpSip = PS50.NroSubGrpSIP
LEFT JOIN bronze.geap_ps49_grupo_sip  PS49 ON PS50.NroGrpSIP = PS49.NroGrpSIP
CTE IC (NroGsp) — guias de internação (ex.: NroTpoGsp = 11)

CASE  →  TpoEvento  (avaliado por prioridade, 1ª condição verdadeira vence)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Linhas a classificar (`F`) | — |
| `geap_ps01_servico` | bronze | `NroSubGrpSip` do serviço (usado no ramo Oncologia) | — |
| `geap_ps49_grupo_sip` | bronze | `NroGrpSIP` (30 terapias, 20 exames, 85 odonto, 96 OPME) | — |
| `geap_ps50_sub_grupo_sip` | bronze | Ponte subgrupo → grupo (necessária no FROM) | — |

---

## 4. Chaves de junção

- `F.NroServico` = `PS01.NroServico`; `PS01.NroSubGrpSip` = `PS50.NroSubGrpSIP`;
  `PS50.NroGrpSIP` = `PS49.NroGrpSIP`.
- `IC.NroGsp` deve ser juntado por `F.NroGsp` (definido fora do fragmento).

---

## 5. Detalhamento (ordem do CASE)

| # | Condição | Resultado |
|---|---|---|
| 1 | `IC.NroGsp IS NOT NULL` | `'Internação'` |
| 2 | `F.NroServico IN (...15 códigos...)` | `'Consulta de Urgência'` |
| 3 | `F.NroServico IN (...51 códigos...)` | `'Consulta Eletiva'` |
| 4 | `F.NroServico IN (12 códigos TEA)` | `'TEA'` |
| 5 | `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` | `'Oncologia'` |
| 6 | `F.NroServico NOT IN (12 TEA) AND PS49.NroGrpSIP = 30` | `'Terapias Exceto TEA'` |
| 7 | `F.nroservico IN (...35 códigos PGC...)` | `'PGC'` |
| 8 | `F.nroservico IN (98303503, 97930288, 97930261, 97930300, 97930296, 97930378)` | `'APS'` |
| 9 | `PS49.NroGrpSIP = 20` | `'Exames'` |
| 10 | `PS49.NroGrpSIP = 85` | `'Odontologia'` |
| 11 | `PS49.NroGrpSIP IN (81,80,82) OR PS49.NroGrpSIP IS NULL` | `'MAT/MED'` |
| 12 | `PS49.NroGrpSIP = 96` | `'OPME'` |
| 13 | senão | `'Outros'` |

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| Listas de serviços (consulta urgência/elativa, TEA, PGC, APS) | dentro do CASE | **hardcoded** |
| `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` | dentro do CASE | oncologia por subgrupo |
| Nenhum filtro de período/contratado | — | o WHERE é de quem embute o fragmento |

---

## 7. Regras de negócio

- **Precedência estrita**: serviços que aparecem em mais de uma categoria caem na
  **primeira** condição da lista (ex.: um serviço de TEA que também esteja no grupo 30
  cai em `'TEA'` antes de `'Terapias Exceto TEA'`; consultas são testadas antes de Exames).
- **MAT/MED é a "sobra"** de serviços sem grupo SIP (grupo NULL incluído).
- **Oncologia por subgrupo** (item 5) difere de `queries\saude_mental.md`, onde
  oncologia é detectada por CTE de autorizações com os mesmos subgrupos.
- **`'Terapias Exceto TEA'` não exige `'%PSI%'`** — qualquer serviço do grupo 30
  fora da lista TEA, diferentemente da versão de Saúde Mental.
- **`'APS'`** é exclusivo desta versão do CASE (6 serviços).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `TpoEvento` | Categoria do evento (12 categorias + `'Outros'`) |

---

## 9. Cuidados e limitações

1. **Não é executável isolado** — depende do `FROM`/joins (`F`, `PS01`, `PS50`,
   `PS49`) e da CTE `IC` definidos na query que embute o fragmento.
2. **`'Internação'` depende de `IC`** — se a CTE for omitida, o ramo 1 nunca dispara
   (e referenciar `IC.NroGsp` quebra a query).
3. **Sem filtros** — classifica tudo; o custo é o da query hospedeira (varre
   `faturamento_consolidado` do período).
4. **Listas hardcoded duplicadas** em outras queries (Saúde Mental, PGC, TEA) —
   alterar uma categoria exige alterar todas as cópias.
5. **Oncologia pode pegar eventos fora do contexto oncológico** — qualquer serviço
   com subgrupo 3030/3035/8102/8103/8104 é classificado como Oncologia, sem validar
   CID/autorização.

---

## 10. Como usar numa demanda

1. Cole o CASE no `SELECT` da query hospedeira, com os joins de `PS01`/`PS50`/`PS49`
   e a CTE `IC` (ex.: `SELECT DISTINCT nrogsp FROM faturamento_consolidado
   WHERE NroTpoGsp = 11`).
2. Ajuste o período e o `WHERE` na query hospedeira.
3. Agrupe por `TpoEvento` para a distribuição; cruze com valores
   (`VlrCalculado`) e beneficiários (`COUNT(DISTINCT idcliente)`).

---

## 11. Referências relacionadas

- `queries\saude_mental.md` — versão completa com o mesmo `TpoEvento` (+ CTEs Imuno/Onco)
- `prata\faturamento_consolidado.md` — estrutura da tabela de eventos
- `prata\guia.md` — contexto de GSP/`NroTpoGsp` para a CTE de internação
