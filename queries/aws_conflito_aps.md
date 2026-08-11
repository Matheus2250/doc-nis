# Query: Classificação de Eventos com Conflito APS (faturamento_consolidado)

> Arquivo: `queries\Query's\AWS - Conflito APS.txt`
> Uso: classificar cada item de GSP faturado em **tipo de evento** (Consulta de
> Urgência, Consulta Eletiva, TEA, Oncologia, Terapias, PGC, APS, Exames,
> Internação, Odontologia, MAT/MED, OPME, Outros) e **tipo de atendimento**
> (ASSISTENCIAL/ODONTOLOGIA), marcando itens vinculados a internações pela
> autorização — base para análises de conflito de classificação APS.

---

## 1. Objetivo

Monta uma base classificada de eventos assistenciais a partir de
`faturamento_consolidado`, com dois diferenciais:

- **Detecção de internação por autorização**: se uma autorização tem ao menos
  um item de internação (`NroTpoGsp = 11`), **todas** as GSPs daquela
  autorização (e todos os seus itens) herdam o flag de internação (`TpoInt`).
- **Classificação por serviço e grupo SIP**: a cadeia
  `NroServico → geap_ps01_servico → geap_ps50_sub_grupo_sip → geap_ps49_grupo_sip`
  alimenta os CASEs de `TpoAtendimento` e `TpoEvento`.

O resultado permite responder, por exemplo:

- "Quantos eventos APS/terapias/PGC ocorreram no período, por mês e por cidade?"
- "Dentre os eventos classificados, quais pertencem a autorizações com
  internação (possível conflito com o enquadramento APS)?" — via `IC.TpoInt`.
- "Qual o perfil do evento: Urgência × Eletivo × TEA × Oncologia × Exames?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado F
│  NroTpoGsp = 11  →  itens de internação
▼
INTERNACAO (nrogsp, autorizacao, TpoInt: 'Domiciliar' | 'Hospitalar')
│  join por Autorizacao (todas as GSPs da mesma autorização)
▼
Guias_Internacao (nrogsp + TpoInt, DISTINCT)
│  join por NroGsp (todos os itens das GSPs envolvidas)
▼
Internacao_completa (F.* + TpoInt)
│  LEFT JOIN por item: nrogsp + nrofolha + nroitem + nrotpoitem + nroservico
▼
SELECT final
│  faturamento_consolidado F
│  + IC.TpoInt (internação) | PS01.NroServico/NmeServico | SIP (PS50/PS49)
│  + CASEs TpoAtendimento / TpoEvento
▼
WHERE NroTpoGsp <> 18 AND dtaatendimento BETWEEN '2024-01-01' AND current_date
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Base de eventos (itens de GSP quitados); origem dos flags, valores e classificações | — |
| `geap_PS01_SERVICO` | bronze | Dicionário de serviços: `NroServico` → `NmeServico`, `NroSubGrpSip` | — |
| `geap_PS50_SUB_GRUPO_SIP` | bronze | Subgrupo SIP → grupo SIP (`NroGrpSIP`) | — |
| `geap_PS49_GRUPO_SIP` | bronze | Grupo SIP (30 = Terapias, 85 = Odontologia, 20 = Exames, 96 = OPME...) | — |

