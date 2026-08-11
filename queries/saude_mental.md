# Query: Base de Saúde Mental — eventos de faturamento classificados (CID F, terapias PSI, CBO)

> Arquivo: `queries\Query's\Saúde Mental.txt`
> Uso: extrair do faturamento consolidado os eventos de **saúde mental** — por CID F00–F99,
> terapias do grupo SIP 30 com "PSI" na descrição e CBOs específicos — e enriquecê-los com
> classificação de tipo de evento (consulta, terapia, exame, PGC, oncologia, imunoterapia,
> internação), tipo de internação, diárias, tipo de assistência e acomodação.

---

## 1. Objetivo

A query monta a base de análise de saúde mental: todas as linhas de faturamento
(`faturamento_consolidado`) dos anos 2024–2025 que atendam a **pelo menos um** dos
três critérios de saúde mental:

- **CID**: `CodCid1` começa com `F` + 2 dígitos (`^F[0-9]{2}` → F00–F99);
- **Terapia**: serviço do grupo SIP 30 (terapias) com "PSI" no nome/descrição
  (`nmeservico LIKE '%PSI%'`), **exceto** os 12 serviços de TEA;
- **CBO executante**: `nrocboexecutante IN (251510, 225133)`.

Sobre essa base, a query classifica cada evento (TpoEvento/TpoExame), marca o tipo
de assistência, internação (psiquiátrica/domiciliar/hospitalar), diárias, acomodação
e normaliza o caráter do atendimento. Isso permite responder, por exemplo:

- "Quantos eventos de saúde mental por tipo (consulta eletiva/urgência, terapias TEA
  e não-TEA, PGC, exames, internações)?"
- "Qual o perfil assistencial: ODONTOLOGIA vs MÉDICO-HOSPITALAR?"
- "Qual o volume de diárias e a acomodação das internações psiquiátricas?"
- "Quanto do total é oncologia/imunoterapia dentro do corte de saúde mental?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado (período anomes 202501–202603)
│
├─ CTE INTERNACAO: NroTpoGsp = 11 (internações) → classifica TpoInt
│     (Psiquiátrica | Domiciliar | Hospitalar)   [exclui serviço 97950017]
│      └─ INTERNACAO_GSP: DISTINCT autorizacao, nrogsp, TpoInt
│
├─ CTE Imuno: autorizações com 14 serviços de imunoterapia
├─ CTE Onco:  autorizações cujo serviço tem NroSubGrpSip IN (3030,3035,8102,8103,8104)
│
SELECT final
├─ faturamento_consolidado F (WHERE dtaatendimento ∈ 2024–2025 + corte SM)
├─ LEFT JOIN INTERNACAO_GSP (nrogsp)  → TpoInt
├─ LEFT JOIN Imuno / Onco (autorizacao) → flags de imunoterapia/oncologia
├─ LEFT JOIN geap_ps01_servico (NroServico) → PS50 (subgrupo) → PS49 (grupo SIP)
└─ gera: CaraterAtendimento, saude_mental, TpoEvento, TpoExame,
         TpoAssistencia, Diarias, Acomodacao
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Base de eventos (F, e CTEs INTERNACAO/Imuno/Onco) | — |
| `geap_ps01_servico` | bronze | Catálogo do serviço: `NroSubGrpSip` (usado em Onco e no SELECT) | — |
| `geap_ps50_sub_grupo_sip` | bronze | Ponte `NroSubGrpSip` → `NroGrpSIP` | — |
| `geap_ps49_grupo_sip` | bronze | Grupo SIP (30 = terapias, 20 = exames, 85 = odonto, 96 = OPME) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Evento → catálogo | `F.NroServico` = `PS01.NroServico` |
| Subgrupo → grupo | `PS01.NroSubGrpSip` = `PS50.NroSubGrpSIP`; `PS50.NroGrpSIP` = `PS49.NroGrpSIP` |
| Internação | `F.nrogsp` = `IG.nrogsp` |
| Imunoterapia / Oncologia | `F.autorizacao` = `IM.autorizacao` / `OC.autorizacao` |

---

## 5. CTE a CTE

