# Query: Classificações de Eventos (Internação, Imunoterapia, Oncologia, Diárias)

> Arquivo: `queries\Query's\AWS - Classificações.txt`
> Uso: classificar itens de `faturamento_consolidado` em **tipo de evento**
> (Internação, Consultas, TEA, Terapias, Imunoterapia, Oncologia, PGC, APS,
> Exames, Odontologia, MAT/MED, OPME), **tipo de exame**, **tipo de
> assistência**, caráter de atendimento, tipo de internação (com
> Psiquiátrica/Domiciliar/Hospitalar) e flag de **diárias** — versão com
> internação detectada por GSP/autorização e janela `anomes` fixa.

---

## 1. Objetivo

Classifica cada item de GSP com uma série de dimensões derivadas (CASEs) e
enriquece com a hierarquia SIP. Diferente da query de Conflito APS, aqui:

- A **internação** é identificada primeiro (`IG.autorizacao IS NOT NULL →
  'Internação'`), por **GSP** (`nrogsp`) a partir de um CTE de internações.
- Há CTEs específicos para **imunoterapia** (lista de serviços) e **oncologia**
  (subgrupos SIP), casados por **autorização**.
- O tipo de internação distingue **Psiquiátrica / Domiciliar / Hospitalar**.
- Inclui `TpoExame` (Analises Clinicas / Imagem / Outros / Patologia) e flag de
  `Diarias` (lista de ~200 serviços de diária hospitalar).

O resultado permite responder, por exemplo:

- "Quantas internações psiquiátricas × domiciliares × hospitalares no período?"
- "Quantos eventos de imunoterapia/oncologia existem, por autorização?"
- "Qual o mix de tipos de exame (imagem, patologia, análises clínicas)?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado (anomes 202501–202603)
│  NroTpoGsp = 11, NroServico NOT IN (97950017)   → itens de internação
▼
INTERNACAO (nrogsp, autorizacao, TpoInt: Psiquiatrica|Domiciliar|Hospitalar)
│  DISTINCT
▼
INTERNACAO_GSP (nrogsp, autorizacao, TpoInt)
│                       Imuno (autorizacao — lista de serviços de imunoterapia)
│                       Onco  (autorizacao — subgrupos 3030/3035/8102/8103/8104)
│
▼
SELECT final: faturamento_consolidado F (SEM WHERE!)
│  LEFT JOINs: INTERNACAO_GSP (nrogsp) | Imuno (autorizacao) | Onco (autorizacao)
│              + SIP: PS01 → PS50 → PS49
│  + CASEs: CaraterAtendimento, TpoEvento, TpoExame, TpoAssistencia,
│           TpoInt, Diarias, Acomodacao
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Base de eventos; usada no SELECT final e nos CTEs `INTERNACAO`, `Imuno`, `Onco` | — |
| `geap_ps01_servico` | bronze | Dicionário de serviços (`NroServico` → `NroSubGrpSip`) | — |
| `geap_ps50_sub_grupo_sip` | bronze | Subgrupo SIP → `NroGrpSIP` | — |
| `geap_ps49_grupo_sip` | bronze | Grupo SIP (20 = Exames, 30 = Terapias, 85 = Odontologia, 96 = OPME...) | — |