> As tabelas `geap_ps*` não possuem documentação própria em `bronze\` — descrição
> mínima no próprio documento da query.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| `INTERNACAO` × guias da mesma autorização | `F.Autorizacao = I.Autorizacao` |
| `Guias_Internacao` × itens das GSPs | `F.NroGsp = G.NroGsp` |
| Item final × internação (enriquecimento) | `NroGsp` + `NroFolha` + `NroItem` + `NroTpoItem` + `NroServico` |
| Serviço → subgrupo SIP | `F.NroServico = PS01.NroServico` |
| Subgrupo → grupo SIP | `PS01.NroSubGrpSip = PS50.NroSubGrpSIP` → `PS50.NroGrpSIP = PS49.NroGrpSIP` |

---

## 5. Detalhamento (CTE a CTE)

### `INTERNACAO`
- `SELECT DISTINCT` de `NroGsp`, `Autorizacao` e `TpoInt` para itens com
  `NroTpoGsp = 11` (internações).
- `TpoInt = 'Domiciliar'` para a lista de 12 serviços (98012053, 98012010,
  98012029, 98012169, 98012126, 98012134, 98012118, 98012142, 98012150,
  98012002, 50000543, 50000551); caso contrário `'Hospitalar'`.
- A coluna `NroGsp` deste CTE **não é usada** (o join seguinte é por
  `Autorizacao`) — coluna morta.

### `Guias_Internacao`
- `DISTINCT NroGsp + TpoInt` de **todas** as GSPs (qualquer `NroTpoGsp`) cuja
  autorização tem ao menos uma internação. Propaga o flag de internação para a
  autorização inteira (pré/pós-internação na mesma autorização).

### `Internacao_completa`
- `F.*` de todos os itens de `faturamento_consolidado` cuja GSP está em
  `Guias_Internacao`, enriquecido com `TpoInt`.

### `SELECT` final
- `faturamento_consolidado F` com `LEFT JOIN Internacao_completa IC` na chave
  completa do item (5 campos — efetivamente 1:1 por item; `NroServico` é
  redundante, pois `NroGsp+Folha+Item+TpoItem` já identifica o item).
- `LEFT JOIN` das dims SIP (PS01 → PS50 → PS49) — em caso de serviço não
  cadastrado, `PS49.NroGrpSIP` é `NULL` (afeta o CASE `TpoEvento`).
- `WHERE NroTpoGsp <> 18` exclui recursos/vinculadas (GSPs de recurso).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroTpoGsp = 11` | CTE `INTERNACAO` | **hardcoded** — identifica itens de internação |
| `F.NroTpoGsp <> 18` | `WHERE` final | **hardcoded** — exclui GSPs de recurso/vinculadas |
| `date(F.dtaatendimento) BETWEEN date '2024-01-01' AND current_date` | `WHERE` final | **hardcoded** — janela de análise fixa; alterar para outros períodos |
| Listas de `NroServico` (Urgência, Eletiva, TEA, Oncologia, PGC, APS, Diárias/Internação) | CASEs | **hardcoded** — manutenção manual das listas de códigos |

---

## 7. Regras de negócio

### `TpoInt` (tipo de internação)
- Serviços da lista **domiciliar** → `'Domiciliar'`; demais itens de internação
  (`NroTpoGsp = 11`) → `'Hospitalar'`.

### `TpoAtendimento`
- `NroTpoGsp IN (17, 19)` **ou** `PS49.NroGrpSIP = 85` → `'ODONTOLOGIA'`;
  caso contrário `'ASSISTENCIAL'`.

### `TpoEvento` (CASE avaliado em ordem — a 1ª condição verdadeira vence)
| # | Condição | Resultado |
|---|---|---|
| 1 | `NroServico` na lista de urgência **e** `IC.NroGsp IS NULL` | `Consulta de Urgência` |
| 2 | `NroServico` na lista de eletiva **e** `IC.NroGsp IS NULL` | `Consulta Eletiva` |
| 3 | `NroServico` na lista TEA **e** `IC.NroGsp IS NULL` | `TEA` |
| 4 | `PS01.NroSubGrpSip IN (3030,3035,8102,8103,8104)` **e** `IC.NroGsp IS NULL` | `Oncologia` |
| 5 | `NroServico` fora da lista TEA **e** `PS49.NroGrpSIP = 30` **e** `IC.NroGsp IS NULL` | `Terapias Exceto TEA` |
| 6 | `NroServico` na lista PGC **e** `IC.NroGsp IS NULL` | `PGC` |
| 7 | `NroServico IN (98303503,97930288,97930261,97930300,97930296,97930378)` | `APS` (sem guarda `IC.NroGsp IS NULL`) |
| 8 | `PS49.NroGrpSIP = 20` **e** `IC.NroGsp IS NULL` | `Exames` |
| 9 | `IC.NroGsp IS NOT NULL` | `Internação` |
| 10 | `PS49.NroGrpSIP = 85` | `Odontologia` |
| 11 | `PS49.NroGrpSIP IN (81,80,82)` **ou** `NULL` | `MAT/MED` |
| 12 | `PS49.NroGrpSIP = 96` **ou** `NULL` | `OPME` |
| 13 | resto | `Outros` |

Observações sobre a ordem:
- O ramo `APS` **não** exige `IC.NroGsp IS NULL`: um serviço APS dentro de uma
  autorização com internação sai como `APS`, nunca como `Internação`.
