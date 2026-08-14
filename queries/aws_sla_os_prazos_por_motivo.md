# Query: SLA de OS — prazos abertos por tipo de caso / motivo / motivo-item

> Arquivo: `sql\aws_sla_os_prazos_por_motivo.sql`
> Uso: mesma lógica de `aws_sla_os.md` (cálculo de `Atraso`/`DataLimite` em dias
> úteis), mas com o **prazo configurado exposto no resultado**, aberto pelos três
> níveis que o definem: `NmeTpoCaso`, `NmeMtvAtendimento` (tabela `ca97`) e
> `NmeMtvAtendimentoItem` (tabela `ca96`). Pedido em 2026-08-14: "trazer os prazos
> por `NmeTpoCaso`, `NmeMtvAtendimento` e `NmeMtvAtendimentoItem`" — a query base
> já calculava internamente um prazo **mesclado** para chegar em `Atraso`/
> `DataLimite`, mas não expunha os valores brutos de cada nível no `SELECT` final.

---

## 1. O que muda em relação a `aws_sla_os.sql`

A lógica de cálculo de SLA (todas as CTEs de `FERIADOS` até `FINAL`) é **idêntica**
à de `aws_sla_os.sql` — só o que entra/sai do `SELECT` muda:

1. **CTE `QUERY`**: adiciona 4 colunas brutas, direto de `ca97`/`ca96`, que antes só
   alimentavam o `CASE` mesclado:
   - `NroPrazoMotivo` = `CA97.NroPrazo`
   - `NroPrazoSecundarioMotivo` = `CA97.NroPrazoSecundario`
   - `NroPrazoItem` = `CA96.NroPrazo`
   - `NroPrazoSecundarioItem` = `CA96.NroPrazoSecundario`
2. **`SELECT` final**: expõe essas 4 colunas + 2 rótulos legíveis + o prazo
   efetivamente aplicado no cálculo (ver §2).

## 2. Colunas de prazo adicionadas

| Coluna | Origem | Nível (documentação) | Observação |
|---|---|---|---|
| `NroPrazoMotivo` | `ca97.nroprazo` | `NmeTpoCaso` + `NmeMtvAtendimento` | `NULL` se o motivo não tem linha em `ca97` para esse tipo de caso |
| `NroPrazoSecundarioMotivo` | `ca97.nroprazosecundario` | idem | usado nos tipos de caso `148,159,20,11,155,157,10` (ver `REGRAS` em `aws_sla_os.md`) |
| `NroPrazoItem` | `ca96.nroprazo` | `NmeMtvAtendimentoItem` | `NULL` quando `NroMtvAtendimentoItem = 0` (motivo sem item) |
| `NroPrazoSecundarioItem` | `ca96.nroprazosecundario` | idem | — |
| `PrazoEmHoras` | `CASE StaPrazoEmHoras = 1` | `NmeMtvAtendimentoItem` | `'Sim'`/`'Não'`; só existe em `ca96` — sempre `'Não'` (via `NULL`) quando o item é 0, pois `ca97` não tem essa coluna |
| `TipoPrazo` | `CASE NroTpoPrazo = 1` | `NmeMtvAtendimentoItem` | `'Dias corridos'`/`'Dias úteis'`; mesma ressalva de `ca97` não ter essa coluna |
| `PrazoAplicado` | `NroPrazo` (mesclado, já existia internamente) | — | o prazo que a query **realmente usa** para calcular `Atraso`/`DataLimite`: `NroPrazoMotivo` quando `NroMtvAtendimentoItem = 0`, senão `NroPrazoItem` |
| `PrazoSecundarioAplicado` | `NroPrazoSecundario` (mesclado) | — | idem, para o prazo secundário |

**Regra de mescla (já existente na query original, só exposta agora)**:
`PrazoAplicado`/`PrazoSecundarioAplicado` = prazo de `ca97` (nível motivo) quando
`COALESCE(NroMtvAtendimentoItem, 0) = 0`; senão, prazo de `ca96` (nível item).

## 3. Schemas confirmados (Glue Data Catalog / AWS MCP, 2026-08-14)

| Tabela | Colunas relevantes | Não tem |
|---|---|---|
| `bronze.geap_ca97_motivo_atendimento` | `nromtvatendimento`, `nmemtvatendimento`, `nrotpocaso`, `nroprazo`, `nroprazosecundario` | `nrotpoprazo`, `staprazoemhoras` |
| `bronze.geap_ca96_motivo_atendimento_item` | `nromtvatendimentoitem`, `nmemtvatendimentoitem`, `nromtvatendimento`, `nrotpocaso`, `nroprazo`, `nroprazosecundario`, `staprazoemhoras`, `nrotpoprazo` | — |

> A execução de query no Athena (`athena:StartQueryExecution`) estava bloqueada
> por permissão nesta sessão (`AccessDeniedException`) — os schemas foram
> confirmados via `get-table` do Glue Data Catalog, mas a query **não foi
> validada via EXPLAIN nem executada** com dados reais. Rodar `EXPLAIN` antes do
> primeiro uso em produção.

## 4. Como usar

- Para ver o **prazo configurado** de um `NmeTpoCaso`/`NmeMtvAtendimento`/
  `NmeMtvAtendimentoItem` específico, agrupar (`GROUP BY`/`DISTINCT`) por essas 3
  colunas + `PrazoAplicado`/`PrazoSecundarioAplicado`/`TipoPrazo`/`PrazoEmHoras` —
  a combinação costuma ser 1:1 por linha de `ca97`/`ca96`, mas caso o mesmo motivo
  apareça com prazos diferentes entre casos, checar se há mais de uma versão
  vigente em `ca97`/`ca96` (não investigado nesta sessão, sem acesso a dados).
- Demais usos (SLA, atraso, status) — ver `aws_sla_os.md` §10, idêntico aqui.
- Sem filtro de data/contratado/UA — aplicar `WHERE` externo conforme a demanda.

## 5. Referências relacionadas

- `aws_sla_os.md` / `sql\aws_sla_os.sql` — query-base (mesmo cálculo de SLA, sem os prazos brutos expostos)
- `bronze\geap_ca97_motivo_atendimento` / `bronze\geap_ca96_motivo_atendimento_item` — sem `.md` próprio nesta pasta; schemas descritos em §3 acima
