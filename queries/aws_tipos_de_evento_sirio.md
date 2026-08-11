# Query: Tipos de Evento Sírio (métricas antes/pós inscrição)

> Arquivo: `queries\Query's\AWS - Tipos de Evento Sírio.txt`
> Uso: classificar os eventos (faturamento) dos beneficiários captados pelo
> **Sírio** (DF `23029196` e SP `21007853`) e comparar consumo (valor, quantidade
> e internações) **antes vs depois** da data de inscrição na APS.

---

## 1. Objetivo

Para cada beneficiário Sírio ativo, cada mês e cada tipo de evento, a query
calcula:

- `QtdTotal`/`ValorTotal` do período;
- `VlrAntesInscricao_Sirio` / `VlrPosInscricao_Sirio` (valor antes/depois da
  data de inscrição na APS);
- `QtdAntesInscricao_Sirio` / `QtdPosInscricao_Sirio` (quantidade);
- `QtdInternacoesAntesInscricao_Sirio` / `QtdInternacoesPosInscricao_Sirio`
  (autorizações de internação distintas);
- `TmpVinculacao` (dias desde a inscrição).

O resultado permite responder:
- "O consumo (em R$ e quantidade) aumentou ou diminuiu após a captação pelo Sírio?"
- "Houve mais internações depois da inscrição do que antes?"
- "Qual o mix de eventos (consulta, oncologia, exames...) por mês?"

> A janela "antes" não é o histórico completo: é a **janela espelhada** do
> período de vinculação (ver §7).

---

## 2. Fluxo geral (CTEs)

```
geap_pr491_atencao_primaria_saude
   (NroContratado 23029196 / 21007853) ──► APS_SIRIO (UserCpf, DtaInscricao)

faturamento_consolidado (F)                 INTERNACAO_MAP (scan de F inteiro)
JOIN geap_vw_beneficiario (VW)              por autorização: Domiciliar/Hospitalar
LEFT JOIN APS_SIRIO (CPF)                   (NroServico IN códigos OR NroTpoGsp=11)
   │
   ▼
subquery b (por linha: TpoEvento_Base, DtAtend, Qtdpaga, VlrCalculado, DtaInscricao, APS_SIRIO)
   │  filtros: DtaAtendimento 2023-06-01..2025-10-01, vw.Situacao='Ativo'
   ▼
LEFT JOIN INTERNACAO_MAP ON b.Autorizacao
   │
   ▼
WHERE b.APS_SIRIO IN ('SírioDF','SírioSP')
GROUP BY Matricula, AnoMes, TpoEvento (final = COALESCE(internação, base))
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Eventos/despesa (origem) | ~226M |
| `geap_vw_beneficiario` | bronze | Perfil do beneficiário (idade, sexo, UF, faixas) | — |
| `geap_pr491_atencao_primaria_saude` | bronze | Captação Sírio: CPF, `NroContratado`, `DtaInscricao` | — |

> `faturamento_consolidado`: `prata\faturamento_consolidado.md`. Demais sem doc
> própria (descrição mínima acima).

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| F × VW | `F.nroinscricao` = `VW.nroinscricao` **e** `F.seqcliente` = `VW.seqcliente` (INNER JOIN) |
| VW × APS_SIRIO | `VW.NroCpfCliente` = `AF.UserCpf` (VARCHAR, sem normalização) |
| b × INTERNACAO_MAP | `b.Autorizacao` = `IM.Autorizacao` |

---

## 5. Detalhamento (CTE a CTE)

### `APS_SIRIO`
- `SELECT DISTINCT NroContratado, UserCpf, DtaInscricao` da
  `geap_pr491_atencao_primaria_saude` com `NroContratado IN (23029196, 21007853)`.

### `INTERNACAO_MAP`
- Por autorização: `Domiciliar` se houver item domiciliar (códigos `98012053`...
  `98980050`), senão `Hospitalar`.
- Filtro: `NroServico IN (lista ~260 códigos de internação) OR NroTpoGsp = 11`
  (**sem** exclusão de `97950017` — diferentemente da versão geral).
- **Sem filtro de data** — varre o `faturamento_consolidado` inteiro.

### subquery `b`
- F JOIN VW + LEFT JOIN APS_SIRIO por CPF.
- Filtros: `F.DtaAtendimento BETWEEN DATE '2023-06-01' AND DATE '2025-10-01'` e
  `VW.Situacao = 'Ativo'`.
- Monta `TpoEvento_Base` (CASE) e o flag `APS_SIRIO`
  (`SírioDF` se `NroContratado = 23029196`, `SírioSP` se `21007853`, senão `NÃO`).

### `SELECT` final
- Só beneficiários com `b.APS_SIRIO IN ('SírioDF','SírioSP')`.
- `TpoEvento = COALESCE(IM.TpoInt, b.TpoEvento_Base)` — internação sobrescreve.
- Agrupa por `Matricula` + `AnoMes` (`yyyy-MM` de `DtAtend`) + `TpoEvento` e
  soma as métricas antes/pós inscrição.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroContratado IN (23029196, 21007853)` | CTE `APS_SIRIO` | **hardcoded** — Sírio DF e SP |
