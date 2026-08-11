# Query: Enquadramento APS IRON por Beneficiário (competência)

> Arquivo: `queries\Query's\AWS - Enquadramento APS IRON.txt`
> Uso: listar **1 linha por beneficiário** com o enquadramento IRON (A–E) numa
> competência, validando se o beneficiário estava ativo ou cancelado no GEAP na época.

---

## 1. Objetivo

Junta o enquadramento IRON (`iron_enquadramento`, competência `202603`) com o cadastro
`geap_vw_beneficiario` e resolve duplicidades de cadastro (um CPF pode ter vários
registros/inscrições) escolhendo o registro mais plausível:

- prioriza quem **não tem cancelamento**;
- entre cancelados, o cancelamento mais recente;
- por fim, a inscrição mais recente (`dtainscricao DESC`).

Além disso valida o status: `Cancelado` se o cancelamento ocorreu **≥ 2 meses antes** da
competência; senão `Ativo`. Permite responder: "quem está enquadrado na competência X e
qual o enquadramento (A–E)?", "o beneficiário estava ativo no GEAP nessa competência?".

---

## 2. Fluxo geral (CTEs)

```
iron_enquadramento (competencia = '202603', enquadramento A–E)
   JOIN geap_vw_beneficiario (CPF = CPF 11 dígitos)
   → ROW_NUMBER por CPF (sem cancelamento 1º, cancelamento mais recente, inscrição mais recente)
   → status_validacao (Cancelado se dtacancelamento ≥ 2 meses antes da competência)
SELECT * WHERE ordem = 1
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_enquadramento` | bronze | Enquadramento A–E por competência (driver) | — |
| `geap_vw_beneficiario` | bronze | Cadastro: CPF, inscrição, cancelamento, situação | — |

---

## 4. Chaves de junção

| Relação | Chave | Observação |
|---|---|---|
| Enquadramento × cadastro | `CAST(IE.usuario_cpf AS VARCHAR) = LPAD(CAST(vw.NroCpfCliente AS VARCHAR),11,'0')` | CPF 11 dígitos |

---

## 5. Detalhamento (CTE a CTE)

- **`Albertinho`**: enquadramentos A–E da competência `202603` com todos os registros de
  cadastro correspondentes, mais:
  - `ordem`: `ROW_NUMBER() PARTITION BY NroCpfCliente` ordenando por (sem cancelamento
    primeiro), `COALESCE(dtacancelamento,'9999-12-31') DESC`, `dtainscricao DESC`;
  - `status_validacao`: CASE de cancelamento vs. competência (regra dos 2 meses);
  - colunas de contexto (`situacaogeap`, `dtacancelamento`, `dtainscricao`).
- **SELECT final**: `WHERE ordem = 1` — um registro por CPF.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `IE.competencia = '202603'` | CTE `Albertinho` | **hardcoded** — trocar por competência |
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `Albertinho` | hardcoded |
| `ordem = 1` | WHERE final | hardcoded — 1 linha por CPF |
| `LPAD(CAST(vw.NroCpfCliente AS VARCHAR),11,'0') = '41755855168'` | comentado | conferência de um CPF específico |

---

## 7. Regras de negócio

- **`ordem`**: registros sem `dtacancelamento` vêm primeiro; cancelados são ordenados do
  cancelamento mais recente para o mais antigo; empate resolve por inscrição mais recente.
- **`status_validacao`**: `'Cancelado'` se `dtacancelamento IS NOT NULL` **e** a diferença
  em meses entre o cancelamento e a competência (`date_parse('%Y%m')`) for **≥ 2**; senão
  `'Ativo'`. Regra: cancelamento a partir de 2 meses antes da competência invalida o
  enquadramento.
- **`Matricula`**: `CONCAT(NroInscricao,'-',SeqCliente)`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | `NroInscricao-SeqCliente` |
| `ordem` | Sempre 1 no resultado (row number do registro escolhido) |
| `dtainscricao`, `nmecliente`, `NroCpfCliente` | Cadastro |
| `competencia`, `enquadramento` | Competência IRON e enquadramento (A–E) |
| `status_validacao` | `Ativo` / `Cancelado` (regra dos 2 meses) |
| `situacaogeap` | Situação no cadastro GEAP (campo original) |
| `dtacancelamento` | Data de cancelamento (NULL se ativo) |

---

## 9. Cuidados e limitações

1. **Competência hardcoded `'202603'`** — a query precisa ser editada a cada competência
   (diferente do `MAX(competencia)` usado em outras queries IRON).
2. **`date_diff('month', ...)`** conta meses de calendário de forma aproximada (dia a dia
   não é considerado) — cancelamentos "quase 2 meses" podem classificar de um lado ou de
   outro.
3. **`situacaogeap` é campo original** e pode não refletir a competência (é o estado
   atual do cadastro); a validação de verdade é `status_validacao`.
4. **CPF 11 dígitos**: o JOIN exige CPF sem máscara nos dois lados; CPF com formatação
   diferente não casa (depende da qualidade dos dados `iron_enquadramento`).
5. **Um CPF com múltiplas matrículas**: a query escolhe 1 registro — o enquadramento é por
   `usuario_cpf`, mas o cadastro pode ter inscrições distintas.

---

## 10. Como usar numa demanda

1. Troque `IE.competencia = '202603'` pela competência da demanda.
2. Rode como está para a lista 1×1 de enquadrados com status validado.
3. Use `status_validacao = 'Cancelado'` para filtrar enquadramentos de beneficiários que
   já saíram do plano (≥2 meses antes da competência).
4. Para conferir um caso específico, descomente o filtro de CPF.

---

## 11. Referências relacionadas

- `bronze\README.md` — domínio `iron_*` (10 tabelas, ainda não documentado)
- `relações\integracao_iron.md` — junções do ecossistema Iron
- `prata\beneficiario.md` — cadastro de beneficiários (contexto `nroinscricao`)
- `queries\aws_inscricao_aps_mailing.md` — outra visão de inscritos IRON (mailing)
