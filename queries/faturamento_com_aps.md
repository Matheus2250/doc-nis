# Query: Faturamento com APS (Idosos ≥ 60 anos, com Tipo de Evento)

> Arquivo: `queries\Query's\Faturamento com APS.txt`
> Uso: detalhar o **faturamento linha a linha** de beneficiários com 60+ anos desde
> 2024, classificando cada evento (tipo de evento, internação, tipo de atendimento)
> e identificando se o beneficiário é de APS (Sírio DF/SP ou Iron).

---

## 1. Objetivo

Para cada evento de faturamento (`faturamento_consolidado`) de beneficiário com
`idade >= 60` e `DtaAtendimento >= 2024-01-01`:

- Classifica o **tipo de evento** (`TpoEvento`): consulta urgência/eletiva, TEA,
  oncologia, terapias, PGC, APS, exames, internação, odontologia, MAT/MED, OPME.
- Marca **internação** (`TpoInt` Domiciliar/Hospitalar) quando a autorização tem
  item de internação/domiciliar.
- Classifica **tipo de atendimento** (`TpoAtendimento`): ODONTOLOGIA × ASSISTENCIAL.
- Identifica **APS** (`'Sírio DF'`, `'Sírio SP'`, `'Iron'`, `'Não'`), datas de
  inscrição e enquadramento IRON.

Permite responder: "qual o perfil do uso assistencial dos idosos APS × não-APS?
Quantos eventos de oncologia/internação/consulta por UF/prestador/mês?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado ──► INTERNACAO_MAP (autorização → Domiciliar/Hospitalar)
geap_pr491 (Sírio DF/SP) ──► APS_SIRIO
iron_enquadramento × iron_resumo_saude (competência = MAX) ──► APS_IRON
        ▼
SELECT final:
  F (idade >= 60, NroTpoGsp <> 18, DtaAtendimento >= 2024-01-01)
  LEFT JOIN INTERNACAO_MAP (autorização + idcliente)
  LEFT JOIN geap_PS01_SERVICO → geap_PS50_SUB_GRUPO_SIP → geap_PS49_GRUPO_SIP
  JOIN geap_vw_beneficiario (inscrição/seq)
  LEFT JOIN APS_SIRIO / APS_IRON (CPF)
        ▼
1 linha por evento de faturamento (sem agregação)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Eventos de saúde (base da análise) | ~226M |
| `geap_ps01_servico` | bronze | Serviço: `NroServico`, `NroSubGrpSip` | — |
| `geap_ps50_sub_grupo_sip` | bronze | Ponte subgrupo → grupo SIP | — |
| `geap_ps49_grupo_sip` | bronze | Grupo SIP (20 exames, 30 terapias, 85 odonto, 96 OPME...) | — |
| `geap_vw_beneficiario` | bronze | Demografia e CPF (INNER JOIN) | — |
| `geap_pr491_atencao_primaria_saude` | bronze | Cadastro APS Sírio (DF/SP) | — |
| `iron_enquadramento` / `iron_resumo_saude` | bronze | APS Iron (enquadramento A–E, captação) | — |

