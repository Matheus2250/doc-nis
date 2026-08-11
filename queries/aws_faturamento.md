# Query: Faturamento Classificado (TpoEvento / TpoExame / Caráter)

> Arquivo: `queries\Query's\AWS - Faturamento.txt`
> Uso: extrair `faturamento_consolidado` com **classificação padronizada** de cada item —
> tipo de evento (consulta, internação, terapias, PGC, APS, exames, OPME...), tipo de
> exame, caráter do atendimento, tipo de assistência e acomodação — para análises de
> custo assistencial.

---

## 1. Objetivo

Classifica cada item faturado (`faturamento_consolidado`) segundo regras de negócio
baseadas em `NroServico`, grupo/subgrupo SIP (`geap_ps49/ps50`) e autorização:

- `TpoEvento`: 15 categorias (Internação, Consulta de Urgência, Consulta Eletiva,
  Terapias (TEA), Imunobiológicos, Oncologia, Hemoterapia, Terapias (exceto TEA), PGC,
  APS, Exames, Odontologia, MAT/MED, OPME, Outros).
- `TpoExame`: subdivisão do grupo de Exames (Análises Clínicas, Imagem, Patologia, Outros).
- `TpoInt`: tipo de internação (Psiquiátrica/Domiciliar/Hospitalar) quando a autorização
  tem GSP tipo 11.

Permite responder: "quanto a GEAP gastou por tipo de evento?", "qual o caráter do
atendimento (eletivo vs urgência)?", "exames vs imagem vs patologia", "odonto vs
médico-hospitalar".

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado ──┬─ NroTpoGsp=11, sem 97950017, anomes 202401–202601 → INTERNACAO
                          │     └─ CASE NroServico → TpoInt (Psiquiátrica/Domiciliar/Hospitalar)
                          │         └─ INTERNACAO_GSP (DISTINCT autorizacao, TpoInt)
                          ├─ nroservico IN (13 códigos), anomes 202401–202601  → Imuno
                          ├─ NroSubGrpSip IN (3030,3035,8102,8103,8104)        → Onco
                          └─ NroSubGrpSip IN (3015,301595)                     → Hemoterapia

F (faturamento_consolidado)
   LEFT JOIN IG/IM/OC/HE (autorizacao)
   LEFT JOIN geap_ps01_servico (NroServico)
   LEFT JOIN geap_ps50_sub_grupo_sip (NroSubGrpSip)
   LEFT JOIN geap_ps49_grupo_sip (NroGrpSIP)
WHERE F.anomes BETWEEN 202401 AND 202612
   → F.* + CASEs de classificação
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Driver: itens faturados (F e nos CTEs) | — |
| `geap_ps01_servico` | bronze | Serviço: ponte `NroServico` → `NroSubGrpSip` | — |
| `geap_ps50_sub_grupo_sip` | bronze | Subgrupo SIP: `NroSubGrpSIP` → `NroGrpSIP` | — |
| `geap_ps49_grupo_sip` | bronze | Grupo SIP (`NroGrpSIP`) — usado nos CASEs | — |

---

## 4. Chaves de junção

| Relação | Chave |
|---|---|
| CTEs × F | `autorizacao` (F.autorizacao = IG/IM/OC/HE.autorizacao) |
| Serviço | `F.NroServico = PS01.NroServico` |
| Subgrupo | `PS01.NroSubGrpSip = PS50.NroSubGrpSIP` |
| Grupo | `PS50.NroGrpSIP = PS49.NroGrpSIP` |

---

## 5. Detalhamento (CTE a CTE)

- **`INTERNACAO`**: itens de GSP tipo 11 (internação), sem o serviço `97950017`, no período
  202401–202601; classifica `TpoInt` por lista de `NroServico` (psiquiátrica/domiciliar,
  resto hospitalar). **Atenção:** o 1º WHEN está escrito `NroServico IN 60000538,...`
  (falta o parêntese de abertura) — ver §9.
- **`INTERNACAO_GSP`**: `DISTINCT autorizacao, TpoInt` — uma autorização de internação
  pode ter itens com TpoInt diferentes; mantém todas as combinações.
- **`Imuno`**: autorizações com qualquer um dos 13 `nroservico` de imunobiológicos
  (`GROUP BY autorizacao`).
