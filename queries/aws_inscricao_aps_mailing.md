# Query: Inscrição em APS para Mailing (SÍRIO / IRON / AMPARO)

> Arquivo: `queries\Query's\AWS - INSCRIÇÃO APS MAILLING.txt`
> Uso: gerar o **mailing** de beneficiários ativos inscritos em programas de Atenção
> Primária à Saúde, identificando o programa (SÍRIO, IRON ou AMPARO), conflitos de
> inscrição e dados de contato (e-mail, celular).

---

## 1. Objetivo

Une três fontes de inscrição em APS com o cadastro de beneficiários (`geap_vw_beneficiario`):

| Programa | Origem | Definição |
|---|---|---|
| **AMPARO** | `geap_pr491_atencao_primaria_saude` | `NroContratado = 21102864` |
| **SÍRIO** | `geap_pr491_atencao_primaria_saude` | `NroContratado IN (23029196, 21007853)` |
| **IRON** | `iron_enquadramento` + `iron_resumo_saude` | enquadramento A–E na última competência |

O resultado permite responder: "quem está inscrito em APS e em qual programa?",
"existem beneficiários em mais de um programa (conflito)?", e fornece contatos
(CPF, e-mail, celular) para envio de comunicação.

---

## 2. Fluxo geral (CTEs)

```
geap_pr491_atencao_primaria_saude ──┬─ NroContratado IN (21102864)          → APS_AMPARO (cpf)
                                    └─ NroContratado IN (23029196,21007853) → APS_SIRIO (cpf)

iron_enquadramento (competência = MAX; enquadramento A–E)
   JOIN iron_resumo_saude (usuario_cod)                                     → APS_IRON (cpf_aps,
                                                                              DtaInscricaoIron,
                                                                              enquadramento)
geap_vw_beneficiario (VW) ── LEFT JOIN APS_SIRIO / APS_AMPARO / APS_IRON (por CPF)
   WHERE Situacao = 'Ativo' AND APS <> 'NÃO'
   → SELECT DISTINCT (matrícula, contatos, APS, APS_CONFLITOS)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_pr491_atencao_primaria_saude` | bronze | Inscrições de APS por contratado (SÍRIO e AMPARO) | — |
| `iron_enquadramento` | bronze | Enquadramento IRON por competência (filtro A–E, competência mais recente) | — |
| `iron_resumo_saude` | bronze | CPF e data de captação na APS IRON (ponte `usuario_cod` ↔ CPF) | — |
| `geap_vw_beneficiario` | bronze | Cadastro de beneficiários (driver da saída: situação, contatos) | — |

---

## 4. Chaves de junção

| Relação | Chave | Observação |
|---|---|---|
| IRON × resumo | `IE.usuario_cod = IRS2.usuario_cod` | |
| VW × SÍRIO/AMPARO | `CAST(VW.NroCpfCliente AS VARCHAR) = cpf` | CPF sem padronização |
| VW × IRON | `LPAD(CAST(VW.NroCpfCliente AS VARCHAR),11,'0') = cpf_aps` | CPF com zero à esquerda (11 dígitos) |

---

## 5. Detalhamento (CTE a CTE)

- **`APS_AMPARO`**: CPFs distintos de `geap_pr491` com `NroContratado IN (21102864)`
  (cast de `UserCpf` para varchar).
- **`APS_SIRIO`**: idem, com `NroContratado IN (23029196, 21007853)`.
- **`APS_IRON`**: junta `iron_enquadramento` × `iron_resumo_saude` (via `usuario_cod`),
  na competência **mais recente** (`MAX(competencia)`) e com `enquadramento IN ('A','B','C','D','E')`.
  Traz a data de captação (`usuario_dt_captacao_aps`) e o enquadramento.