### `INTERNACAO` — internações classificadas
- `faturamento_consolidado` com `NroTpoGsp = 11` (guia de internação), `NroServico NOT IN (97950017)`
  e `anomes BETWEEN 202501 AND 202603`.
- `TpoInt` por CASE de `NroServico`:
  - 10 serviços → `'Psiquiatrica'` (ex.: `98980009`, `60034416`, `60000538`, `60000791`);
  - 12 serviços → `'Domiciliar'` (ex.: `98012053`, `50000543`, `50000551`);
  - demais → `'Hospitalar'`.

### `INTERNACAO_GSP`
- `SELECT DISTINCT autorizacao, nrogsp, TpoInt` — deduplica para o join por GSP.

### `Imuno`
- `autorizacao` de eventos com `nroservico IN (...14 códigos 20xxxxxx...)`, agrupado
  (grupo de serviços de imunoterapia).

### `Onco`
- `autorizacao` de eventos cujo serviço (via `geap_ps01_servico`) tem
  `NroSubGrpSip IN (3030,3035,8102,8103,8104)` (subgrupos de oncologia), agrupado.

### `SELECT` final
- Partida em `faturamento_consolidado F` com corte de saúde mental (ver §6/§7).
- LEFT JOINs de enriquecimento e as 7 colunas derivadas do CASE (ver §7/§8).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `anomes BETWEEN 202501 AND 202603` | CTEs `INTERNACAO`, `Imuno`, `Onco` | **hardcoded** — competência; as flags derivadas só existem para este período |
| `NroTpoGsp = 11` | CTE `INTERNACAO` | só guias de internação |
| `NroServico NOT IN (97950017)` | CTE `INTERNACAO` | exclui 1 serviço específico |
| `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` | CTE `Onco` | subgrupos SIP de oncologia |
| `YEAR(dtaatendimento) IN (2024, 2025)` | SELECT final | **hardcoded** — data de atendimento |
| `regexp_like(F.CodCid1, '^F[0-9]{2}')` | SELECT final | CID F00–F99 |
| `F.nrocboexecutante IN (251510, 225133)` | SELECT final | CBOs do corte SM |
| `F.NroServico NOT IN (12 códigos TEA)` | SELECT final | exclui os serviços de TEA do corte |

Não há filtro por contratado — a query varre o faturamento inteiro do período.

---

## 7. Regras de negócio

- **`CaraterAtendimento`** — normaliza `COALESCE(carateratendimento_fat, carateratendimento_reg)`:
  `'ATENDIMENTO ELETIVO'`/`'Eletivo'` → `'Eletivo'`; `'ATENDIMENTO EM URGENCIA/EMERGENCIA'`/`'Urgência / Emergência'` → `'Urgência/Emergência'`; senão `''`.
