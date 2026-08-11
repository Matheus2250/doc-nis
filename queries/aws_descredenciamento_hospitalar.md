# Query: Faturamento Classificado — Descredenciamento Hospitalar

> Arquivo: `queries\Query's\AWS - Descredenciamento Hospitalar.txt`
> Uso: extrair o faturamento (classificação igual à de `AWS - Faturamento`) **apenas dos
> contratados hospitalares em descredenciamento**, com detalhe de diárias, diárias de UTI
> e faixa etária (pediátrico/adulto), na janela 202505–202604.

---

## 1. Objetivo

Versão do `AWS - Faturamento` com três acréscimos voltados ao acompanhamento de
descredenciamento hospitalar:

- **Recorte de contratados**: `nrocontratado IN (48 valores)` — lista dos hospitais
  descredenciados;
- **Diárias**: `Diarias` (lista ~200 serviços de diária) e `Diarias_UTI` (subconjunto);
- **Público**: `Ad_ped` (Pediátrico ≤ 18 anos / Adulto ≥ 19).

Mantém `TpoEvento`, `TpoExame`, `CaraterAtendimento`, `TpoAssistencia`, `TpoInt` e
`Acomodacao` da query base. Permite responder: "quanto cada hospital descredenciado
faturou por tipo de evento?", "quanto em diárias/UTI?", "qual o perfil etário atendido".

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado ──┬─ NroTpoGsp=11, sem 97950017, anomes 202505–202604 → INTERNACAO
                          │     └─ CASE NroServico → TpoInt → INTERNACAO_GSP (DISTINCT)
                          ├─ nroservico IN (13 códigos)                        → Imuno
                          └─ NroSubGrpSip IN (3030,3035,8102,8103,8104)
                             via geap_ps01_servico                              → Onco

F (faturamento_consolidado)
   LEFT JOIN IG / IM / OC (autorizacao)
   LEFT JOIN geap_ps01_servico / geap_ps50_sub_grupo_sip / geap_ps49_grupo_sip
WHERE anomes BETWEEN 202505 AND 202604
  AND nrocontratado IN (48 contratados hospitalares)
   → F.* + CASEs (incl. Diarias, Diarias_UTI, Ad_ped)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Driver: itens faturados (F e CTEs) | — |
| `geap_ps01_servico` | bronze | Serviço → `NroSubGrpSip` (usado no CTE `Onco` e no JOIN final) | — |
| `geap_ps50_sub_grupo_sip` | bronze | Subgrupo SIP → `NroGrpSIP` | — |
| `geap_ps49_grupo_sip` | bronze | Grupo SIP (CASEs de `TpoEvento`/`TpoExame`/`TpoAssistencia`) | — |

---

## 4. Chaves de junção

| Relação | Chave |
|---|---|
| CTEs × F | `autorizacao` (IG/IM/OC) |
| Serviço | `F.NroServico = PS01.NroServico` |
| Subgrupo | `PS01.NroSubGrpSip = PS50.NroSubGrpSIP` |
| Grupo | `PS50.NroGrpSIP = PS49.NroGrpSIP` |

---

## 5. Detalhamento (CTE a CTE)

- **`INTERNACAO`**: GSP 11, sem `97950017`, anomes 202505–202604; classifica `TpoInt`
  (listas de `NroServico` psiquiátrica/domiciliar **ligeiramente diferentes** das do
  `AWS - Faturamento` — ex.: `98980599`/`60000600`/`60034416` aqui; `95980113` etc. lá).
- **`INTERNACAO_GSP`**: `DISTINCT autorizacao, TpoInt`.
- **`Imuno`**: mesmas 13 `nroservico` da query base, janela 202505–202604.
- **`Onco`**: **difere da query base** — resolve `NroSubGrpSip IN (3030,3035,8102,8103,8104)`
  via JOIN com `geap_ps01_servico` (na base era direto no F); `GROUP BY autorizacao`.