- **SELECT final**: beneficiários ativos (`Situacao = 'Ativo'`) com pelo menos uma
  inscrição (`APS <> 'NÃO'`); o CASE de prioridade define o programa exibido.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroContratado IN (21102864)` | CTE `APS_AMPARO` | hardcoded — contratado do AMPARO |
| `NroContratado IN (23029196, 21007853)` | CTE `APS_SIRIO` | hardcoded — contratados do SÍRIO |
| `IE.competencia = (SELECT MAX(competencia) FROM iron_enquadramento)` | CTE `APS_IRON` | dinâmico — última competência disponível |
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `APS_IRON` | hardcoded |
| `VW.Situacao = 'Ativo'` | WHERE | hardcoded |
| `APS <> 'NÃO'` | WHERE | hardcoded — descarta sem inscrição |

---

## 7. Regras de negócio

- **`APS`** (CASE, por prioridade): `SÍRIO` > `IRON` > `AMPARO` > `NÃO` — um beneficiário
  inscrito em vários programas é classificado pelo primeiro da ordem.
- **`APS_CONFLITOS`**: `'ConflitoSirio'` se SÍRIO + IRON; `'ConflitoAmparo'` se AMPARO +
  IRON; senão `'Não'`. (Não há flag de conflito SÍRIO × AMPARO.)
- **`Matricula`**: `CONCAT(NroInscricao, '-', SeqCliente)`.
- **`Email`**: `LOWER(COALESCE(email, Email2))`.
- **`Celular`**: `COALESCE(NroCelular1, NroCelular2, NroResidencial1, NroResidencial2)`.
- **`DtaInscricaoFisica`**: sempre `NULL` (placeholder — comentário no SQL indica que o
  CTE do SÍRIO não possui esse dado).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | `NroInscricao-SeqCliente` |
| `NroCpfCliente`, `NmeCliente` | CPF e nome do beneficiário |
| `DtaInscricaoFisica` | Sempre NULL (placeholder) |
| `DtaInscricaoIron` | Data de captação na APS IRON |
| `SglSexo`, `idadeatual`, `DtaNascimento`, `UFProprietaria` | Perfil do beneficiário |
| `Email` | E-mail (minúsculas) |
| `Celular` | Primeiro telefone disponível (celular → residencial) |
| `APS` | SÍRIO / IRON / AMPARO / NÃO |
| `APS_CONFLITOS` | ConflitoSirio / ConflitoAmparo / Não |

---

## 9. Cuidados e limitações

1. **Formato de CPF inconsistente entre fontes**: SÍRIO/AMPARO casam por `CAST(... AS
   VARCHAR)` sem padronização; IRON usa `LPAD(...,11,'0')`. CPF com máscara (pontos,
   traço) ou com menos de 11 dígitos pode falhar o match — validar contra a fonte.
2. **`DtaInscricaoFisica` é sempre NULL**: não existe coluna correspondente para o SÍRIO;
   se a demanda precisar, buscar em outra fonte.
3. **`MAX(competencia)`** depende do dado disponível no bronze: se a competência mais
   recente estiver incompleta, a base IRON fica parcial.
4. **Conflito SÍRIO × AMPARO não é sinalizado** (só há `ConflitoSirio`/`ConflitoAmparo`
   envolvendo IRON).
5. **`geap_pr491` e `geap_vw_beneficiario`** sem documentação própria em `bronze\`
   (fora do escopo documentado) — comportamento inferido do SQL.

---

## 10. Como usar numa demanda

1. Rode como está para obter o mailing completo de APS (ativos, com contato).
2. Para mailing de um programa só, filtre por `APS` (ex.: `WHERE APS = 'IRON'`) fora da query.
3. Conflitos aparecem em `APS_CONFLITOS` — decidir a prioridade de contato (o CASE já
   prioriza SÍRIO > IRON > AMPARO).
4. Se a competência IRON desejada não for a mais recente, troque a subquery `MAX(competencia)`.

---

## 11. Referências relacionadas

- `bronze\README.md` — visão geral (domínio `iron_*` com 10 tabelas, ainda não documentado)
- `relações\integracao_iron.md` — junções do ecossistema Iron com o cadastro GEAP
- `prata\beneficiario.md` — cadastro de beneficiários (alternativa à `geap_vw_beneficiario`)
- `prata\v1_geap_base_beneficiario.md` — base de beneficiários (v1)