> As tabelas `geap_ps*` não possuem documentação própria em `bronze\` — descrição
> mínima no próprio documento da query.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Item × internação | `F.nrogsp = IG.nrogsp` (por GSP) |
| Item × imunoterapia | `F.autorizacao = IM.autorizacao` (por autorização) |
| Item × oncologia | `F.autorizacao = OC.autorizacao` (por autorização) |
| Serviço → subgrupo SIP | `F.NroServico = PS01.NroServico` |
| Subgrupo → grupo SIP | `PS01.NroSubGrpSip = PS50.NroSubGrpSIP` → `PS50.NroGrpSIP = PS49.NroGrpSIP` |

---

## 5. Detalhamento (CTE a CTE)

### `INTERNACAO`
- Itens com `NroTpoGsp = 11` e `NroServico NOT IN (97950017)`, na janela
  `anomes BETWEEN 202501 AND 202603`.
- `TpoInt`: lista psiquiátrica (10 serviços: 98980009, 98980050, 60034416,
  95980105, 98980599, 60000600, 98010603, 98980602, 60000538, 60000791) →
  `'Psiquiatrica'`; lista domiciliar (12 serviços, mesmos códigos da query de
  Conflito APS) → `'Domiciliar'`; demais → `'Hospitalar'`.

### `INTERNACAO_GSP`
- `SELECT DISTINCT nrogsp, autorizacao, TpoInt` — desduplica; a coluna
  `autorizacao` não é usada no join final (coluna morta no resultado).

### `Imuno`
- Autorizações (`DISTINCT` por `GROUP BY autorizacao`) com serviço na lista de
  imunoterapia (14 códigos: 20104391, 20204167, 20104421, 20204175, 20104510,
  20204230, 20104464, 20204183, 20104545, 20204256, 20104588, 20104480,
  20104383, 20204159), na janela `anomes`.

### `Onco`
- Autorizações com `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)`, na janela
  `anomes` — mesmos subgrupos usados como "Oncologia" na query de Conflito APS.

### `SELECT` final
- **Não há `WHERE`** — o resultado varre `faturamento_consolidado` inteiro;
  os filtros de período existem apenas nos CTEs.
- `F.*` + 7 colunas derivadas (CASEs, ver §7).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `anomes BETWEEN 202501 AND 202603` | CTEs `INTERNACAO`, `Imuno`, `Onco` | **hardcoded** — janela de 14 meses (jan/2025 a mar/2026) |
| `NroTpoGsp = 11` | CTE `INTERNACAO` | **hardcoded** — itens de internação |
| `NroServico NOT IN (97950017)` | CTE `INTERNACAO` | **hardcoded** — exclui um serviço específico da detecção de internação |
| Listas de serviços (imuno, diárias, consultas, TEA, PGC, APS) | CTEs e CASEs | **hardcoded** |
| `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` | CTE `Onco` | **hardcoded** — subgrupos de oncologia |
| — | SELECT final | **sem filtro** — nenhum `WHERE` no SELECT principal |

---

## 7. Regras de negócio

### `CaraterAtendimento`
- `COALESCE(carateratendimento_fat, carateratendimento_reg)` mapeado:
  `'ATENDIMENTO ELETIVO'`/`'Eletivo'` → `Eletivo`;
  `'ATENDIMENTO EM URGENCIA/EMERGENCIA'`/`'Urgência / Emergência'` →
  `Urgência/Emergência`; demais → `''`.

### `TpoEvento` (CASE em ordem — 1ª condição verdadeira vence)
| # | Condição | Resultado |
|---|---|---|
| 1 | `IG.autorizacao IS NOT NULL` | `Internação` (autorização tem internação) |
| 2 | `NroServico` lista urgência | `Consulta de Urgência` |
| 3 | `NroServico` lista eletiva | `Consulta Eletiva` |
| 4 | `NroServico` lista TEA (inclui `98410741`) | `Terapias (TEA)` |
| 5 | `IM.autorizacao IS NOT NULL` | `Imunoterapia` |
| 6 | `OC.autorizacao IS NOT NULL` | `Oncologia` |
| 7 | `NroServico` fora da lista TEA **e** `PS49.NroGrpSIP = 30` | `Terapias (exceto TEA)` |
| 8 | `NroServico` lista PGC | `PGC` |
| 9 | `NroServico IN (98303503,97930288,97930261,97930300,97930296,97930378)` | `APS` |
| 10 | `PS49.NroGrpSIP = 20` | `Exames` |
| 11 | `PS49.NroGrpSIP = 85` | `Odontologia` |
| 12 | `PS49.NroGrpSIP IN (81,80,82)` **ou** `NULL` | `MAT/MED` |
| 13 | `PS49.NroGrpSIP = 96` | `OPME` |
| 14 | resto | `Outros` |

Diferenças vs. Conflito APS: aqui a internação **vence tudo** (1ª condição, por
autorização); lá, as listas específicas venciam antes da internação e o ramo
APS não tinha guarda de internação. A lista TEA aqui acrescenta `98410741`.

### `TpoExame` (só quando `PS49.NroGrpSIP = 20` — Exames)
- Subgrupos de análises clínicas (Alergologia, Dermatologia, Holter,
  Oftalmologia...) → `Analises Clinicas`;
- subgrupos de imagem (Ressonância, Tomografia, Ultrassonografia, Mamografia,
  Hemodinâmica...) → `Imagem`;
- `'Diversos'` / `'Nutrição parenteral e enteral'` → `Outros`;
- subgrupos de patologia (Patologia Clínica, Anatomopatologia, Genética,
  Hemoterapia...) → `Patologia`;
- demais (ou `NroGrpSIP != 20`) → `''`.

### `TpoAssistencia`
- `NroTpoGsp IN (17, 19)` **ou** `PS49.NroGrpSIP = 85` → `ODONTOLOGIA`;
  senão `MEDICO-HOSPITALAR`.

### `TpoInt`
- Repassa a classificação do CTE `INTERNACAO_GSP` (Psiquiátrica/Domiciliar/
  Hospitalar); `NULL` se a GSP não é de internação.

### `Diarias`
- `'Diárias'` se `NroServico` ∈ lista de ~230 códigos (série 60000xxx/60034xxx/
  60036xxx, 95980xxx/9599xxxx, 980xxxxx, 983xxxxx, 9898xxxx e os códigos
  domiciliares/psiquiátricos); senão `''`. Independente do CTE de internação.

### `Acomodacao`
- `COALESCE(acomodacao_fat, acomodacao_reg)`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `F.*` | Todas as colunas originais de `faturamento_consolidado` |
| `CaraterAtendimento` | `Eletivo` / `Urgência/Emergência` / `''` (coalesce fat/reg) |
| `TpoEvento` | Classificação do evento (14 categorias) |
| `TpoExame` | `Analises Clinicas` / `Imagem` / `Outros` / `Patologia` / `''` (só exames) |
| `TpoAssistencia` | `ODONTOLOGIA` / `MEDICO-HOSPITALAR` |
| `TpoInt` | `Psiquiatrica` / `Domiciliar` / `Hospitalar` (ou `NULL`) |
| `Diarias` | `'Diárias'` se serviço na lista de diárias; senão `''` |
| `Acomodacao` | Coalesce `acomodacao_fat`/`acomodacao_reg` |

---

## 9. Cuidados e limitações

1. **SELECT final sem `WHERE`**: varre `faturamento_consolidado` inteiro —
   custo alto; a janela `anomes` existe **apenas nos CTEs** (se a query for
   copiada com filtros externos, o CTE de internação fica restrito à janela
   fixa 202501–202603 e pode "perder" internações fora dela).
2. **Janela hardcoded** `anomes BETWEEN 202501 AND 202603` — revisar para
   períodos fora de jan/2025–mar/2026.
3. **Internação por autorização via `IG`**: qualquer item de GSP cuja
   autorização tenha internação vira `Internação`; `Imuno`/`Onco` também
   casam por autorização (todos os itens da autorização herdam a marca).
4. **Listas divergentes entre queries**: a lista TEA aqui inclui `98410741`
   (Conflito APS não tem); ordem do CASE difere (internação 1ª aqui) — não
   comparar classificações das duas queries sem conferência.
5. **`Diarias` independente da internação**: um serviço da lista de diárias
   fora de internação recebe `Diarias = 'Diárias'` e `TpoEvento` pela regra
   anterior (ex.: pode sair como `Outros` com flag de diária).
6. **Colunas mortas**: `INTERNACAO_GSP.autorizacao` e a lista de imunoterapia
   com `GROUP BY autorizacao` (sem contagem) — só marca existência.
7. **`MAT/MED` com `OR PS49.NroGrpSIP IS NULL`**: serviço sem grupo SIP cai em
   `MAT/MED` (a condição `NULL` vence antes do `OPME`).
8. **`TpoExame` vazio** para subgrupos não listados, mesmo dentro de exames —
   conferir cobertura da lista de nomes (`nmesubgrpsip` com acentos/caixa
   variados, ex.: `'Densitometria Ossea'` vs `'Densitometria óssea'`).

---

## 10. Como usar numa demanda

1. Para restringir o resultado a um período, adicione `WHERE anomes BETWEEN
   ...` (ou filtro de contratado) no SELECT final — a janela dos CTEs
   (202501–202603) deve ser revisada/ampliada junto.
2. Filtre por `TpoEvento` para o recorte desejado:
   - `'Internação'` → conferir `TpoInt` (Psiquiátrica/Domiciliar/Hospitalar).
   - `'Imunoterapia'`/`'Oncologia'` → identificar autorizações de alto custo.
   - `'Exames'` → usar `TpoExame` para separar imagem/patologia/análises.
3. `Diarias = 'Diárias'` junto de `TpoEvento` não-internação indica possível
   lançamento inconsistente — candidato a auditoria.
4. Valores monetários: `vlrcalculado`, `vlrtotalinformadoprestador`,
   `vlrglosa` (dentro de `F.*`) para dimensionar cada categoria.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da base de eventos
- `relações\despesa.md` — junções de faturamento (GSP, autorização, prestador)
- `queries\aws_conflito_aps.md` — variante com lista/ordem de classificação
  diferentes e janela por `dtaatendimento`
