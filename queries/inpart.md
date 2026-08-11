# Query: Inpart — Cotações, Pedidos e Históricos de OPME (base analítica)

> Arquivo: `queries\Query's\Inpart.txt`
> Uso: extrair a **base analítica da plataforma Inpart** (OPME): cotação,
> hospital, pedido, histórico da cotação — por beneficiário, senha de convênio
> e mês, com status agrupado e modalidade normalizada.

---

## 1. Objetivo

A query monta uma visão ampla do fluxo de OPME no Inpart, de **cotação** a
**pedido**, com histórico de ações da cotação (usuário, data, status, preço
negociado) e dados do hospital. Cada linha é uma combinação cotação × pedido ×
ação de histórico (devido ao `DISTINCT`, sem duplicação exata de linha).

O resultado permite responder:
- "Quais cotações foram abertas por mês, em que status e modalidade?"
- "Quem são os beneficiários com cotação/pedido de OPME (senha de convênio)?"
- "Qual o histórico de ações e preços negociados por cotação?"
- "Em que hospital/UF ocorreu a cirurgia?"

---

## 2. Fluxo geral (CTEs)

```
Sem CTEs — um único SELECT com 5 LEFT JOINs:

inpart_cotacao c (cabeçalho da cotação)
   ├─► inpart_pedido p                 ON chavecotacao (0..N pedidos)
   ├─► inpart_cotacaohistorico_6m hc   ON chavecotacao = idcotacao-idcliente-idseguradora (0..N ações)
   ├─► inpart_histpedidodistr hp       ON chavepedido (dead — colunas comentadas)
   └─► inpart_hospital h               ON idcliente (0..1)

SELECT DISTINCT + ORDER BY hc_nmusuario
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `inpart_cotacao` | bronze | Cabeçalho da cotação (beneficiário, cirurgia, status, modalidade, tipo) | — |
| `inpart_pedido` | bronze | Pedidos gerados a partir da cotação | — |
| `inpart_cotacaohistorico_6m` | bronze | Histórico (6 meses) de ações da cotação (usuário, status, preço negociado) | — |
| `inpart_histpedidodistr` | bronze | Histórico do pedido por distribuidor — **join morto** (colunas comentadas) | — |
| `inpart_hospital` | bronze | Hospital (nome, UF) | — |

> As tabelas `inpart_*` brutas não possuem doc própria; as views documentadas
> (`inpart_vw_geap_*`) estão em `bronze\inpart\` e espelham o mesmo domínio.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Cotação × pedido | `p.chavecotacao = c.chavecotacao` |
| Cotação × histórico | `hc`: `CONCAT(idcotacao,'-',idcliente,'-',idseguradora) = c.chavecotacao` |
| Cotação × hospital | `h.idcliente = c.idcliente` |
| Pedido × histórico pedido | `hp.chavepedido = p.chavepedido` (join morto) |

---

## 5. Detalhamento (estágios)

### Seleção da cotação (`c`)
- Campos do cabeçalho: `chavecotacao`, `idcliente`, `codigoassociado`, `paciente`,
  `senhaconvenio`, `datacirurgia`, `datacotacao` (convertida para `yyyy-MM-dd HH:mm:ss`
  e `yyyyMM` em `AnoMes`), `procedimentos`, `cid_10`, `liminar`, `nip`, `geapresolve`,
  `tipocirurgia`, `numerocotacao`, `tipo`, `equipe`, `status`, `pacienteinternado`,
  `modalidadecotacao`, `submodalidadecotacao`, `buco`.

### `c_status_agrupado` (CASE)
- `'Pendente de Documentação'`, `'Edição'`, `'Aberta'` → `'A iniciar'`
- `'Sem Continuidade'`, `'Cancelada'`, `'Descontinuada'` → `'Cancelada'`
- `'Análise de Compras'`, `'Consenso TRUE'`, `'Em Análise Técnica Buco'`,
  `'Em Análise Técnica OPME'`, `'Consenso GRA'` → `'Em Análise'`
- `'Cotação Finalizada'`, `'Encerrada'` → `'Encerrada'`
- demais → o próprio status (com `TRIM`)

### Normalização de modalidade
- `c_modalidadecotacaoa` / `c_submodalidadecotacaoa` = `COALESCE(NULLIF(TRIM(x),''), 'Pendente')`.

### Pedido (`p`) e histórico da cotação (`hc`)
- Pedido: chave, status, `datastatus`, `datapedidogerado`, qtd de itens,
  pós-cirúrgico, classificação.
- Histórico: id da cotação, usuário (id/nome), `dtcotacao`, `dthist`, ação,
  status, distribuidor, fabricante, `vlpreconegociado`.

### Histórico de pedido (`hp`)
- LEFT JOIN existe, mas **todas as colunas estão comentadas** — não influencia o resultado.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `WHERE c.senhaconvenio = '7948574-1'` | comentado | filtro por beneficiário — **descomentar** para demanda pontual |
| Período/status | não existe | filtrar externamente; `AnoMes` disponível na saída |

> Sem filtro de data: a query varre as tabelas `inpart_*` por inteiro.

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Status agrupado | CASE com 4 grupos + fallback (`TRIM` de `c.status`) |
| Modalidade normalizada | `COALESCE(NULLIF(TRIM(x), ''), 'Pendente')` |
| Data da cotação | `format_datetime(from_iso8601_timestamp(c.datacotacao), 'yyyy-MM-dd HH:mm:ss')` |
| Mês da cotação | `format_datetime(..., 'yyyyMM')` → `AnoMes` |
| Chave do histórico | `concat(idcotacao,'-',idcliente,'-',idseguradora)` = `chavecotacao` |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `c_chavecotacao`, `c_numerocotacao` | Chave e número da cotação |
| `c_idhospital`, `h_nomehospital`, `h_ufhospital` | Hospital e UF |
| `c_codbenef`, `c_nomebenef`, `c_senhaconvenio` | Beneficiário e senha de convênio |
| `c_datacirurgia`, `c_datacotacao`, `AnoMes` | Datas da cirurgia/cotação e competência |
| `c_status`, `c_status_agrupado` | Status original e agrupado |
| `c_modalidadecotacao(a)`, `c_submodalidadecotacao(a)` | Modalidade/submodalidade (com `'Pendente'`) |
| `c_procedimentos`, `c_cid_10`, `c_tipocirurgia`, `c_equipe`, `c_tipo` | Detalhes clínicos da cotação |
| `c_liminar`, `c_nip`, `c_geapresolve`, `c_buco`, `c_pacienteinternado` | Flags de negócio |
| `p_chavepedido`, `p_status`, `p_datastatus`, `p_datapedidogerado`, `p_qtditens`, `p_poscirurgico`, `p_classificacaopedido` | Pedido associado |
| `hc_idcotacao`, `hc_idusuario`, `hc_nmusuario`, `hc_dtcotacao`, `hc_dthist`, `hc_acao`, `hc_status`, `hc_distribuidor`, `hc_fabricante`, `hc_vlpreconegociado` | Ações do histórico da cotação |

---

## 9. Cuidados e limitações

1. **Join morto**: `inpart_histpedidodistr hp` é LEFT JOINado com colunas todas
   comentadas — não altera o resultado (apenas custo de scan).
2. **Sem filtro de data**: varre as tabelas `inpart_*` inteiras; para períodos
   específicos, filtrar por `AnoMes` externamente.
3. **`inpart_cotacaohistorico_6m` é uma janela de 6 meses** — cotações mais antigas
   podem aparecer sem histórico.
4. **Multiplicação de linhas**: cotação com N pedidos × M ações de histórico gera
   N×M linhas (mitigada apenas pelo `SELECT DISTINCT`).
5. **Datas via `from_iso8601_timestamp`**: se `datacotacao` estiver em outro formato,
   a conversão falha.
6. **`ORDER BY hc_nmusuario`** ordena pelo usuário do histórico (não por data).

---

## 10. Como usar numa demanda

1. Para demanda de beneficiário específico: descomente o `WHERE c.senhaconvenio = '...'`.
2. Adicione filtro externo por `AnoMes`/`c_status_agrupado` para reduzir o volume.
3. Leia o resultado:
   - `c_status_agrupado` resume o andamento (A iniciar / Em Análise / Encerrada / Cancelada).
   - `hc_vlpreconegociado` + `hc_acao` mostram a negociação por distribuidor/fabricante.
   - `p_status`/`p_datapedidogerado` indicam se virou pedido.

---

## 11. Referências relacionadas

- `bronze\inpart\README.md` — índice das views Inpart (domínio equivalente)
- `relações\inpart.md` — junções do domínio Inpart (chavecotacao/chavepedido, hospital ↔ contratado)
- `prata\opme.md`, `prata\opme_pedido.md` — camada prata do domínio OPME
- `relações\autorizacao_opme.md` — autorizações de OPME (senhaconvenio ↔ autorização)
