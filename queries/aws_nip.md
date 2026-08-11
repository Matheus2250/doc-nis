# Query: Lista Geral de NIPs (Notificações de Intermediação Preliminar - ANS)

> Arquivo: `queries\Query's\AWS - NIP.txt`
> Uso: levantar os registros de NIP (ANS) a partir de 2023 com dados do detalhamento,
> motivos (principal/complementar) e situação GEAP — base de consulta para demandas de
> NIP (relacionada à query de SLA de questionamentos).

---

## 1. Objetivo

A query é a **base de leitura dos NIPs**: junta o registro de notificação
(`geap_nip001_ans_registro_notificacao`) com o detalhamento do NIP
(`geap_nip007_ans_detalhamento_nip`) e os dicionários de motivo principal, motivo
complementar e situação GEAP.

Permite responder: "quais NIPs existem desde 2023?", "qual o motivo principal/
complementar de cada um?", "qual a situação GEAP (status ANS) e há liminar?",
"qual o beneficiário (matrícula, UA) e a natureza do NIP?".

---

## 2. Fluxo geral (CTEs)

Sem CTEs — junção direta:

```
geap_nip001_ans_registro_notificacao NIP001
   │ JOIN geap_nip007_ans_detalhamento_nip NIP007 (NroGeapNip)
   ├─ LEFT geap_nip009_ans_motivo_principal_nip      (NroMtvPrincipal)
   ├─ LEFT geap_nip011_ans_motivo_complementar_nip   (NroMtvComplementar)
   └─ LEFT geap_nip025_ans_status_nip_geap           (NroSituacaoGeap)
        ▼
SELECT ... WHERE NIP001.DtaNotificacao >= date '2023-01-01'
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_nip001_ans_registro_notificacao` | bronze | Registro da notificação ANS (número do NIP, demanda, protocolo, natureza) | — |
| `geap_nip007_ans_detalhamento_nip` | bronze | Detalhamento: beneficiário, motivos, situação GEAP, UA, liminar, assunto | — |
| `geap_nip009_ans_motivo_principal_nip` | bronze | Dicionário do motivo principal | — |
| `geap_nip011_ans_motivo_complementar_nip` | bronze | Dicionário do motivo complementar | — |
| `geap_nip025_ans_status_nip_geap` | bronze | Dicionário de situação do NIP no GEAP | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Notificação × detalhamento | `NIP001.NroGeapNip = NIP007.NroGeapNip` |
| Motivo principal | `NIP007.NroMtvPrincipal = NIP009.NroMtvPrincipal` |
| Motivo complementar | `NIP007.NroMtvComplementar = NIP011.NroMtvComplementar` |
| Situação GEAP | `NIP007.NroSituacaoGeap = NIP025.NroSitucaoGeap` (coluna com typo no schema — como está no SQL) |

---

## 5. Detalhamento (estágios)

1. `NIP001` (JOIN interno com `NIP007` — só NIPs com detalhamento).
2. LEFT JOINs dos 3 dicionários para traduzir motivos e situação.
3. Saída com beneficiário (`NroInscricao`/`SeqCliente`/`Matricula` = concat `inscricao-seq`),
   `SglUaBeneficiario`, `NroCarta`, `StaLiminar`, `DesAssuntoAns`.
4. Filtro temporal único: `DtaNotificacao >= 2023-01-01`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NIP001.DtaNotificacao >= date '2023-01-01'` | WHERE | **hardcoded** — recorte temporal; ajustar conforme a demanda |

---

## 7. Regras de negócio

- `Matricula = CONCAT(NroInscricao, '-', SeqCliente)` — padrão do acervo.
- `NroSituacaoGeap` é o status GEAP do NIP (7 = finalizada, conforme usado na query de SLA NIP).
- `StaLiminar` (flag de liminar judicial) e `NroCarta` são expostos crus.
- Sem filtro de situação/motivo: retorna **todos** os NIPs do período (é uma base, não um recorte).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroGeapNip`, `NroDemanda`, `NroProtocolo` | Identificação do NIP |
| `DtaNotificacao`, `DtaAtualizacao`, `NaturezaNip` | Datas e natureza da notificação |
| `NroInscricao`, `SeqCliente`, `Matricula` | Beneficiário |
| `SglUaBeneficiario`, `NroMtvPrincipal`, `DesMtvPrincipal` | UA e motivo principal |
| `NroMtvComplementar`, `DesMtvComplementar` | Motivo complementar |
| `NroLotacaoResponsavel`, `SglUaNip`, `CodCidadeNip` | Área responsável/UA do NIP |
| `NroCarta`, `StaLiminar`, `DesAssuntoAns` | Carta, liminar e assunto ANS |
| `NroSituacaoGeap`, `NmeSituacao` | Situação GEAP e descrição |

---

## 9. Cuidados e limitações

1. **Sem filtro de situação/motivo**: o resultado pode ser grande — use filtros externos (`NroSituacaoGeap`, `NroMtvPrincipal`) para recortar.
2. **Typo no schema**: o join com `nip025` usa `NroSitucaoGeap` (como definido na tabela bronze) — manter a grafia exata do SQL.
3. **JOIN interno com `nip007`**: NIPs sem detalhamento não aparecem (ex.: notificação sem preenchimento do detalhe).
4. **Recorte 2023 hardcoded**: ajustar para janelas diferentes (ex.: 2026 para demandas atuais).
5. Não traz questionamentos/respostas — para SLA de questionamento, usar `queries\aws_sla_nip.md`.

---

## 10. Como usar numa demanda

1. Ajuste `DtaNotificacao >= 'AAAA-MM-DD'` para o período da demanda.
2. Filtre externamente por `NroSituacaoGeap` (status), `NaturezaNip`, `StaLiminar` ou `NroMtvPrincipal` conforme o caso.
3. Cruze `NroGeapNip` com a query de SLA NIP para ver o ciclo de questionamentos daquele NIP.
4. Use `Matricula`/`NroInscricao` para enriquecer com beneficiário/faturamento.

---

## 11. Referências relacionadas

- `queries\aws_sla_nip.md` — query companheira do acervo (SLA dos questionamentos por NIP, usa as mesmas tabelas `nip*`)
- `relações\cadastro.md` — contexto de beneficiários e cadastro (matrícula)
