# Query: Motivos de Glosa — Contas e Itens (TMS TopSaúde)

> Arquivo: `queries\Query's\Motivo de Glosa.txt`
> Uso: listar os **motivos de glosa** (com descrição) de **contas e itens** de
> remessas específicas do TMS, para um prestador — respostas de demandas de
> glosa (por que a conta/item foi glosado).

---

## 1. Objetivo

A query responde demandas de glosa: para uma lista de remessas (`num_grd`) de um
prestador (`cod_prestator`/`cod_prestador`), recupera o **código e a descrição do
motivo de glosa** em dois níveis:

- **`origem = 'Conta'`** — glosa registrada na conta (`ts_ctm_nr_contas` /
  `ts_ctm_nr_contas_glib`);
- **`origem = 'Item'`** — glosa registrada nos itens da conta (`ts_ctm_nr_itens` /
  `ts_ctm_nr_itens_glib`).

O resultado permite responder: "Para a remessa X, quais motivos de glosa foram
aplicados na conta e nos itens?"

---

## 2. Fluxo geral (CTEs)

```
Sem CTEs — dois blocos UNION ALL:

BLOCO 'Conta':
ts_ctm_nr_contas TSNR
  ├─► ts_ctm_nr_contas_glib CGLIB   ON cod_ts_nr (glosas por conta/NR)
  ├─► ts_motivo_glosa MG            ON cod_motivo_glosa (descrição)
  └─► geap_ti027_recepcao_guia_tercerizada TI027 ON nrogspexterno = cod_ts_conta
  filtros: num_grd IN (…), cod_prestador = '13012185', cod_motivo_glosa NOT NULL

BLOCO 'Item':
ts_ctm_nr_contas TSNR
  ├─► ts_ctm_nr_itens TSNI          ON num_grd
  ├─► ts_ctm_nr_itens_glib IGLIB    ON cod_ts_item
  ├─► ts_motivo_glosa MG            ON cod_motivo_glosa (descrição)
  └─► geap_ti027... TI027           ON nrogspexterno = cod_ts_conta
  filtros: num_grd IN (…), cod_prestador = '13012185', cod_motivo_glosa NOT NULL
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_ctm_nr_contas` | bronze | Contas das remessas (nível conta); `cod_motivo_glosa` nativo | 21.167.447 |
| `ts_ctm_nr_contas_glib` | bronze | Motivos de glosa da conta (por `cod_ts_nr`) | — |
| `ts_ctm_nr_itens` | bronze | Itens das contas; `cod_motivo_glosa` nativo | — |
| `ts_ctm_nr_itens_glib` | bronze | Motivos de glosa dos itens (por `cod_ts_item`) | — |
| `ts_motivo_glosa` | bronze | Dicionário `cod_motivo_glosa` → `desc_motivo_glosa` | — |
| `geap_ti027_recepcao_guia_tercerizada` | bronze | Recepção da guia pela terceirizada; `numeroguiaoperadora` (número da GSP) | — |

> `ts_ctm_nr_contas` possui doc própria (`bronze\ts_ctm_nr_contas.md`); as demais
> `ts_*` desta query não estão documentadas individualmente.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Conta × glosa de conta | `CGLIB.cod_ts_nr = TSNR.cod_ts_nr` |
| Item × glosa de item | `IGLIB.cod_ts_item = TSNI.cod_ts_item` |
| Conta × itens | `TSNI.num_grd = TSNR.num_grd` |
| Descrição do motivo | `MG.cod_motivo_glosa = CGLIB/IGLIB.cod_motivo_glosa` |
| GSP da terceirizada | `TI027.nrogspexterno = TSNR.cod_ts_conta` |

---

## 5. Detalhamento (estágios)

### Bloco `'Conta'`
- Parte de `ts_ctm_nr_contas` (filtro por remessa + prestador).
- LEFT JOIN em `ts_ctm_nr_contas_glib` (glosas detalhadas da conta) e
  `ts_motivo_glosa` (descrição — via código do glib).
- `cod_motivo_glosa` final = `COALESCE(glib, conta)` — se a conta não tem entrada
  no glib, usa o código nativo da conta (mas a descrição vem só do glib).
- `TI027` traz `numeroguiaoperadora` (GSP no formato da operadora).

### Bloco `'Item'`
- Igual ao anterior, mas expande para os itens da conta (`ts_ctm_nr_itens`) e
  seus motivos (`ts_ctm_nr_itens_glib`).

