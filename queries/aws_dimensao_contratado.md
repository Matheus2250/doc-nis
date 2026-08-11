# Query: Dimensão Contratado (cadastro + status do contrato)

> Arquivo: `queries\Query's\AWS - Dimensão contratado.txt`
> Uso: montar a **dimensão de contratados** — cadastro (D024), classe, grupo econômico,
> status vigente do contrato (`geap_pr231`) e flag de divulgação na rede — 1 linha por
> contratado.

---

## 1. Objetivo

Consolida, para cada contratado, o registro mais recente do contrato (via
`ROW_NUMBER` por `dtaatualizacao`) com os dados cadastrais:

- identificação (`nrocontratado`, CNPJ, nome fantasia);
- classificação (`desclasse` — classe do contratado; `nmegrpeconomico` — grupo econômico);
- localização (UF, cidade, código da cidade);
- situação operacional (`nrostatus` do contrato, `stadivulgadonarede`).

Permite responder: "qual o grupo econômico/classe de cada contratado?", "qual o status
atual do contrato?", "o contratado é divulgado na rede?", e alimenta outras análises com
uma chave única (`nrocontratado`).

---

## 2. Fluxo geral (CTEs)

```
geap_pr231_contratado_contrato ── ROW_NUMBER por contratadoid (dtaatualizacao DESC)
      │                                                             → latest_bc (rn=1)
      ▼
latest_bc (BC)
   LEFT JOIN geap_d024_contratado (BC.contratadoid = D024.nrocontratado)
   LEFT JOIN geap_d045_classe_contratado (D024.nroclasse)
   LEFT JOIN geap_pr166_grupo_economico_raiz_cnpj (D024.codcgccpf = nroraizcnpj)
   LEFT JOIN geap_pr165_grupo_economico (PR166.grupoeconomicoid)
   LEFT JOIN geap_viw017_contratado (D024.nrocontratado = BP.contratadoid)
   LEFT JOIN geap_d044_cidade (D024.nrocidade)                        ← join morto
WHERE BC.rn = 1
ORDER BY D024.nrocontratado
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_pr231_contratado_contrato` | bronze | Contratos por contratado — origem do status (`nrostatus`) e data de atualização | — |
| `geap_d024_contratado` | bronze | Cadastro principal do contratado (driver dos dados exibidos) | — |
| `geap_d045_classe_contratado` | bronze | Dicionário de classes → `desclasse` | — |
| `geap_pr166_grupo_economico_raiz_cnpj` | bronze | Ponte CNPJ → grupo econômico (`nroraizcnpj`) | — |
| `geap_pr165_grupo_economico` | bronze | Grupo econômico → `nmegrpeconomico` | — |
| `geap_viw017_contratado` | bronze | Contratado na visão de rede → `stadivulgadonarede` | — |
| `geap_d044_cidade` | bronze | Cidade (join **morto** — nenhuma coluna usada) | — |

---

## 4. Chaves de junção

| Relação | Chave | Observação |
|---|---|---|
| Contrato × cadastro | `BC.contratadoid = D024.nrocontratado` | chave natural do contratado |
| Cadastro × classe | `D024.nroclasse = D045.nroclasse` | |
| Cadastro × grupo econômico | `D024.codcgccpf = PR166.nroraizcnpj` | CNPJ raiz |
| Raiz × grupo | `PR166.grupoeconomicoid = PR165.grupoeconomicoid` | |
| Cadastro × rede | `D024.nrocontratado = BP.contratadoid` | |
| Cadastro × cidade | `D024.nrocidade = D044.nroCidade` | join morto |

---

## 5. Detalhamento (CTE a CTE)

- **`latest_bc`**: `ROW_NUMBER() PARTITION BY contratadoid ORDER BY dtaatualizacao DESC`
  sobre `geap_pr231_contratado_contrato` — pega o contrato com atualização mais recente.
- **SELECT final**: `DISTINCT` com `rn = 1`; enriquece o cadastro com classe, grupo
  econômico (via raiz do CNPJ), divulgação na rede e status do contrato.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `BC.rn = 1` | WHERE | hardcoded — contrato mais recente por contratado |
| `BC.nrostatus = 3` | comentado | "(opcional) apenas ativos" |

---

## 7. Regras de negócio

- **`rn = 1`** garante 1 linha por contratado, usando o contrato com a atualização mais
  recente (não necessariamente o vigente — depende da semântica de `dtaatualizacao`).
- **`nrostatus`**: status do contrato vindo de `geap_pr231` (código sem dicionário na
  query; `= 3` aparece comentado como "apenas ativos").
- **`CNPJ`**: `D024.IdMF` (id da matriz/filial) tratado como CNPJ.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nrocontratado` | Código do contratado (chave) |
| `CNPJ` | `IdMF` do contratado (matriz/filial) |
| `nmefantasia` | Nome fantasia |
| `desclasse` | Classe do contratado |
| `nmegrpeconomico` | Grupo econômico |
| `uf`, `cidade`, `nrocidade` | Localização |
| `stadivulgadonarede` | Flag de divulgação na rede |
| `nrostatus` | Status do contrato (mais recente) |

---

## 9. Cuidados e limitações

1. **Join `D044` morto**: `geap_d044_cidade` é LEFT JOINada mas não tem coluna no SELECT
   — inofensivo, porém `cidade`/`uf` exibidos vêm do próprio `D024`.
2. **"Mais recente" ≠ "vigente"**: o `ROW_NUMBER` ordena por `dtaatualizacao`; se a tabela
   guarda histórico de alterações, contratos com atualização antiga podem ter status
   defasado — validar a semântica de `dtaatualizacao`/`nrostatus`.
3. **`nrostatus` sem dicionário**: o significado dos códigos (ex.: `3` = ativo) está só
   em comentário — não documentado na query.
4. **Grupo econômico depende da raiz do CNPJ**: contratados sem `codcgccpf` ou com
   `nroraizcnpj` inexistente ficam sem `nmegrpeconomico` (LEFT JOIN).
5. **Custo baixo**: tabelas cadastrais de dimensão — sem filtro de data, mas são
   dicionários.

---

## 10. Como usar numa demanda

1. Rode como está para a dimensão completa de contratados (todos os status).
2. Para apenas ativos, descomente `AND BC.nrostatus = 3`.
3. Use `nrocontratado` para juntar com `faturamento_consolidado.nrocontratado` ou com
   `ts_ctm_nr_contas.cod_prestador`.
4. Para a localização por cidade, faça o join com `geap_d044_cidade` por `nrocidade`
   (colunas a adicionar no SELECT).

---

## 11. Referências relacionadas

- `bronze\geap_d024_contratado.md` — cadastro de contratados (D024)
- `prata\prestador.md` — visão de prestador na prata
- `relações\cadastro.md` — junções do cadastro de prestadores/contratados
- `bronze\README.md` — domínios `geap_*` (pr166/pr165/viw017/pr231/d044/d045 não documentados)
- `queries\aws_dimensao_localizacao.md` — dicionário de cidades (D044)
