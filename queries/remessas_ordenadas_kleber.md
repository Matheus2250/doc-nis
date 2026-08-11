# Query: Remessas Ordenadas — Status TMS (originais + recursos) [Kleber]

> Arquivo: `queries\Query's\Remessas Ordenadas - Kleber.txt`
> Uso: status completo das remessas no TMS: remessas originais e suas
> revisões/recursos emparelhados por ordenação (ordem 1 = original, ordem 2 =
> recurso), com situação, valores, glosa calculada, grupo econômico e situação
> GEAP.

---

## 1. Objetivo

- Bloco 1 (`ordem = 1`): remessas ativas (`ind_uso = 'A'`) com situação, nome,
  valores e glosa calculada (informado − aprovado).
- Bloco 2 (`ordem = 2`): remessas de recurso/revisão (`ind_uso = 'R'`) cuja
  remessa original (`num_grd_srcrev`) é uma remessa ativa.
- O `UNION` + `ORDER BY num_grd_origem, ordem` coloca cada recurso logo abaixo
  da remessa original — permitindo comparar origem × reversão lado a lado.

## 2. Fluxo geral (CTEs)

```
Bloco 1 (ordem=1): bronze.ts_ctm_nr a × ts_situacao_remessa b × ts_prestador_servico c
   a.ind_situacao = b.ind_situacao, ind_situacao <> 11, ind_uso = 'A'
Bloco 2 (ordem=2): idem com ind_uso = 'R' e num_grd_srcrev IN
   (SELECT DISTINCT CAST(num_grd AS BIGINT) FROM ts_ctm_nr
    WHERE ind_uso = 'A' AND ind_situacao <> 11)
   + subqueries correlacionadas:
     • ua            ← migracao.vw_prestador_servico (MAX)
     • grupo_economico ← migracao.grupo_economico × grupo_economico_composicao
     • situacao_geap  ← bronze.v1_geap_integracao_guia_situacao_v2 (MAX)
UNION  →  ORDER BY cod_prestador, nome_prestador, num_grd_origem, ordem, num_grd_recurso
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_ctm_nr` | bronze | Remessas NR (originais e recursos) | 2.042.831 |
| `ts_situacao_remessa` | bronze | Dicionário de situação (`nome_situacao`) | 52 |
| `ts_prestador_servico` | bronze | Nome do prestador | 95.608 |
| `vw_prestador_servico` | migracao | `ua` (unidade administrativa) do prestador (subquery) | — |
| `grupo_economico` / `grupo_economico_composicao` | migracao | Grupo econômico do prestador (subquery) | — |
| `v1_geap_integracao_guia_situacao_v2` | bronze | Situação GEAP por contratado + protocolo externo (subquery) | — |

## 4. Chaves de junção

- `a.ind_situacao` = `b.ind_situacao`; `a.cod_prestador_ts` = `c.cod_prestador_ts`
- Recurso → original: `a.num_grd_srcrev` = `num_grd` da remessa ativa
- Subqueries: `cod_prestador` (string) ↔ `vw_prestador_servico` /
  `grupo_economico_composicao`; `nrocontratado`/`nroprotocoloexterno` (BIGINT)
  ↔ `v1_geap_integracao_guia_situacao_v2`

## 5. Detalhamento

- Bloco 1: `num_grd_origem = a.num_grd`; campos de recurso (`num_grd_recurso`,
  `cod_ts_nr_recurso`) NULL.
- Bloco 2: `num_grd_origem` = `num_grd_srcrev` (cast BIGINT → VARCHAR);
  `num_grd_recurso` e `cod_ts_nr_recurso` preenchidos.
- `val_glosa_calculado = valor_contas_lidas − val_aprovado` (nos dois blocos).
- `mes_ano_ref_entrega = date_trunc('month', a.data_emissao)`.
- `situacao_geap`: MAX(situação) da integração GEAP por contratado +
  protocolo externo (protocolo externo = nº da remessa TMS).
- `nome_prestador` com `replace(..., '&Amp;', ' ')`.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `a.ind_situacao <> 11` | ambos os blocos | **hardcoded** — exclui a situação 11 (ver dicionário) |
| `a.ind_uso = 'A'` / `a.ind_uso = 'R'` | bloco 1 / bloco 2 | **hardcoded** — original vs recurso |
| `-- and a.cod_prestador in ()` | bloco 1 (e subquery do bloco 2) | comentado — filtro de prestador |

## 7. Regras de negócio

- Glosa calculada na query: `valor_contas_lidas − val_aprovado` (não usa a
  coluna de glosa da tabela).
- Par original × recurso: o recurso referencia a remessa original via
  `num_grd_srcrev`; a ordenação final (`num_grd_origem, ordem`) agrupa os pares.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `ordem` | 1 = remessa original; 2 = recurso/revisão |
| `cod_prestador`, `nome_prestador`, `ua` | Prestador (código, nome limpo, UA) |
| `mes_ano_ref`, `mes_ano_ref_entrega` | Competência e mês de emissão |
| `num_grd_origem`, `num_grd_recurso`, `cod_ts_nr_recurso` | Remessas (origem × recurso) |
| `valor_contas_lidas`, `val_aprovado`, `val_glosa_calculado`, `val_aprovado_dif` | Valores |
| `ind_situacao`, `nome_situacao` | Situação TMS |
| `grupo_economico` | Grupo econômico do prestador |
| `situacao_geap` | Situação no GEAP (integração) |

## 9. Cuidados e limitações

1. Joins implícitos (sintaxe de vírgula) em ambos os blocos — ok para
   `b`/`c` (dicionários), mas legibilidade ruim.
2. `ind_situacao <> 11` exclui uma situação específica — conferir qual no
   dicionário antes de usar em outros contextos.
3. **Subqueries correlacionadas por linha** (ua, grupo econômico, situação
   GEAP): custo alto em volume grande — ativar o filtro de `cod_prestador`
   (comentado) em demandas pontuais.
4. `situacao_geap` depende de a integração GEAP usar o nº da remessa TMS como
   `nroprotocoloexterno` (cast BIGINT nos dois lados).
5. Casts misturados (VARCHAR ↔ BIGINT) entre TMS e GEAP.
6. `val_aprovado_dif` não é calculado na query — vem pronto da tabela.

## 10. Como usar numa demanda

1. Descomente e preencha `a.cod_prestador in (...)` no bloco 1 **e** na subquery
   do bloco 2 para restringir ao prestador.
2. Leia os pares: linha `ordem = 1` é a remessa original; a linha `ordem = 2`
   logo abaixo é o recurso.
3. Compare `valor_contas_lidas` × `val_aprovado` (`val_glosa_calculado`) para
   identificar glosas e `situacao_geap` para o status no SISGEAP.

## 11. Referências relacionadas

- `bronze\ts_ctm_nr.md` — remessas (situações, valores, `num_grd_srcrev`)
- `bronze\ts_situacao_remessa.md` — dicionário de situações
- `bronze\ts_prestador_servico.md` — ponte prestador TMS × GEAP
- `queries\remessa_reconciliacao_tms_sisgeap.md` — contexto TMS × SISGEAP
