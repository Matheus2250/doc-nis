# Query: Total de Beneficiários APS por UF (Sírio, IRON, Amparo)

> Arquivo: `queries\Query's\AWS - Total beneficiários APS.txt`
> Uso: contar beneficiários ativos captados nas **operadoras de APS** (Sírio,
> IRON e Amparo), por UF proprietária, com sinalização de conflitos (mesmo CPF
> em duas operadoras).

---

## 1. Objetivo

Cruzando a carteira ativa (`geap_vw_beneficiario`) com as bases de captação de
três operadoras de APS, a query marca cada beneficiário com o flag `APS` e
contabiliza por UF:

| Operadora | Fonte | Critério |
|---|---|---|
| **Sírio** | `geap_pr491_atencao_primaria_saude` | `NroContratado IN (23029196, 21007853)` (DF e SP) |
| **Amparo** | `geap_pr491_atencao_primaria_saude` | `NroContratado IN (21102864)` |
| **IRON** | `iron_enquadramento` + `iron_resumo_saude` | última competência, `enquadramento IN ('A'..'E')` |

O resultado permite responder:
- "Quantos beneficiários ativos estão em cada operadora de APS, por UF?"
- "Há CPF em mais de uma operadora (conflito)? Quantos?"
- "Qual operadora tem maior capilaridade por UF?"

---

## 2. Fluxo geral (CTEs)

```
geap_pr491_atencao_primaria_saude          iron_enquadramento + iron_resumo_saude
   ├─ NroContratado=21102864 → APS_AMPARO     │ última competência, enquad A–E
   └─ NroContratado IN (23029196,21007853)    └─► APS_IRON (cpf, dt captação, enquadramento)
        → APS_SIRIO
                 │
                 ▼
   geap_vw_beneficiario (Situacao='Ativo')
        LEFT JOIN APS_SIRIO / APS_AMPARO / APS_IRON   (por CPF)
                 │
                 ▼
        BASE: Matricula, UFProprietaria, APS (CASE de prioridade), APS_CONFLITOS
                 │
                 ▼
   SELECT COUNT(Matricula) ... GROUP BY UFProprietaria, APS, APS_CONFLITOS
                 │
                 ▼
        WHERE APS <> 'NÃO'  (só captados)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_pr491_atencao_primaria_saude` | bronze | Base de captação APS (Sírio e Amparo), por `NroContratado`/`UserCpf` | — |
| `iron_enquadramento` | bronze | Enquadramento IRON por competência (filtro A–E, última competência) | — |
| `iron_resumo_saude` | bronze | Resumo do usuário IRON: `usuario_cod` ↔ `usuario_cpf`, data de captação | — |
| `geap_vw_beneficiario` | bronze | Carteira de beneficiários (base do cruzamento) | — |

> Tabelas `geap_pr491_*`, `iron_*` (bronze) e `geap_vw_beneficiario` sem
> documentação própria; contexto Iron em `relações\integracao_iron.md`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Enquadramento × resumo IRON | `IE.usuario_cod` → `IRS2.usuario_cod` |
| Carteira × APS (Sírio/Amparo) | `CAST(VW.NroCpfCliente AS VARCHAR)` = `cpf` |
| Carteira × APS (IRON) | `CAST(VW.NroCpfCliente AS VARCHAR)` = `cpf_aps` |

> Junções por **CPF em VARCHAR** — sem normalização de zeros à esquerda (ver
> cuidados; a query IRON usa `LPAD(...,11,'0')` por esse motivo).

---

## 5. Detalhamento (CTE a CTE)

### `APS_AMPARO` / `APS_SIRIO`
- `SELECT DISTINCT CAST(UserCpf AS VARCHAR) AS cpf` da `geap_pr491_atencao_primaria_saude`,
  filtrados por `NroContratado` (Amparo: `21102864`; Sírio: `23029196`, `21007853`).
- Produzem apenas a lista de CPFs da operadora.

### `APS_IRON`
- `iron_enquadramento IE JOIN iron_resumo_saude IRS2 ON IE.usuario_cod = IRS2.usuario_cod`.
- Filtros: `IE.competencia = (SELECT MAX(competencia) FROM iron_enquadramento)`
  (sempre a **última competência disponível**) e `enquadramento IN ('A','B','C','D','E')`.
- Traz `cpf_aps`, `DtaInscricaoIron` e `enquadramento`.