> Tabelas `geap_ps*`/`geap_pr*`/`iron_*`/`geap_vw_beneficiario` sem documentação
> própria em `bronze\` — colunas citadas são as usadas.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Evento × internação | `F.Autorizacao = IM.Autorizacao` **e** `F.IdCliente = IM.IdCliente` |
| Evento × serviço | `F.NroServico = PS01.NroServico` |
| Hierarquia SIP | `PS01.NroSubGrpSip = PS50.NroSubGrpSIP`; `PS50.NroGrpSIP = PS49.NroGrpSIP` |
| Evento × beneficiário | `F.NroInscricao = VW.NroInscricao` e `F.SeqCliente = VW.SeqCliente` (INNER) |
| Beneficiário × APS Sírio | `VW.NroCpfCliente = APS.usercpf` |
| Beneficiário × APS Iron | `CAST(VW.NroCpfCliente AS VARCHAR) = IRON.cpf_aps` |

---

## 5. Detalhamento (CTE a CTE)

### `INTERNACAO_MAP`
- Faturamento com serviços de internação/domiciliar (lista extensa de códigos
  `6xxxxxxx`/`9598xxxx`/`98xxxxxx`/`9898xxxx` + `50000543`/`50000551`) **ou**
  `NroTpoGsp = 11`, excluindo `NroServico 97950017`.
- `'Domiciliar'` se qualquer item da autorização é domiciliar; senão `'Hospitalar'`.
- 1 linha por `(Autorizacao, IdCliente)`.

### `APS_SIRIO` / `APS_IRON`
- Sírio: `geap_pr491` com `NroContratado IN (23029196, 21007853)` (**hardcoded**).
- Iron: `iron_enquadramento` × `iron_resumo_saude` por `usuario_cod`, competência
  mais recente (`MAX`), enquadramento A–E.

### `SELECT` final
- Filtros: `F.NroTpoGsp <> 18` (exclui recursos/vinculadas), `DATE(F.DtaAtendimento)
  >= DATE '2024-01-01'` e `F.idade >= 60` — todos **hardcoded**.
- `TpoAtendimento`: `'ODONTOLOGIA'` se `NroTpoGsp IN (17, 19)` ou grupo 85; senão
  `'ASSISTENCIAL'`.
- `TpoEvento` por CASE (ver §7).
- Colunas de APS, conflito e datas de inscrição (§8).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `F.NroTpoGsp <> 18` | SELECT final | **hardcoded** — exclui contas de recurso/vinculadas |
| `DATE(F.DtaAtendimento) >= DATE '2024-01-01'` | SELECT final | **hardcoded** — período |
| `F.idade >= 60` | SELECT final | **hardcoded** — corte etário (idosos) |
| `NroContratado IN (23029196, 21007853)` | `APS_SIRIO` | **hardcoded** — Sírio DF e SP |
| `IE.competencia = (SELECT MAX(competencia) ...)` | `APS_IRON` | dinâmico |

---

## 7. Regras de negócio — `TpoEvento` (CASE)

Ordem de prioridade (1ª condição verdadeira vence):

| # | Condição | Evento |
|---|---|---|
| 1 | `NroServico` em lista de urgência **e** `IM.Autorizacao IS NULL` | `Consulta de Urgência` |
| 2 | `NroServico` em lista de eletiva **e** `IM.Autorizacao IS NULL` | `Consulta Eletiva` |
| 3 | `NroServico` em lista TEA (estendida, ~50 códigos) **e** `IM.Autorizacao IS NULL` | `TEA` |
| 4 | `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` **e** `IM.Autorizacao IS NULL` | `Oncologia` |
| 5 | `NroServico` fora da lista TEA **e** `PS49.NroGrpSIP = 30` **e** `IM.Autorizacao IS NULL` | `Terapias Exceto TEA` |
| 6 | `NroServico` na lista PGC **e** `IM.Autorizacao IS NULL` | `PGC` |
| 7 | `NroServico IN (98303503, 97930288, 97930261, 97930300, 97930296, 97930378)` | `APS` |
| 8 | `PS49.NroGrpSIP = 20` **e** `IM.Autorizacao IS NULL` | `Exames` |
| 9 | `IM.Autorizacao IS NOT NULL` | `Internação` |
| 10 | `PS49.NroGrpSIP = 85` | `Odontologia` |
| 11 | `PS49.NroGrpSIP IN (81,80,82)` **ou** NULL | `MAT/MED` |
| 12 | `PS49.NroGrpSIP = 96` **ou** NULL | `OPME` |
| 13 | resto | `Outros` |

Observações:
- Consultas/onco/exames dentro de autorização de internação caem no item 9
  (`Internação`) — o `IM.Autorizacao IS NULL` nas condições anteriores é o que
  garante isso.
- Na condição 12, a parte `OR NULL` é **inalcançável**: grupos NULL já foram
  capturados pelo item 11 (MAT/MED).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `CidadePrestador`, `UFPrestador` | Localização do prestador |
| `IDCliente`, `idade`, `faixaetaria`, `sglsexo` | Beneficiário e demografia |
| `Ano`, `Mes` | Competência do atendimento |
| `NroTpoGsp`, `NroGsp`, `Autorizacao` | Identificadores do evento |
| `VlrCalculado`, `QtdPaga` | Valor calculado e quantidade paga |
| `TpoInt` | `Domiciliar`/`Hospitalar` (via INTERNACAO_MAP) |
| `TpoAtendimento` | `ODONTOLOGIA`/`ASSISTENCIAL` |
| `TpoEvento` | Classificação do evento (§7) |
| `APS`, `APS_Conflito` | Sírio DF/SP, Iron, Não — e conflito entre fontes |
| `DtaInscricaoSirio`, `DtaInscricaoIron`, `enquadramento` | APS: datas de inscrição e enquadramento IRON |

---

## 9. Cuidados e limitações

1. **Sem agregação**: 1 linha por evento de faturamento — a saída pode ser
   volumosa; agregar por `TpoEvento`/`APS`/`Ano` conforme a demanda.
2. **Custo alto**: `faturamento_consolidado` desde 2024 sem filtro de contratado/
   prestador (somente `idade >= 60` e `NroTpoGsp <> 18`).
3. **`F.idade` é a idade no evento** (coluna do faturamento), diferente de outras
   queries que usam `IdadeAtual`.
4. **Consulta dentro de internação não vira consulta** (item 9 prevalece) — a
   contagem de consultas reflete apenas consultas fora de autorização de internação.
5. **Condição 12 (`OPME` com `OR NULL`)** é parcialmente código morto (grupos NULL
   já foram rotulados MAT/MED no item 11).
6. **`INTERNACAO_MAP`** só considera autorizações com os códigos listados — uma
   internação faturada com outro serviço pode não ser marcada (fica no `TpoEvento`
   por grupo).
7. **APS via CPF**: beneficiário nas duas fontes aparece com `APS_Conflito =
   'Conflito'`; sem CPF na view, não é classificado como APS.
8. Tabelas `geap_ps*`/`geap_pr*`/`iron_*` sem documentação própria — campos
   descritos são os usados pelo SQL.

---

## 10. Como usar numa demanda

1. Ajuste o corte de idade (`F.idade >= 60`) e a data mínima conforme a demanda.
2. Para reduzir custo, filtre por `Nrocontratado`/`UFPrestador` (colunas do
   faturamento).
3. Leia o resultado: `TpoEvento` segmenta a carteira de eventos; `APS` separa
   Sírio/Iron/não-APS; `TpoAtendimento` separa odontologia do assistencial;
   `TpoInt` identifica internações.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — tabela central de eventos de saúde
- `relações\despesa.md` — junções de faturamento
- `relações\integracao_iron.md` — integração IRON (enquadramento, resumo de saúde)
- `prata\beneficiario.md` — cadastro de beneficiários (contexto `geap_vw_beneficiario`)