### `UNION ALL`
- Os dois blocos são unidos; `origem` distingue a origem da glosa (`'Conta'`/`'Item'`).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `TSNR.num_grd IN (...)` (~215 valores) | ambos os blocos | **hardcoded** — lista das remessas da demanda |
| `TSNR.cod_prestador = '13012185'` | ambos os blocos | **hardcoded** — prestador da demanda |
| `COALESCE(CAST(glib.cod_motivo_glosa AS INT), CAST(conta/item.cod_motivo_glosa AS INT)) IS NOT NULL` | ambos os blocos | elimina linhas sem motivo de glosa |
| Período | não existe | filtrar externamente se necessário |

> Tanto a lista de `num_grd` quanto o `cod_prestador` devem ser substituídos por
> demanda (a lista duplica-se nos dois blocos).

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Código do motivo (conta) | `COALESCE(CAST(CGLIB.cod_motivo_glosa AS INT), CAST(TSNR.cod_motivo_glosa AS INT))` |
| Código do motivo (item) | `COALESCE(CAST(IGLIB.cod_motivo_glosa AS INT), CAST(TSNI.cod_motivo_glosa AS INT))` |
| Descrição sem acentos | `TRANSLATE(MG.desc_motivo_glosa, 'áéíóúàèìòùãõâêîôûäëïöüçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÎÔÛÄËÏÖÜÇ', 'aeiouaeiouaoaeiouaeioucAEIOUAEIOUAOAEIOUAEIOUC')` |
| Conta TMS como inteiro | `CAST(TSNR.cod_ts_conta AS INT)` (código decimal(38,18) com conteúdo inteiro) |
| Origem | `'Conta'` vs `'Item'` |

> **Limitação da descrição**: `MG` é ligado apenas pelo código do **glib**. Quando o
> motivo vem do código nativo da conta/item (`COALESCE` cai no 2º argumento), a
> descrição fica **NULL** — a descrição só existe se a glosa estiver no glib.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `cod_prestador` | Prestador da remessa |
| `num_grd` | Número da remessa (NR) |
| `cod_ts_conta` | Conta TMS (como inteiro) |
| `numeroguiaoperadora` | Número da guia no padrão da operadora (via TI027) |
| `cod_motivo_glosa` | Código do motivo de glosa (glib coalescido com nativo) |
| `desc_motivo_glosa` | Descrição do motivo (sem acentos; NULL se não veio do glib) |
| `origem` | `'Conta'` ou `'Item'` |

---

## 9. Cuidados e limitações

1. **Descrição depende do glib**: `desc_motivo_glosa` é NULL quando o motivo só
   existe no código nativo da conta/item — cruzar com `ts_motivo_glosa` pelo
   `cod_motivo_glosa` final se precisar da descrição completa.
2. **Lista de remessas duplicada nos dois blocos** — ao trocar a demanda, atualize
   os dois `IN (...)` (ou transforme em tabela/parâmetro).
3. **`cod_prestador` hardcoded (`'13012185'`)** — verificar se a demanda é do mesmo prestador.
4. **Join de itens sem cast**: `TSNI.num_grd = TSNR.num_grd` sem cast explícito
   (tipos varchar vs numéricos podem divergir — ver docs bronze).
5. **Sem filtro de data**: mesmo com o filtro por `num_grd`, a leitura passa por
   `ts_ctm_nr_contas` (21M) — o predicado é aplicado após scan.
6. **TI027 LEFT JOIN**: `numeroguiaoperadora` fica NULL se a conta não foi recepcionada
   pela terceirizada; o join usa `nrogspexterno = cod_ts_conta` (decimal × inteiro).

---

## 10. Como usar numa demanda

1. Substitua a lista `num_grd IN (...)` (nos dois blocos) e `cod_prestador` pelos da demanda.
2. Execute e leia o resultado:
   - `origem = 'Conta'` → glosa aplicada à conta inteira; `origem = 'Item'` → por item.
   - `desc_motivo_glosa` NULL → buscar a descrição em `ts_motivo_glosa` pelo código.
   - `numeroguiaoperadora` permite rastrear a guia no lado SISGEAP/terceirizada.
3. Para várias demandas, considere parametrizar a lista de remessas (ex.: INNER JOIN com uma tabela temporária).

---

## 11. Referências relacionadas

- `bronze\ts_ctm_nr_contas.md` — contas TMS (código de glosa nativo, `cod_ts_conta`)
- `bronze\ts_ctm_nr.md` — remessas (NR) e seu fluxo de glosa/devolução
- `queries\remessa_reconciliacao_tms_sisgeap.md` — reconciliação TMS × SISGEAP (contexto de glosa de remessa)
- `bronze\README.md` — convenções do domínio `ts_*` (TMS)
