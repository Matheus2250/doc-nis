# Query: Perfil de Beneficiários APS Digital (enquadramento IRON + resumo de saúde)

> Arquivo: `queries\Query's\AWS - Perfil APS digital.txt`
> Uso: montar o perfil de saúde dos beneficiários enquadrados na Atenção Primária à
> Saúde (APS) digital — une o enquadramento (A–E) do sistema IRON ao resumo de saúde
> (doenças, consumo, classificação de obesidade) e à data de captação, para avaliar
> há quanto tempo cada usuário está na APS.

---

## 1. Objetivo

A query lista, para cada usuário com enquadramento `A`–`E` na `iron_enquadramento`:

- o enquadramento e a competência;
- a estratificação atual do usuário;
- o conjunto de flags de `resumo_saude` (diabetes, hipertensão, cardiopatia, doença
  respiratória, asma/bronquite, renal, osteomuscular, dislipidemia, saúde mental,
  artrite, osteoporose, doença cerebrovascular, endócrino, consumo de álcool,
  atividade física, gordura trans, obesidade);
- `dias_desde_captacao` (dias desde a captação na APS até hoje) e `DtaCaptacao`
  (mês/ano da captação, formato `yyyy-MM`).

Permite responder: "qual o perfil clínico dos beneficiários da APS digital?",
"quais enquadramentos têm mais comorbidades?" e "há quanto tempo os usuários estão
sendo acompanhados (antiguidade da captação)?".

---

## 2. Fluxo geral (CTEs)

Sem CTEs — pipeline linear de 3 fontes:

```
bronze.iron_enquadramento IE (enquadramento A–E)
   │ LEFT JOIN bronze.iron_resumo_saude IRS ON IE.usuario_cod = IRS.usuario_cod
   │ LEFT JOIN bronze.geap_vw_beneficiario VW
   │     ON CAST(VW.NroCpfCliente AS VARCHAR) = IRS.usuario_cpf   (só filtro potencial)
   ▼
SELECT DISTINCT: perfil + dias_desde_captacao + DtaCaptacao
WHERE IE.enquadramento IN ('A','B','C','D','E')
   + filtros comentados (competencia, captação, situação)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_enquadramento` | bronze | Enquadramento APS do usuário (A–E) por competência | — |
| `iron_resumo_saude` | bronze | Resumo de saúde do usuário (flags de comorbidades, captação) | — |
| `geap_vw_beneficiario` | bronze | Beneficiário (CPF) — join atualmente **sem efeito** (nenhuma coluna usada; serve a um filtro comentado) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Enquadramento × resumo | `IE.usuario_cod = IRS.usuario_cod` |
| Resumo × beneficiário | `CAST(VW.NroCpfCliente AS VARCHAR) = IRS.usuario_cpf` (cast de CPF p/ texto) |

---

## 5. Detalhamento (estágios)

1. **`iron_enquadramento` (IE)** — base da consulta; filtra `enquadramento IN ('A','B','C','D','E')`.
2. **`iron_resumo_saude` (IRS)** — LEFT JOIN por `usuario_cod`; fornece as 17 flags `resumosaude_*`, `usuario_estratificacao_atual`, `usuario_dt_captacao_aps` e `usuario_cpf`.
3. **`geap_vw_beneficiario` (VW)** — LEFT JOIN por CPF; **nenhuma coluna é selecionada** — o join só tem efeito se o filtro comentado `VW.Situacao = 'Ativo'` for ativado.
4. **Derivações**:
   - `dias_desde_captacao = date_diff('day', IRS.usuario_dt_captacao_aps, current_date)`.
   - `DtaCaptacao = format_datetime(CAST(IRS.usuario_dt_captacao_aps AS TIMESTAMP), 'yyyy-MM')`.
5. `SELECT DISTINCT` no final (dedupe das combinações).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `IE.enquadramento IN ('A','B','C','D','E')` | WHERE | hardcoded — enquadramentos válidos da APS |
| `--AND IE.competencia = '202602'` | comentado | restringir a uma competência específica (sem ele, todas as competências) |
| `--AND IRS2.usuario_dt_captacao_aps is not null` | comentado | **bug latente**: a alias `IRS2` não existe na query — descomentar quebra a execução (deveria ser `IRS.usuario_dt_captacao_aps`) |
| `--AND VW.Situacao = 'Ativo'` | comentado | ativa o uso do join com `geap_vw_beneficiario` (só beneficiários ativos) |

---

## 7. Regras de negócio

- **Enquadramento**: apenas `A`–`E` (A = menor risco/maior autonomia; E = maior complexidade — sem documentação oficial no repositório).
- `dias_desde_captacao` **não considera feriados/fins de semana** (dias corridos).
- `usuario_dt_captacao_aps` NULL → `dias_desde_captacao` e `DtaCaptacao` NULL (só o filtro comentado exclui essas linhas).
- As flags `resumosaude_*` são booleanas (1/0 ou S/N conforme o schema da IRON — sem documentação própria no repositório; validar os valores na fonte).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `usuario_cod` | Código do usuário (chave IRON) |
| `usuario_estratificacao_atual` | Estratificação de risco atual do usuário |
| `enquadramento`, `competencia` | Enquadramento APS (A–E) e competência da carga |
| `resumosaude_*` (17 colunas) | Flags de comorbidades/consumo (diabetes, hipertensão, ...) |
| `dias_desde_captacao` | Dias corridos desde a captação na APS até a data atual |
| `DtaCaptacao` | Mês/ano da captação (yyyy-MM) |

---

## 9. Cuidados e limitações

1. **Sem filtro de competência** (comentado): um usuário pode aparecer em várias linhas (uma por competência de enquadramento); para perfil atual, descomente `IE.competencia = '202602'` (ajustando o valor).
2. **Comentário `IRS2` quebrado**: ativar o filtro de captação exige corrigir a alias para `IRS.usuario_dt_captacao_aps IS NOT NULL`.
3. **Join com `VW` sem efeito atual**: só deixa de ser inócuo quando `VW.Situacao = 'Ativo'` for ativado — e, nesse caso, vira um filtro (linhas sem beneficiário ativo somem).
4. **Cast de CPF**: `CAST(VW.NroCpfCliente AS VARCHAR)` precisa casar exatamente com `usuario_cpf` (zeros à esquerda, máscara) — CPFs com formatação diferente não casam.
5. **Sem documentação do schema IRON** (`iron_enquadramento`/`iron_resumo_saude`) no repositório: os valores das flags (`resumosaude_*`) e da estratificação devem ser validados na origem.
6. `current_date` é UTC do Athena — a contagem de dias pode diferir em 1 dia do fuso local.

---

## 10. Como usar numa demanda

1. Rode como está para obter todas as competências; ou descomente `IE.competencia = '2026XX'` para fixar o mês da demanda.
2. Para trabalhar só com captados, descomente o filtro corrigindo a alias: `AND IRS.usuario_dt_captacao_aps IS NOT NULL`.
3. Para restringir a beneficiários ativos, descomente `AND VW.Situacao = 'Ativo'`.
4. Leia o resultado: agrupe por `enquadramento` × flags de doença para perfis; use `dias_desde_captacao` para antiguidade (ex.: captados há < 30 dias vs. > 1 ano).

---

## 11. Referências relacionadas

- `relações\integracao_iron.md` — contexto da integração IRON (origem dos dados de enquadramento)
- `prata\beneficiarios_iron.md`, `prata\iron_pessoa.md` — camadas prata do domínio IRON (pessoas/beneficiários)