### `BASE`
- `geap_vw_beneficiario` (somente `Situacao = 'Ativo'`) com 3 LEFT JOINs por CPF.
- `Matricula` = `NroInscricao-SeqCliente`; `UFProprietaria` da carteira.
- Flag `APS` por **prioridade** (1ª condição vence): `SÍRIO` > `IRON` > `AMPARO` > `NÃO`.
- Flag `APS_CONFLITOS`: `ConflitoSirio` (Sírio ∩ IRON), `ConflitoAmparo` (Amparo ∩ IRON), senão `Não`.

### `SELECT` final
- `COUNT(Matricula)` agrupado por `UFProprietaria`, `APS`, `APS_CONFLITOS`,
  filtrando `APS <> 'NÃO'`, ordenado por UF e operadora.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroContratado IN (21102864)` | CTE `APS_AMPARO` | **hardcoded** — Amparo |
| `NroContratado IN (23029196, 21007853)` | CTE `APS_SIRIO` | **hardcoded** — Sírio DF e SP |
| `IE.competencia = (SELECT MAX(competencia) ...)` | CTE `APS_IRON` | dinâmico (última competência) |
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `APS_IRON` | **hardcoded** |
| `VW.Situacao = 'Ativo'` | CTE `BASE` | **hardcoded** — carteira ativa |
| `APS <> 'NÃO'` | SELECT final | **hardcoded** — exclui não captados |

---

## 7. Regras de negócio

- **Prioridade do flag APS**: beneficiário nas bases Sírio e Amparo ao mesmo
  tempo é marcado como `SÍRIO` (o CASE de conflitos **não** captura o par
  Sírio × Amparo — ver cuidados).
- **Conflito** só é sinalizado quando IRON coincide com Sírio (`ConflitoSirio`)
  ou com Amparo (`ConflitoAmparo`).
- **Contagem**: `COUNT(Matricula)` conta uma linha por beneficiário da `BASE`
  (a deduplicação de CPF é feita dentro dos CTEs de APS com `DISTINCT`).
- A "última competência" do enquadramento é resolvida por subquery `MAX`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | Contagem de beneficiários (`COUNT`) — nome confuso: é a contagem |
| `UFProprietaria` | UF da carteira |
| `APS` | Operadora marcada: `SÍRIO` / `IRON` / `AMPARO` |
| `APS_CONFLITOS` | `ConflitoSirio`, `ConflitoAmparo` ou `Não` |

---

## 9. Cuidados e limitações

1. **CPF sem normalização**: `CAST(NroCpfCliente AS VARCHAR)` comparado direto com
   `UserCpf` — CPFs com zeros à esquerda divergentes geram sub/sobrecontagem
   (a query IRON `aws_tipos_de_evento_iron` usa `LPAD` para evitar isso).
2. **Conflito Sírio × Amparo invisível**: beneficiário nas duas bases aparece
   só como `SÍRIO`, sem flag de conflito — o CASE de conflitos só testa IRON.
3. **`APS_IRON` não é `DISTINCT` por CPF**: se um `usuario_cod` tiver vários
   registros na última competência, pode duplicar linhas da BASE (o LEFT JOIN
   multiplica); mitigado parcialmente pelo agrupamento final — conferir se o
   `MAX(competencia)` + join por `usuario_cod` é 1:1.
4. **`geap_pr491` pode ter mais de um registro por CPF** (ex.: mudança de
   contratado) — o `DISTINCT` dos CTEs resolve, mas `DtaInscricao` seria perdida
   (aqui nem é selecionada).
5. **Sem volume real conhecido** das tabelas envolvidas.

---

## 10. Como usar numa demanda

1. Rode direto para o quadro atual: total por UF × operadora × conflito.
2. Para incluir outra operadora/contratado: duplique o padrão de CTE
   (`SELECT DISTINCT UserCpf ... WHERE NroContratado IN (...)`) e adicione o
   LEFT JOIN + os `WHEN` nos CASEs `APS`/`APS_CONFLITOS`.
3. Para total geral, remova `UFProprietaria` do `GROUP BY`.
4. Para detalhar (nome, matrícula), retire o `GROUP BY` e selecione colunas da `BASE`.

---

## 11. Referências relacionadas

- `relações\integracao_iron.md` — relações do domínio Iron (enquadramento/resumo)
- `prata\beneficiarios_iron.md`, `prata\iron_pessoa.md` — visões Iron na prata
- `queries\aws_tipos_de_eventos_aps_geral.md` — mesma população, por evento
- `prata\beneficiario.md` — cadastro de beneficiários