- As listas de urgência e eletiva têm códigos repetidos entre si
  (`10101705`, `10101659`) — o primeiro `WHEN` vence.
- `MAT/MED` e `OPME` caem no mesmo caso quando `PS49.NroGrpSIP IS NULL`
  (serviço não encontrado na cadeia SIP): a 1ª condição (`IN (81,80,82) OR NULL`)
  vence, então serviço sem grupo SIP sai como `MAT/MED` e **nunca** como `OPME`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `CidadePrestador`, `NroContratado`, `AnoMes` | Local/contratado/competência do evento |
| `Ano`, `Mes` | Derivados de `DtaAtendimento` (`year`/`month`) |
| `NroTpoGsp`, `Autorizacao`, `NroGsp` | Identificação da GSP e autorização |
| `VlrCalculado`, `VlrInformado` (= `VlrTotalInformadoPrestador`), `VlrGlosa`, `QtdPaga` | Valores e quantidade do item |
| `SglConveniada`, `UFBeneficiario`, `NroPlano`, `IDCliente`, `nrocidadebeneficiario` | Dimensões de conveniada/beneficiário/plano |
| `PS01.NroServico`, `PS01.NmeServico`, `NmeGrpSIP`, `NmeSubGrpSIP` | Serviço e hierarquia SIP |
| `DtaAtendimento`, `tpointernacao_reg`, `carateratendimento_fat` | Datas/características do atendimento |
| `IC.TpoInt` | `Domiciliar`/`Hospitalar` se a autorização tem internação; `NULL` caso contrário |
| `TpoAtendimento` | `ODONTOLOGIA` / `ASSISTENCIAL` |
| `TpoEvento` | Classificação final do evento (13 categorias) |

---

## 9. Cuidados e limitações

1. **Internação propagada por autorização**: todos os itens de todas as GSPs de
   uma autorização com internação recebem `TpoInt`. Eventos pré/pós-internação
   da mesma autorização aparecem como se fossem internação — verificar antes de
   usar como "atendimento de internação".
2. **Sem filtro de contratado/remessa**: varre `faturamento_consolidado`
   inteiro na janela de datas (ver volume em `prata\faturamento_consolidado.md`).
3. **Janela de data fixa** (`2024-01-01` a `current_date`) — ajustar o literal
   para outras análises.
4. **Listas de códigos hardcoded** nos CASEs — códigos novos não são
   classificados (caem em `Outros`/`MAT/MED`), e códigos entre listas
   sobrepõem-se (ex.: `10101705`, `10101659` em Urgência e Eletiva).
5. **Coluna morta**: `INTERNACAO.NroGsp` nunca é usada (join por `Autorizacao`).
6. **`IC` join por 5 chaves**: funcionalmente redundante (`NroServico`), mas
   garante que o flag venha só do próprio item; `IC.NroGsp IS NULL` nos CASEs
   significa "autorização sem internação".
7. **`NroTpoGsp = 11`** define internação apenas pelo tipo de GSP — itens de
   internação lançados com outro tipo não entram no CTE `INTERNACAO`.

---

## 10. Como usar numa demanda

1. Defina o período ajustando o literal do `WHERE`
   (`BETWEEN date 'AAAA-MM-DD' AND current_date`).
2. Para um contratado/região específicos, adicione filtro externo
   (`WHERE NroContratado = ...` em consulta de fora ou subquery) — reduz custo.
3. Leia o resultado:
   - `TpoEvento = 'Internação'` ou `IC.TpoInt` preenchido → evento ligado a
     internação (conferir se é conflito com APS/enquadramento do beneficiário).
   - `TpoEvento = 'APS'` mesmo com autorização de internação → candidato a
     conflito de classificação (a regra 7 do CASE prevalece).
   - `TpoEvento = 'MAT/MED'` → conferir se o serviço existe na cadeia SIP
     (serviço não cadastrado cai aqui por causa do `OR PS49 IS NULL`).
4. Valores monetários: comparar `VlrInformado` × `VlrCalculado` × `VlrGlosa`
   para dimensionar o conflito.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da base de eventos
- `relações\despesa.md` — junções de faturamento (GSP, autorização, prestador)
- `queries\aws_classificacoes.md` — variante mais recente da classificação
  (CASEs com ordem e listas diferentes)
