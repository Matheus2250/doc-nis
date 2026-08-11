# Query: Oncologia — Base de Faturamento Oncológico (layout de relatório)

> Arquivo: `queries\Query's\Oncologia.txt`
> Uso: extrair a **base de faturamento oncológico** a partir de
> `faturamento_consolidado` (subgrupos SIP de oncologia, excluindo uma lista de
> serviços), com layout fixo de colunas (muitas preenchidas com NULL para
> casar com um relatório) e enriquecimento de cliente, plano, conveniada,
> contratado e grupo econômico.

---

## 1. Objetivo

A query seleciona os itens de faturamento cujo **subgrupo SIP** é de oncologia
(`NroSubGrpSIP IN (3030, 3035, 8102, 8103, 8104)`), a partir de 2024 até hoje,
**excluindo** uma lista fixa de serviços (≈150 códigos `30301xxx`–`30313xxx` e
`30909xxx`), e projeta o resultado num **layout de relatório** com colunas
padronizadas (algumas sempre NULL).

O resultado permite responder:
- "Quais itens de oncologia foram faturados desde 2024 (quantidade, valores)?"
- "Por beneficiário (matrícula), contratado, plano, UF, grupo econômico?"
- "Qual a distribuição por subgrupo/grupo SIP e serviço?"

---

## 2. Fluxo geral (CTEs)

```
Sem CTEs — um único SELECT com LEFT JOINs de enriquecimento:

faturamento_consolidado F
  ├─► geap_d030_cliente D030      ON nroinscricao + seqcliente (nome do cliente)
  ├─► geap_ps71_plano PS71        ON nroplano (desplano)
  ├─► geap_d027_conveniada D027   ON nroconveniada (nmeconveniada)
  ├─► geap_d024_contratado D024   ON nrocontratado (cep, pessoafisjur)
  ├─► geap_pr166_grupo_economico_raiz_cnpj PR166 ON codcgccpf = nroraizcnpj
  └─► geap_pr165_grupo_economico PR165 ON grupoeconomicoid (nmegrpeconomico)

WHERE NroSubGrpSIP IN (3030,3035,8102,8103,8104)
  AND YEAR(Dtaatendimento) >= 2024 AND Dtaatendimento <= current_date
  AND NroServico NOT IN (…≈150 códigos…)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Fonte de utilização (já traz nomes de serviço/SIP/contratado) | ~226M |
| `geap_d030_cliente` | bronze | Nome do cliente | — |
| `geap_ps71_plano` | bronze | Nome do plano | — |
| `geap_d027_conveniada` | bronze | Nome da conveniada | — |
| `geap_d024_contratado` | bronze | CEP e pessoa física/jurídica do contratado | — |
| `geap_pr166_grupo_economico_raiz_cnpj` | bronze | Raiz do CNPJ do contratado → grupo econômico | — |
| `geap_pr165_grupo_economico` | bronze | Nome do grupo econômico | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Cliente | `nroinscricao` + `seqcliente` |
| Plano | `nroplano` |
| Conveniada | `nroconveniada` |
| Contratado | `nrocontratado` |
| Grupo econômico | `codcgccpf = nroraizcnpj` → `grupoeconomicoid` |

---

## 5. Detalhamento (estágios)

- Seleção direta de colunas de `faturamento_consolidado` (a tabela já é
  consolidada: `anomes`, `nrotpogsp`, `autorizacao`, `idade`, `ua`, `ufbeneficiario`,
  `cidadebeneficiario`, `nmecontratado`, `ufprestador`, `cidadeprestador`, `idmf`,
  `desclasse`, `nmeservico`, `qtdpaga`, valores, etc.).
- **Colunas sempre NULL** (layout de relatório): `CodUsoX`, `NroGspVinculada`,
  `Guia Principal`, `Dta_autorizacao`, `Dtacalculo`, `DtaQuitada`, `NroPagamento`,
  `SitProcessamento`, `SitDescricao`, `CIB`, `DtaAdesao`, `dtacancelamento`,
  `NrotabServico`.
- Enriquecimento LEFT JOIN: nome do cliente, plano, conveniada, dados do
  contratado e grupo econômico.
- `BaseDeOrigem = 'faturamento_consolidado'` fixo.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NroSubGrpSIP IN (3030,3035,8102,8103,8104)` | WHERE | **hardcoded** — subgrupos SIP de oncologia |
| `YEAR(F.Dtaatendimento) >= 2024 AND F.Dtaatendimento <= current_date` | WHERE | janela desde 2024 (hardcoded) |
| `F.NroServico NOT IN (…≈150 códigos 30301xxx–30313xxx e 30909xxx)` | WHERE | **hardcoded** — exclusões da base oncológica |
| Contratado/plano/UF | não existe | filtrar externamente |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Escopo oncológico | subgrupos SIP `3030, 3035, 8102, 8103, 8104` |
| Exclusões | lista fixa de `NroServico` (codificações `30301xxx`–`30313xxx` e `30909xxx`) |
| Layout fixo | colunas sem dado recebem literal `NULL` (compatibilidade com relatório) |
| Origem | `'faturamento_consolidado'` como rótulo `BaseDeOrigem` |

