# Query: Consultas IRON (PA + Agendamentos)

> Arquivo: `queries\Query's\AWS - Consultas IRON.txt`
> Uso: consolidar as **consultas concluídas** da plataforma IRON — atendimentos de
> programa (PA) e agendamentos — vinculadas ao beneficiário GEAP, com profissional,
> especialidade, NPS e cabine, para análises de utilização da APS IRON.

---

## 1. Objetivo

Une duas fontes de consultas da plataforma IRON num único resultado:

| Fonte | Tabela | Colunas |
|---|---|---|
| Atendimentos PA | `bronze.iron_pa` | `pa_*` |
| Agendamentos | `bronze.iron_agendamento` | `agendamento_*` |

Ambas são ligadas ao cadastro GEAP pelo CPF (via `iron_resumo_saude`) e filtradas por
status `'Completed'` a partir de 202401. Permite responder: "quantas consultas cada
beneficiário fez no IRON?", "com quais profissionais/especialidades?", "qual a nota (NPS)
e cabine", mês a mês.

---

## 2. Fluxo geral (estágios)

```
bronze.iron_pa (PA) ── LEFT JOIN iron_resumo_saude (usuario_cod)
   INNER JOIN prata.beneficiario (CPF 11 dígitos)
   WHERE pa_status = 'Completed' AND ano_mes >= '202401'
   → bloco 1 ('PA' como programa_tipo)

UNION

bronze.iron_agendamento (AG) ── LEFT JOIN iron_resumo_saude (usuario_cod)
   INNER JOIN prata.beneficiario (CPF 11 dígitos)
   WHERE agendamento_status = 'Completed' AND ano_mes >= '202401'
   → bloco 2 (programa_tipo do agendamento)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_pa` | bronze | Consultas de atendimento PA (bloco 1) | — |
| `iron_agendamento` | bronze | Agendamentos de consulta (bloco 2) | — |
| `iron_resumo_saude` | bronze | Ponte `usuario_cod` → CPF (2 ocorrências) | — |
| `beneficiario` | prata | Cadastro GEAP: `nroinscricao`, `seqcliente`, `nrocpfcliente` | — |

---

## 4. Chaves de junção

| Relação | Chave | Observação |
|---|---|---|
| PA/Agendamento × resumo | `usuario_cod` | LEFT JOIN (CPF pode faltar) |
| Resumo × beneficiário | `CAST(IRS.usuario_cpf AS VARCHAR) = LPAD(CAST(CAST(VW.nrocpfcliente AS BIGINT) AS VARCHAR), 11, '0')` | INNER JOIN — CPF 11 dígitos |

---

## 5. Detalhamento (estágios)

- **Bloco 1 (PA)**: consultas de `iron_pa` concluídas desde 202401; `programa_tipo` é a
  constante `'PA'`; profissional vem de `profissional_tipo`; NPS de `pa_avaliacao_nota`.
- **Bloco 2 (Agendamento)**: agendamentos concluídos desde 202401; `programa_tipo` vem de
  `agendamento_programa_tipo` (com `TRANSLATE` de acentos); profissional de
  `agendamento_especialidade`.
- **Ponte**: `iron_resumo_saude` (LEFT) resolve o CPF; `beneficiario` (INNER) garante que
  só entram consultas de quem existe no cadastro GEAP — a matrícula é montada como
  `NroInscricao-SeqCliente`.
- **`UNION`** (não `UNION ALL`): elimina linhas idênticas entre os dois blocos.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `pa_status = 'Completed'` | bloco 1 | hardcoded |
| `date_format(pa_dt_registro, '%Y%m') >= '202401'` | bloco 1 | hardcoded — desde 2024-01 |
| `agendamento_status = 'Completed'` | bloco 2 | hardcoded |
| `date_format(agendamento_dt_consulta, '%Y%m') >= '202401'` | bloco 2 | hardcoded |
| `usuario_cod`, `cpf_iron`, `cpf_geap` | comentados | colunas de conferência disponíveis para descomentar |

---

## 7. Regras de negócio

- **`TRANSLATE`** remove acentos de profissional/especialidade/programa (mapa completo de
  acentos pt-BR).
- **`Matricula`**: `CONCAT(NroInscricao,'-',SeqCliente)`.
- **Datas**: `dt_consulta` formatada `dd/MM/yyyy`; `ano_mes` como `yyyyMM` (string).
- **`NPS`**: nota de avaliação (`pa_avaliacao_nota` / `agendamento_avaliacao_nota`).
- **`programa_tipo`**: `'PA'` fixo no bloco 1; valor do agendamento (sem acentos) no bloco 2.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | `NroInscricao-SeqCliente` (beneficiário GEAP) |
| `codigoconsulta` | Código da consulta na origem (`pa_cod` / `agendamento_cod`) |
| `status` | Status na origem (sempre `Completed` no resultado) |
| `dt_consulta` | Data da consulta (dd/MM/yyyy) |
| `ano_mes` | Período (yyyyMM) |
| `profissional` | Profissional (sem acentos) |
| `especialidade` | Especialidade (sem acentos) |
| `programa_tipo` | `PA` ou programa do agendamento |
| `NPS` | Nota de avaliação |
| `CABINE` | Cabine do atendimento |

---

## 9. Cuidados e limitações

1. **INNER JOIN com `beneficiario`** exclui consultas de CPFs sem cadastro GEAP (ou com
   CPF fora do formato 11 dígitos) — subestima o total de consultas IRON.
2. **Cast duplo de CPF**: `CAST(nrocpfcliente AS BIGINT)` pode falhar se houver CPF com
   máscara/pontos no cadastro (cast inválido → linha perdida).
3. **`LEFT JOIN iron_resumo_saude` + INNER JOIN beneficiario**: na prática o INNER domina;
   consulta sem registro em `iron_resumo_saude` cai fora.
4. **`UNION` deduplica**: se uma consulta existir nos dois blocos com colunas iguais,
   aparece 1 vez (comportamento desejado ou não — confirmar).
5. **Sem janela superior**: `>= '202401'` vai até a data atual da base — custo cresce com
   o tempo; adicionar limite superior quando a demanda for pontual.
6. **Colunas de conferência comentadas** (`usuario_cod`, `cpf_iron`, `cpf_geap`):
   descomentar para validar o match de CPF.
7. **`iron_*` sem documentação** em `bronze\` — semântica das colunas inferida do SQL.

---

## 10. Como usar numa demanda

1. Rode como está para todas as consultas IRON concluídas desde 2024-01.
2. Filtre por `Matricula`, `ano_mes`, `programa_tipo` ou `especialidade` fora da query.
3. Para conferir o vínculo CPF, descomente `cpf_iron`/`cpf_geap` (e `usuario_cod`).
4. `SUM`/`COUNT` por `Matricula` responde "quantas consultas por beneficiário".
5. Use `NPS` para análises de satisfação por especialidade/cabine.

---

## 11. Referências relacionadas

- `bronze\README.md` — domínio `iron_*` (10 tabelas, ainda não documentado)
- `relações\integracao_iron.md` — junções do ecossistema Iron
- `prata\beneficiario.md` — cadastro de beneficiários (chave `nroinscricao`/`nrocpfcliente`)
- `queries\aws_inscricao_aps_mailing.md` — mailing de inscritos IRON (complementa a análise)