| `F.DtaAtendimento BETWEEN DATE '2023-06-01' AND DATE '2025-10-01'` | subquery `b` | **hardcoded** — janela fixa do evento (revisar periodicamente) |
| `VW.Situacao = 'Ativo'` | subquery `b` | **hardcoded** — só carteira ativa |
| `b.APS_SIRIO IN ('SírioDF','SírioSP')` | SELECT final | **hardcoded** — recorte da população |

---

## 7. Regras de negócio

- **Classificação `TpoEvento_Base`** (versão Sírio): `Consulta de Urgencia` →
  `Consulta Eletiva` → `TEA` → `Oncologia` (subgrupo 3030/3035/8102/8103/8104) →
  `Terapias Exceto TEA` (`NroGrpSIP=30`) → `PGC` (códigos fixos **ou** `NroGrpSIP=93`)
  → `Exames` (20) → `Odontologia` (85) → `MAT/MED` (81/80/82/NULL) → `OPME` (96)
  → `Outros`. (Não tem os ramos Mamografia/Papanicolau/PSA/Colonoscopia/APS da
  versão geral.)
- **Janela "antes" espelhada**: considera eventos com
  `DtAtend < DtaInscricao` **e** `DtAtend >= DtaInscricao − (current_date − DtaInscricao)`
  — ou seja, um período de mesma duração do tempo de vinculação, terminando na
  inscrição. Eventos mais antigos que essa janela não entram no "antes".
- **Métricas pós**: eventos com `DtAtend >= DtaInscricao` (inclui o próprio dia).
- **Internações**: contam autorizações **distintas** cujo tipo final é
  `Hospitalar`/`Domiciliar`, nas mesmas janelas.
- `TmpVinculacao` = `date_diff('day', DtaInscricao, current_date)` (dias de vínculo).
- Rótulos com acento (`'SírioDF'`, `'SírioSP'`) usados como valor literal.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | `NroInscricao-SeqCliente` |
| `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria`, `FaixaRemuneracaoANS` | Perfil (MAX) |
| `AnoMes` | Competência do evento (`yyyy-MM`) |
| `CodCid1` | CID principal |
| `TpoEvento` | Classificação final (internação sobrescreve) |
| `QtdTotal`, `ValorTotal` | Quantidade e valor do grupo |
| `VlrAntesInscricao_Sirio`, `VlrPosInscricao_Sirio` | Valor antes/depois da inscrição |
| `QtdAntesInscricao_Sirio`, `QtdPosInscricao_Sirio` | Quantidade antes/depois |
| `QtdInternacoesAntesInscricao_Sirio`, `QtdInternacoesPosInscricao_Sirio` | Internações (autorizações distintas) antes/depois |
| `TmpVinculacao` | Dias desde a inscrição |
| `APS_SIRIO` | `SírioDF` / `SírioSP` |

---

## 9. Cuidados e limitações

1. **Janela de datas hardcoded** (`2023-06-01` a `2025-10-01`): eventos fora do
   intervalo ficam de fora; o limite superior é fixo e precisa ser atualizado.
2. **`INTERNACAO_MAP` varre `faturamento_consolidado` inteiro** (sem filtro de
   data) — etapa cara (~226M linhas).
3. **Janela "antes" espelhada**: não é "todo o histórico antes da inscrição";
   compara janelas de duração igual ao vínculo. Interpretar com cuidado.
4. **CPF sem LPAD** (`NroCpfCliente = UserCpf` em VARCHAR): risco de
   não-casamento por zeros à esquerda.
5. **Rótulos com acento** (`'SírioDF'`): dependem de encoding consistente entre
   Athena e a origem; conferir que `'NÃO'`/`'SírioDF'` batem com os dados.
6. **Sem volume real** das tabelas de origem; `faturamento_consolidado` ~226M.
7. **Código morto**: nenhum join não utilizado — mas o `INTERNACAO_MAP` join usa
   apenas `Autorizacao` (não `idcliente`), podendo parear autorizações iguais de
   clientes diferentes (improvável, porém sem garantia).

---

## 10. Como usar numa demanda

1. Atualize a janela `BETWEEN DATE 'AAAA-MM-DD' AND DATE 'BBBB-MM-DD'` (limite
   superior fixo!) antes de rodar.
2. Para o total por beneficiário (sem mês/tipo), remova `AnoMes`/`TpoEvento` do
   `GROUP BY`.
3. Leia o resultado: compare `VlrAntes` vs `VlrPos` e `QtdInternacoesAntes` vs
   `QtdInternacoesPos` por beneficiário — é o núcleo da análise de impacto da APS.
4. Para mais contexto da população Sírio como um todo, veja
   `aws_total_beneficiarios_aps.md`; para a versão com scores, `aws_tipos_de_eventos_aps_geral.md`.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — tabela central de despesa
- `queries\aws_tipos_de_eventos_aps_geral.md` — versão geral (Sírio + IRON, com scores)
- `queries\aws_total_beneficiarios_aps.md` — população APS por UF
- `relações\despesa.md` — junções de faturamento
- `relações\cadastro.md` — junções de cadastro (D021/D030/carteira)