> A lista de exclusão (NroServico) e os subgrupos devem ser revistos junto ao
> negócio oncológico — são hardcoded e podem ficar defasados.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `DT_OCORR` (`anomes`), `Dtaatendimento` | Data/competência do evento |
| `Tipo Guia` (`nrotpogsp`), `NroGsp`, `NroAutorizacao` | Identificação da guia e autorização |
| `DtaBaseCalculo`, `DtaEntrada` | Datas do fluxo |
| `Matrícula` (`idcliente`), `Nroinscricao`, `SeqCliente`, `nmecliente`, `idade` | Beneficiário |
| `NroPlano`, `desplano`, `NroConveniada`, `nmeconveniada` | Plano e conveniada |
| `nroua`, `ua`, `UF_Benef`, `cidadebeneficiario` | Local do beneficiário |
| `GRUPO ECONOMICO` (`nmegrpeconomico`) | Grupo econômico do contratado |
| `NroContratado`, `nmecontratado`, `UF_Prestador`, `Cidade`, `cep`, `PessoaFisJur`, `CPF_CNPJ` (`idmf`), `desclasse` | Prestador/contratado |
| `Grupo sip`, `SubGrupo sip`, `NroServico`, `NmeServico` | Serviço e hierarquia SIP |
| `QtdServico`, `VlrTotalItem`, `VlrTotalItemInfPrest`, `VlrCalculadoItem`, `VlrParticipacaoItem`, `vlrglosa` | Quantidade e valores do item |
| `BaseDeOrigem` | `'faturamento_consolidado'` |

---

## 9. Cuidados e limitações

1. **Colunas NULL por layout**: `DtaQuitada`, `NroPagamento`, `CIB`, etc. são
   literais NULL — não procurar esses dados nesta query.
2. **Lista de exclusão hardcoded** (~150 códigos): validar com o negócio antes de
   usar em períodos futuros; novos serviços de oncologia podem ser excluídos por engano.
3. **Sem filtro de contratado**: base nacional desde 2024 — volume alto; filtrar
   externamente por contratado/plano para demandas pontuais.
4. **`faturamento_consolidado` já é consolidado** (não é o detalhe item a item das
   tabelas brutas) — para reconciliação por folha/item usar a base FT/PPE.
5. **Sem `LIMIT`**: a query pode retornar milhões de linhas — sempre filtrar por
   competência/contratado.

---

## 10. Como usar numa demanda

1. Para demanda de um contratado/período: acrescente `WHERE F.nrocontratado = ...`
   e/ou `AND F.anomes >= ...` externamente.
2. Leia o resultado:
   - `Grupo sip`/`SubGrupo sip` permitem agrupar por tipo de tratamento oncológico.
   - `vlrglosa` > 0 indica itens com diferença informado × calculado.
   - `UF_Benef` × `UF_Prestador` mostram o fluxo assistencial.
3. Se a demanda exigir o detalhe por folha/item ou colunas hoje NULL, troque a fonte
   pela base FT/PPE (`queries\faturamento_consolidado_base.md`).

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela-fonte
- `queries\indicadores_rastreio_oncologia_aws.md` — indicadores de rastreio oncológico (mesmo domínio)
- `queries\faturamento_consolidado_base.md` — versão item a item nas tabelas brutas FT/PPE
- `relações\despesa.md` — junções do domínio de faturamento/despesa
- `bronze\geap_d024_contratado.md` — cadastro do contratado (dimensão usada)