- **`saude_mental`** — `'SAÚDE MENTAL'` quando (CID F##) OU (grupo SIP 30 e serviço **fora** da lista TEA e `nmeservico LIKE '%PSI%'`) OU (CBO em 251510/225133). **Sem ELSE → NULL** quando não aplicar.
- **`TpoEvento`** — CASE por prioridade (1ª condição verdadeira vence):
  1. `IG.autorizacao IS NOT NULL` → `'Internação'`;
  2. serviço em 15 códigos de consulta → `'Consulta de Urgência'`;
  3. serviço em 51 códigos de consulta → `'Consulta Eletiva'`;
  4. serviço na lista TEA (12 códigos) → `'Terapias (TEA)'`;
  5. `IM.autorizacao IS NOT NULL` → `'Imunoterapia'`;
  6. `OC.autorizacao IS NOT NULL` → `'Oncologia'`;
  7. serviço fora da lista TEA e `PS49.NroGrpSIP = 30` → `'Terapias (exceto TEA)'`;
  8. serviço na lista PGC (35 códigos, `97960209` repetido) → `'PGC'`;
  9. `PS49.NroGrpSIP = 20` → `'Exames'`; `= 85` → `'Odontologia'`;
  10. `IN (81,80,82)` ou NULL → `'MAT/MED'`; `= 96` → `'OPME'`; senão `'Outros'`.
- **`TpoExame`** — só quando `NroGrpSIP = 20`; subdivide por `nmesubgrpsip` em
  `'Analises Clinicas'`, `'Imagem'`, `'Outros'`, `'Patologia'`; senão `''`.
- **`TpoAssistencia`** — `'ODONTOLOGIA'` se `NroTpoGsp IN (17,19)` ou `NroGrpSIP = 85`; senão `'MEDICO-HOSPITALAR'`.
- **`Diarias`** — `'Diárias'` se `NroServico` estiver na lista (~300 serviços `6000xxxx`, `9898xxxx`, `9801xxxx`...); senão `''`.
- **`Acomodacao`** — `COALESCE(acomodacao_fat, acomodacao_reg)`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `F.*` | Todas as colunas do `faturamento_consolidado` (evento original completo) |
| `CaraterAtendimento` | Eletivo / Urgência/Emergência (normalizado de `*_fat`/`*_reg`) |
| `saude_mental` | `'SAÚDE MENTAL'` ou NULL (critérios CID/terapia/CBO) |
| `TpoEvento` | Classificação principal do evento (11 categorias + Outros) |
| `TpoExame` | Subclasse de exame (Analises Clinicas/Imagem/Outros/Patologia) quando grupo 20 |
| `TpoAssistencia` | `ODONTOLOGIA` ou `MEDICO-HOSPITALAR` |
| `TpoInt` | `Psiquiatrica` / `Domiciliar` / `Hospitalar` (só se a GSP é de internação) |
| `Diarias` | `'Diárias'` ou `''` |
| `Acomodacao` | Acomodação da internação (faturamento, com fallback para registro) |

---

## 9. Cuidados e limitações

1. **Períodos divergentes**: as CTEs (`INTERNACAO`, `Imuno`, `Onco`) filtram
   `anomes` 202501–202603, mas o SELECT final filtra `YEAR(dtaatendimento) IN (2024, 2025)`.
   Eventos de 2024 ou do final de 2025 fora desse anomes ficam com `TpoInt`, `Imuno` e
   `Onco` vazios — as flags de internação/imunoterapia/oncologia **não cobrem o período todo**.
2. **`saude_mental` retorna NULL** (não `'NÃO'`) — usar `COALESCE`/`IS NOT NULL` ao filtrar.
3. **Flag por autorização**: `Imuno`/`Onco` marcam a **autorização inteira** — todos os
   eventos daquela autorização (mesmo não sendo o serviço específico) são classificados
   como imunoterapia/oncologia.
4. **`F.*`** traz todas as colunas do faturamento — resultado volumoso; evitar exportar
   desnecessariamente.
5. **`nmeservico LIKE '%PSI%'`** depende da descrição do serviço — mudanças de cadastro
   alteram o corte sem alterar a query.
6. **Sem filtro de contratado** — varre o `faturamento_consolidado` inteiro de 2 anos;
   adicionar `F.Nrocontratado = ...` quando a demanda for de um prestador.
7. **`anomes` (competência) ≠ `dtaatendimento`** — linha pode cair em períodos diferentes
   em cada filtro; revisar o corte quando o mês de competência divergir da data de atendimento.
8. A ordem do CASE `TpoEvento` é relevante: serviços de TEA que também estão no grupo 30
   caem em `'Terapias (TEA)'` (item 4 antes do item 7).

---

## 10. Como usar numa demanda

1. Ajuste os períodos: `anomes BETWEEN ...` (3 CTEs) e `YEAR(dtaatendimento) IN (...)`.
2. Se a demanda for de um contratado, acrescente `AND F.Nrocontratado = <código>` no SELECT final.
3. Para listar só saúde mental: `WHERE saude_mental IS NOT NULL` numa consulta externa.
4. Leia o resultado:
   - `TpoEvento` + `saude_mental` → perfil de eventos SM;
   - `TpoInt`/`Diarias`/`Acomodacao` → internações (psiquiátrica vs domiciliar);
   - `TpoAssistencia` → corte odonto vs médico-hospitalar;
   - `CaraterAtendimento` → eletivo vs urgência.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da tabela base
- `prata\guia.md` — contexto de guias/GSP (`NroTpoGsp`)
- `relações\despesa.md` — junções de faturamento com catálogo de serviços
- `queries\tipo_evento.md` — o mesmo CASE de `TpoEvento` em versão isolada (fragmento)