- **`Onco`**: autorizações com `NroSubGrpSip IN (3030,3035,8102,8103,8104)`.
- **`Hemoterapia`**: autorizações com `NroSubGrpSip IN (3015, 301595)`.
- **SELECT final**: `F.*` + CASEs de classificação; joins de serviço para resolver o
  grupo SIP (`PS49`), usado nos CASEs de `TpoEvento`/`TpoExame`/`TpoAssistencia`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroTpoGsp = 11` | CTE `INTERNACAO` | hardcoded — GSP de internação |
| `NroServico NOT IN (97950017)` | CTE `INTERNACAO` | hardcoded — exclui serviço específico |
| `anomes BETWEEN 202401 AND 202601` | CTEs | hardcoded — **janela dos CTEs (menor)** |
| `nroservico IN (13 códigos)` | CTE `Imuno` | hardcoded — imunobiológicos |
| `NroSubGrpSip IN (3030,3035,8102,8103,8104)` | CTE `Onco` | hardcoded — oncologia |
| `NroSubGrpSip IN (3015, 301595)` | CTE `Hemoterapia` | hardcoded |
| `F.anomes BETWEEN 202401 AND 202612` | WHERE final | hardcoded — **janela final (maior)** |

---

## 7. Regras de negócio

- **`TpoInt`**: `Psiquiátrica` (lista ~18 serviços) / `Domiciliar` (lista ~12 serviços) /
  `Hospitalar` (resto), apenas para GSP 11.
- **`CaraterAtendimento`**: normaliza `coalesce(carateratendimento_fat,
  carateratendimento_reg)` → `Eletivo` / `Urgência/Emergência` / `''`.
- **`TpoEvento`** (por prioridade): `Internação` (via CTE `IG`) > `Consulta de Urgência`
  (lista ~15 serviços) > `Consulta Eletiva` (~51) > `Terapias (TEA)` (~12) >
  `Imunobiológicos` (CTE) > `Oncologia` (CTE) > `Hemoterapia` (CTE) > `Terapias (exceto
  TEA)` (`NroGrpSIP=30` e serviço fora da lista TEA) > `PGC` (~35) > `APS` (6) >
  `Exames` (`NroGrpSIP=20`) > `Odontologia` (85) > `MAT/MED` (grupos 81/80/82 ou NULL) >
  `OPME` (96) > `Outros`.
- **`TpoExame`**: só é preenchido quando `NroGrpSIP = 20`; subdivide por `nmesubgrpsip`
  em `Analises Clinicas` / `Imagem` / `Outros` / `Patologia`, senão `''`.
- **`TpoAssistencia`**: `ODONTOLOGIA` se `NroTpoGsp IN (17,19)` ou grupo 85; senão
  `MEDICO-HOSPITALAR`.
- **`Acomodacao`**: `COALESCE(acomodacao_fat, acomodacao_reg)`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `F.*` | Todas as colunas do faturamento (beneficiário, prestador, valores, datas...) |
| `TpoInt` | Tipo de internação (Psiquiátrica/Domiciliar/Hospitalar) |
| `CaraterAtendimento` | Eletivo / Urgência-Emergência / '' |
| `TpoEvento` | Categoria do evento (15 categorias) |
| `TpoExame` | Subtipo de exame (Análises Clínicas/Imagem/Patologia/Outros/'') |
| `TpoAssistencia` | ODONTOLOGIA / MEDICO-HOSPITALAR |
| `Acomodacao` | Acomodação (faturamento ou registro) |

---

## 9. Cuidados e limitações

1. **Erro de sintaxe no CTE `INTERNACAO`**: o 1º WHEN está `WHEN NroServico IN
   60000538,60000600,...` (sem o parêntese de abertura; fecha com `)` antes de `THEN`).
   Como está no arquivo, a query **não compila** — corrigir para `IN (...)` antes de rodar.
2. **Janelas divergentes**: CTEs filtram até `202601`, o SELECT final até `202612` —
   autorizações de internação/onco/etc. dos meses 202602–202612 ainda marcam o item
   (F.*), mas não participam dos CTEs.
3. **Listas de `NroServico` gigantes hardcoded** (consultas, terapias, PGC, imuno):
   dependem do cadastro de serviços (SIGTAP/GEAP) — revisar periodicamente.
4. **`NroServico NOT IN (...TEA)` no ramo "Terapias (exceto TEA)"**: depende do serviço
   `98410741` estar fora da lista; manter as duas listas sincronizadas.
5. **Joins `PS01/PS50/PS49`**: se houver 1:N entre serviço/subgrupo/grupo, linhas se
   multiplicam (mitigado por serem dicionários).
6. **Custo**: varre `faturamento_consolidado` completo (202401–202612) com joins em
   dicionários; reduzir janela quando a demanda for pontual.
7. **`TpoInt` só vem de GSP 11**: internações faturadas em outros tipos de GSP ficam sem
   classificação de internação.

---

## 10. Como usar numa demanda

1. Corrija o parêntese do 1º `WHEN` do CTE `INTERNACAO` (se ainda estiver no arquivo).
2. Ajuste a janela: CTEs (`202401–202601`) e WHERE final (`202401–202612`) — uniformizar
   com a competência da demanda.
3. Filtre fora da query por `TpoEvento`/`TpoAssistencia` para o recorte desejado
   (ex.: `WHERE TpoEvento = 'Oncologia'`).
4. Leia o resultado com `anomes`, `nrocontratado`, `vlrcalculado`/`vlrglosa` por categoria.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela central (itens, GSP, SIP)
- `relações\despesa.md` — junções de faturamento
- `prata\guia.md`, `prata\item.md` — contexto de guias e itens
- `bronze\README.md` — `geap_ps*` ainda não documentadas (65 tabelas)
- `queries\aws_descredenciamento_hospitalar.md` — variante com diárias/UTI e recorte de contratados