- **SELECT final**: `F.*` + `TRANSLATE(tpointernacao_reg)` (remove acentos) + CASEs da
  base + `Diarias`/`Diarias_UTI`/`Ad_ped`/`Acomodacao`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroTpoGsp = 11` | CTE `INTERNACAO` | hardcoded |
| `NroServico NOT IN (97950017)` | CTE `INTERNACAO` | hardcoded |
| `nroservico IN (13 códigos)` | CTE `Imuno` | hardcoded — imunobiológicos |
| `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` | CTE `Onco` | hardcoded — oncologia (via PS01) |
| `F.anomes BETWEEN 202505 AND 202604` | WHERE final | hardcoded — **janela de 12 meses** |
| `F.nrocontratado IN (17105641, 17062543, ...)` (48 valores) | WHERE final | **hardcoded — lista dos descredenciados** |

---

## 7. Regras de negócio

- **`TpoEvento`/`TpoExame`/`TpoAssistencia`/`CaraterAtendimento`**: mesmos CASEs de
  `AWS - Faturamento`, com uma diferença: o CTE `Imuno` rotula `'Imunoterapia'` (na base,
  `'Imunobiológicos'`).
- **`Diarias`**: CASE com ~200 `NroServico` → `'Diárias'`; **`Diarias_UTI`**: subconjunto
  (~85 serviços) → `'Diárias_UTI'`; senão `''`.
- **`Ad_ped`**: `idade 0–18` → `'Pediatrico'`; `>= 19` → `'Adulto'`; senão `'Sem idade'`.
- **`tpointernacao`**: `TRANSLATE` remove acentos de `tpointernacao_reg`.
- **`Acomodacao`**: `COALESCE(acomodacao_fat, acomodacao_reg)`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `F.*` | Todas as colunas do faturamento |
| `tpointernacao` | Tipo de internação (registro, sem acentos) |
| `CaraterAtendimento` | Eletivo / Urgência-Emergência / '' |
| `TpoEvento`, `TpoExame`, `TpoAssistencia` | Classificações da query base |
| `TpoInt` | Psiquiátrica / Domiciliar / Hospitalar |
| `Diarias` | `'Diárias'` se serviço de diária |
| `Diarias_UTI` | `'Diárias_UTI'` se serviço de diária UTI |
| `Ad_ped` | Pediatrico / Adulto / Sem idade |
| `Acomodacao` | Acomodação (fat ou registro) |

---

## 9. Cuidados e limitações

1. **Lista de 48 contratados hardcoded** — exclusiva da demanda de descredenciamento;
   atualizar quando a lista mudar.
2. **Janela curta (202505–202604)**: as CTEs e o WHERE usam a mesma janela — bom, mas
   cobertura de 12 meses; comparar com `AWS - Faturamento` (202401–202612) para séries
   longas.
3. **`Diarias`/`Diarias_UTI` com listas gigantes hardcoded**: subconjunto do grupo de
   diárias; serviços novos fora da lista ficam sem classificação (e `Diarias_UTI` é
   subconjunto de `Diarias` — conferir consistência das duas listas).
4. **Diferenças vs. query base**: listas de `TpoInt` (psiquiátrica) e o CTE `Onco`
   (join com PS01) não são idênticos — resultados podem divergir entre as duas queries
   para os mesmos contratados.
5. **`Imunoterapia` vs `Imunobiológicos`**: rótulo diferente da query base (mesmo CTE).
6. **Custo**: varre `faturamento_consolidado` da janela inteira com joins em dicionários;
   o recorte de contratados reduz o retorno, mas não a varredura.
7. **`Ad_ped` depende de `F.idade`**: registros sem idade ficam `'Sem idade'`.

---

## 10. Como usar numa demanda

1. Confira se a lista de `nrocontratado` corresponde aos hospitais da demanda (48 códigos).
2. Ajuste a janela `BETWEEN 202505 AND 202604` para o período de interesse (CTEs e WHERE).
3. Filtre por `Diarias`/`Diarias_UTI` para mensurar diárias do descredenciamento.
4. Compare com `aws_faturamento` para validar consistência das classificações.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela central
- `relações\despesa.md` — junções de faturamento
- `bronze\README.md` — domínio `geap_ps*` (65 tabelas, ainda não documentado)
- `queries\aws_faturamento.md` — query base com a mesma taxonomia
- `queries\aws_dimensao_contratado.md` — perfil dos contratados da lista
