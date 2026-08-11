# Query: Partos — Base de Faturamento de Partos (Normal × Cesáreo)

> Arquivo: `queries\Query's\Partos.txt`
> Uso: extrair os **itens de faturamento de partos** (normal e cesáreo) desde
> 2024, enriquecidos com a conta TMS (`cod_ts_conta`), dados de autorização
> (profissional solicitante), situação da remessa e recurso vinculado.

---

## 1. Objetivo

A query seleciona de `faturamento_consolidado` todos os itens cujo serviço está
na **lista de partos** (26 códigos), exclui GSPs de recurso (`NroTpoGsp = 18`),
e classifica cada item em **Parto Normal** (21 códigos) ou **Parto Cesáreo**
(5 códigos). Junta ainda a conta TMS (via recepção da terceirizada), o
solicitante da autorização e a situação da remessa.

O resultado permite responder:
- "Quantos partos normais × cesáreos por mês/ano, cidade e contratado?"
- "Qual a conta TMS e o profissional solicitante de cada parto?"
- "A remessa foi devolvida? Tem situação registrada?"

---

## 2. Fluxo geral (CTEs)

```
Sem CTEs — um único SELECT DISTINCT com LEFT JOINs:

faturamento_consolidado F  (NroTpoGsp <> 18; NroServico IN 26 códigos; DtaAtendimento >= 2024-01-01)
  ├─► geap_ti027_recepcao_guia_tercerizada TI027   ON numeroguiaoperadora = NroGsp
  │      └─► ts_ctm_nr_contas C                     ON nrogspexterno = cod_ts_conta
  │             └─► ts_autorizacao A                ON num_pedido (profissional solicitante)
  ├─► geap_ti028_guia_finalizada_tercerizada TI028  ON NroGuiaFinalizada (dead)
  ├─► geap_ti029_batimento_remessa_tms TI029        ON num_grd + nrogsp (dead)
  ├─► geap_ti026_recepcao_tercerizada TI026         ON NroGuiaFinalizada (dead)
  ├─► geap_ps01_servico PS01 / geap_ps47_grupo_servico PS47 (dead)
  ├─► subquery r (faturamento_consolidado com NrotpoGsp = 18, row_number
  │      por NroGspVinculada+NroContratado)          ON NroGspVinculada = NroGsp (dead)
  ├─► ts_ctm_nr K / ts_situacao_remessa b           ON num_grd = NroLote (dead)
  └─► geap_ft001_guia_guia_devolvida GD              ON num_grd = NroLote (dead)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Fonte dos itens de parto (e da subquery de recursos) | ~226M |
| `geap_ti027_recepcao_guia_tercerizada` | bronze | Ponte GSP → `nrogspexterno` → conta TMS | — |
| `ts_ctm_nr_contas` | bronze | Conta TMS (`cod_ts_conta`) do parto | 21.167.447 |
| `ts_autorizacao` | bronze | Autorização: `nome_profissional_solic`, `crm_solicitante` | — |
| `geap_ti026/028/029` | bronze | Recepção/finalização/batimento da terceirizada — **joins mortos** | — |
| `geap_ps01_servico`, `geap_ps47_grupo_servico` | bronze | Serviço/grupo — **joins mortos** | — |
| `ts_ctm_nr`, `ts_situacao_remessa` | bronze | Situação da remessa — **joins mortos** | 2.042.831 / 52 |
| `geap_ft001_guia_guia_devolvida` | bronze | Devolução de guia — **join morto** | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| GSP × recepção terceirizada | `TI027.numeroguiaoperadora = F.NroGsp` |
| Recepção × conta TMS | `C.cod_ts_conta = TI027.nrogspexterno` |
| Conta × autorização | `A.num_pedido = C.num_pedido` |
| Remessa (morto) | `K.num_grd = CAST(F.NroLote AS VARCHAR)` |
| Recurso (morto) | `r.NroGspVinculada = F.NroGsp AND r.NroContratado = F.NroContratado` |
| Batimento (morto) | `TI029.num_grd = TI028.NroProtocoloExterno AND TI029.nrogsp = F.NroGsp` |

---

## 5. Detalhamento (estágios)

- Seleção base de `faturamento_consolidado` com `NroTpoGsp <> 18` (exclui recursos),
  `Nroservico IN (26 códigos de parto)` e `DtaAtendimento >= DATE '2024-01-01'`.
- `tipo_parto` por CASE: 21 códigos → `'Parto Normal'`; 5 códigos
  (31309054, 31309208, 95450289, 98310046, 98450204) → `'Parto Cesáreo'`; demais → `'Outro'`.
- Cadeia útil: `TI027` → `C` (conta TMS) → `A` (solicitante da autorização).
- **Joins mortos** (não alimentam nenhuma coluna de saída): `TI028`, `TI029`,
  `TI026`, `PS01`, `PS47`, subquery `r` (recursos), `K`, `b`, `GD`.
- `SELECT DISTINCT` deduplica as combinações.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `F.NroTpoGsp <> 18` | WHERE | exclui GSPs de recurso/vinculadas |
| `F.Nroservico IN (26 códigos)` | WHERE | **hardcoded** — lista de partos (21 normal + 5 cesáreo) |
| `F.DtaAtendimento >= DATE '2024-01-01'` | WHERE | **hardcoded** — janela mínima |
| Contratado/UF/período superior | não existe | filtrar externamente |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Tipo de parto | CASE por `NroServico`: 21 códigos → Normal; 5 códigos → Cesáreo; senão `'Outro'` |
| Exclusão de recurso | `NroTpoGsp <> 18` |
| Ano/Mês | `year(date(DtaAtendimento))` / `month(date(DtaAtendimento))` |
| Conta TMS | `C.cod_ts_conta` (via `TI027.nrogspexterno`) |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `CidadePrestador`, `UFPrestador` | Local do prestador |
| `IDCliente`, `idade`, `codcid1` | Beneficiário e diagnóstico |
| `tpointernacao_fat`, `carateratendimento_fat`, `desclasse` | Tipo de internação, caráter e classe |
| `nrocontratado`, `nmefantasia`, `nmegrpeconomico` | Contratado e grupo econômico |
| `Ano`, `Mes`, `anomes` | Competência do parto |
| `NroTpoGsp`, `NroGsp` | Tipo e número da GSP |
| `cod_ts_conta` | Conta TMS correspondente |
| `Autorizacao`, `nome_profissional_solic`, `crm_solicitante`, `nrocbosolicitante`, `descbosolicitante`, `nrocboexecutante`, `descboexecutante` | Autorização e profissionais (CBO) |
| `VlrCalculado`, `QtdPaga` | Valor calculado e quantidade |
| `NroServico`, `nmeservico` | Código e nome do serviço |
| `tipo_parto` | `'Parto Normal'` / `'Parto Cesáreo'` / `'Outro'` |

---

## 9. Cuidados e limitações

1. **Muitos joins mortos** (`TI028`, `TI029`, `TI026`, `PS01`, `PS47`, subquery `r`,
   `K`, `b`, `GD`): não alimentam a saída; podem multiplicar linhas em caso de
   duplicidade de chave (ex.: `K.num_grd` com várias linhas em `ts_ctm_nr`), apesar
   do `SELECT DISTINCT`.
2. **Situação da remessa e devolução não aparecem na saída** — apesar dos joins,
   nenhuma coluna de `K`/`b`/`GD` é selecionada.
3. **Lista de códigos hardcoded**: revisar periodicamente (a classificação Normal ×
   Cesáreo depende da lista).
4. **Subquery `r` (recursos) é cara**: varre `faturamento_consolidado` com
   `NrotpoGsp = 18` inteiro para um join que não usa coluna de saída — pode ser removida.
5. **Ponte TI027 → conta TMS**: se `numeroguiaoperadora` não bater com `NroGsp`
   (formatos diferentes), `cod_ts_conta` fica NULL.
6. **Sem `LIMIT` e sem filtro superior de data** — varre 2024+ do consolidado.

---

## 10. Como usar numa demanda

1. Para escopo pontual, filtre externamente por `nrocontratado`, `UFPrestador`
   ou `Ano/Mes`.
2. Leia o resultado:
   - `tipo_parto` separa normal × cesáreo; `Ano`/`Mes`/`CidadePrestador` permitem
     séries e mapas.
   - `cod_ts_conta` permite rastrear o parto na TMS (remessa/recurso).
   - `nome_profissional_solic`/`crm_solicitante` identificam o solicitante.
3. Se precisar de situação de remessa/devolução, adicione colunas de `K`/`b`/`GD`
   (joins já existem).

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela-fonte
- `bronze\ts_ctm_nr_contas.md` — contas TMS (cadeia conta × autorização)
- `bronze\ts_ctm_nr.md` — remessas (situação/devolução — joins mortos)
- `bronze\ts_situacao_remessa.md` — dicionário de situações de remessa
- `bronze\geap_ti029_batimento_remessa_tms.md` — batimento TMS × GSP (join morto)
- `queries\remessa_reconciliacao_tms_sisgeap.md` — contexto TI026/28/29 e GSP de recurso (18)
