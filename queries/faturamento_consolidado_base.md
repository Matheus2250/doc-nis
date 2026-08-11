# Query: Faturamento Consolidado — Base (SISGEAP item a item, multi-origem)

> Arquivo: `queries\Query's\Faturamento Consolidado - Base.txt`
> Uso: montar a **base de faturamento item a item** (nível guia × folha × item) a partir
> das tabelas brutas do SISGEAP (FT001/FT002/FT003 e D101/D103), cobrindo guias
> quitadas, em faturamento, OK e integração GEAP, enriquecida com regulação,
> beneficiário, contratado, serviço, SIP, plano e dados de internação.

---

## 1. Objetivo

A query consolida **7 origens de faturamento** num único formato de saída, no
nível de item (GSP × folha × item), com colunas padronizadas:

| Origem | Tabelas | `Tabela` (rótulo) |
|---|---|---|
| Guias quitadas | `geap_ft001/002/003_guia_quitada` | `GUIA_QUITADA` |
| Faturamento OK | `geap_ft001/002/003_faturamento_ok` | `FATURAMENTO_OK` |
| Faturamento | `geap_ft001/002/003_faturamento` | `FATURAMENTO` |
| PPE quitadas | `geap_d101/d103_guia_quitada` | `PPE_GUIA_QUITADA` |
| PPE OK | `geap_d101/d103_faturamento_ok` | `PPE_FATURAMENTO_OK` |
| PPE | `geap_d101/d103_faturamento` | `PPE_FATURAMENTO` |
| Integração GEAP | `geap_ft001/002/003_geapintegracao` | `GEAP_INTEGRACAO` |

O resultado permite responder:
- "Quais itens foram pagos/calculados/glosados para uma GSP ou contratado?"
- "Qual o CID, caráter, regime, tipo de internação e acomodação de cada guia?"
- "Quem é o beneficiário (idade, sexo, UF) e o prestador (grupo econômico, classe)?"
- "A GSP veio da regulação? É guia Mãe ou Filha? Qual a autorização?"

---

## 2. Fluxo geral (CTEs)

```
REGULACAO (RT001 regulacao_tiss + RT001 geapintegracao)   FAT (7 ramificações UNION ALL)
│  NroSenhaAutorizacao, NroSenhaAutorizacaoMae,           │  FT003/D103 (item) + FT001/D101 (guia) + FT002 (detalhe)
│  TpoGsp Mãe/Filha, dados de internação da regulação     │  VlrGlosa = Informado − Calculado
▼                                                         ▼
FAT (7 origens em UNION ALL) ──────────────────────► SELECT final
                                                         │  LEFT JOIN dims: D030 (cliente), CL81/D044 (UF/cidade),
                                                         │  PS01/PS50/PS49 (serviço/SIP), D024/D045 (contratado/classe),
                                                         │  PR166/PR165 (grupo econômico), D027 (conveniada),
                                                         │  GS11a..j (dicionários), PS71 (plano), DM031 (faixa etária),
                                                         │  D038 (UA) — tudo LEFT JOIN (não perde itens)
                                                         ▼
                                            Resultado (com `limit 100`!)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_ft001_guia_guia_quitada` / `_faturamento_ok` / `_faturamento` | bronze | Cabeçalho da guia (protocolo, datas, cliente, contratado, autorização) | — |
| `geap_ft002_guia_detalhe_guia_quitada` / `_faturamento_ok` / `_faturamento` | bronze | Detalhe da guia (CIDs, internação, acomodação, caráter) | — |
| `geap_ft003_item_guia_quitada` / `_faturamento_ok` / `_faturamento` | bronze | Itens (serviço, qtd, valores informado/calculado/participação) | — |
| `geap_d101_guia_guia_quitada` / `_faturamento_ok` / `_faturamento` | bronze | Guias do **PPE** (pré/pós-eventos) | — |
| `geap_d103_item_guia_quitada` / `_faturamento_ok` / `_faturamento` | bronze | Itens do PPE | — |
| `geap_ft001/002/003_geapintegracao` | bronze | Guias da **integração GEAP** (só inclui o que não existe nas outras bases desde 2024) | — |
| `geap_rt001_solicitacao_autorizacao_regulacao_tiss` / `_geapintegracao` | bronze | Regulação: autorização, guia mãe/filha, internação autorizada | — |
| `geap_d030_cliente`, `geap_cl81_endereco_cliente`, `geap_d044_cidade` | bronze | Beneficiário (sexo, nascimento) e endereço/UF/cidade | — |
| `geap_ps01_servico`, `geap_ps50_sub_grupo_sip`, `geap_ps49_grupo_sip` | bronze | Nome do serviço e hierarquia SIP | — |
| `geap_d024_contratado`, `geap_d045_classe_contratado`, `geap_d027_conveniada` | bronze | Prestador (nome, fantasia, UF, classe, conveniada) | — |
| `geap_pr166_grupo_economico_raiz_cnpj`, `geap_pr165_grupo_economico` | bronze | Grupo econômico do prestador (via CNPJ) | — |
| `geap_gs11_tabela_generica` | bronze | Dicionários: tipo internação, regime, modalidade, caráter, acomodação | — |
| `geap_ps71_plano` | bronze | Nome do plano | — |
| `geap_d038_orgao_local` | bronze | Sigla da UA (órgão local) | — |
| `geap_ti026_recepcao_tercerizada`, `geap_ti028_guia_finalizada_tercerizada`, `geap_ti029_batimento_remessa_tms` | bronze | Usados só na ramificação `GEAP_INTEGRACAO` (filtro de envio/batimento) | — |
| `faixa_etaria` | prata | Faixa etária ANS por idade | — |

> As tabelas `geap_ft*`/`geap_d*` (faturamento bruto) **não possuem documentação
> própria** no repositório; o padrão de referência é `prata\faturamento_consolidado.md`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Guia × detalhe × item | `NroGsp` (FT001→FT002→FT003; D101→D103) |
| Regulação | `FAT.NroAutorizacao` = `REGULACAO.NroSenhaAutorizacao` |
| Beneficiário | `NroInscricao` + `SeqCliente` (D030, CL81) |
| Serviço/SIP | `NroServico` → `geap_ps01_servico` → `NroSubGrpSip` → `NroGrpSIP` |
| Contratado | `NroContratado` (D024, D045, PR166 via `CodCgcCpf`/`NroRaizCnpj`) |
| Conveniada | `NroConveniada` (D027) |
| Plano | `NroPlano` (PS71) |
| Faixa etária | `date_diff('year', D030.DtaNascimento, F.DtaAtendimento)` = `NroIdade` |
| Dicionários GS11 | `SeqTabela` = código + `NmeTabela` = nome da tabela (ex.: `'TIPO INTERNACAO'`) |
| Integração GEAP | `NroGuiaFinalizada` (TI028/TI026); `num_grd` + `nrogsp` (TI029) |

---

## 5. CTE a CTE

### `REGULACAO`
- `SELECT DISTINCT` sobre `geap_rt001_solicitacao_autorizacao_regulacao_tiss`
  **UNION ALL** `geap_rt001_solicitacao_autorizacao_geapintegracao`.
- Na 2ª ramificação a coluna é `NroTpoAcomodacao` (não `NroTpoAcomodacaoAutorizada`).
- `TpoGsp`: `'Mãe'` se `NroSenhaAutorizacaoMae IS NULL`, senão `'Filha'`.

### `FAT` — as 7 origens em UNION ALL
- Ramificações FT (3) e PPE (3): `INNER JOIN` guia×detalhe×item, filtro
  `YEAR(DtaAtendimento) >= 2020`.
- Ramificações PPE: `NroTpoGsp = 3` fixo, `NroItemExterno = NULL`, campos de
  internação nulos, `VlrTotalInformadoPrestador` = `vlrprevisto`, CID em `CodCid1`.
- `QtdPaga` = `CAST(QtdServico AS INT)`; `VlrGlosa` = `VlrTotalInformadoPrestador − VlrCalculado`.
- `IDCliente` = `NroInscricao-NroSeqCliente`.
- **Ramificação `GEAP_INTEGRACAO`**: LEFT JOINs (item/detalhe podem ser NULL);
  filtra só o que **não existe** nas demais bases desde 2024 (`CTE.NroGsp IS NULL`,
  onde `CTE` é um UNION de GSPs das 6 outras origens com `DtaAtendimento >= 2024-01-01`)
  e exige envio à terceirizada: `TI026.StaEnvio = 'A' AND TI028.StaEnvio = 'A'`
  e competência `(YEAR*100+MONTH) >= 202401`. É a única ramificação que preenche
  `NroItemExterno` (vem de FT003).

### `SELECT` final
- Enriquecimento por LEFT JOIN (não perde itens sem dimensão).
- `REGULACAO` ligada por `F.NroAutorizacao = R.NroSenhaAutorizacao`.
- `AnoMes` = `YEAR*100+MONTH` da data de atendimento; `Idade` por `date_diff`.
- `CaraterAtendimento_Fat` via CASE (ver §7).
- **`limit 100`** no final — a query como está só retorna 100 linhas!

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `YEAR(FT003.DtaAtendimento) >= 2020` | 6 ramificações do `FAT` | hardcoded — janela mínima de análise |
| `(YEAR*100+MONTH) >= 202401` | ramificação `GEAP_INTEGRACAO` | competência mínima da integração |
| `TI026.StaEnvio = 'A' AND TI028.StaEnvio = 'A'` | ramificação `GEAP_INTEGRACAO` | só guias com envio ativo à terceirizada |
| `CTE.NroGsp IS NULL` | ramificação `GEAP_INTEGRACAO` | dedupe contra as 6 origens (desde 2024) |
| `DtaInibicao IS NULL OR DtaInibicao > CURRENT_DATE` | CL81 | só endereço vigente |
| `limit 100` | SELECT final | **limite de desenvolvimento** — remover para produção |
| Filtro por contratado/serviço/data | não existe | deve ser aplicado externamente (a query varre tudo) |

---

## 7. Regras de negócio

| Regra | Expressão |
|---|---|
| Glosa do item | `VlrGlosa = VlrTotalInformadoPrestador − VlrCalculado` |
| Quantidade paga | `CAST(QtdServico AS INT)` |
| Tipo de GSP (regulação) | `'Mãe'` se `NroSenhaAutorizacaoMae IS NULL`, senão `'Filha'` |
| GSP do PPE | `NroTpoGsp = 3` fixo |
| Caráter de atendimento (faturamento) | `'1'` → `'Eletivo'`; `'2'` → `'Urgência / Emergência'`; `'0'` → `'Eletivo'`; senão `GS11e.tTxt` (modalidade da regulação) |
| Idade | `date_diff('year', DtaNascimento, DtaAtendimento)` |
| Faixa etária ANS | join `prata.faixa_etaria` por `NroIdade` |
| Competência | `YEAR*100 + MONTH(DtaAtendimento)` (`AnoMes`) |

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroGsp`, `NroFolha`, `NroItem`, `NroItemExterno` | Chave do item faturado (externo só na integração) |
| `NroProtocolo`, `DtaEntrada`, `DtaBaseCalculo` | Protocolo e datas do fluxo da guia |
| `DtaAtendimento`, `AnoMes` | Data/competência do atendimento |
| `NroServico`, `NmeServico`, `NroGrpSIP`, `NmeGrpSIP`, `NroSubGrpSIP`, `NmeSubGrpSIP` | Serviço e hierarquia SIP |
| `QtdPaga`, `VlrTotalInformadoPrestador`, `VlrCalculado`, `VlrGlosa`, `VlrParticipacao` | Quantidade e valores do item |
| `NroInscricao`, `SeqCliente`, `IDCliente`, `Sglsexo`, `FaixaEtaria`, `Idade` | Beneficiário |
| `UFBeneficiario`, `NroCidadeBeneficiario`, `CidadeBeneficiario` | Local de residência (CL81 vigente) |
| `NroContratado`, `NmeContratado`, `UFPrestador`, `CidadePrestador`, `IdMF`, `NmeFantasia`, `DesClasse`, `Nmegrpeconomico` | Prestador e grupo econômico |
| `Autorizacao`, `TpoAut`, `NroSenhaAutorizacao(Mae)` | Autorização e relação mãe/filha |
| `NroTpoInternacao_Reg/_Fat`, `TpoInternacao_Reg/_Fat`, `NroRegimeInternacao_Reg/_Fat`, `RegimeInternacao_Reg/_Fat`, `NroCaraterAtedimento_Reg/_Fat`, `CaraterAtendimento_Reg/_Fat`, `NroTpoAcomodacao_Reg/_Fat`, `Acomodacao_Reg/_Fat` | Internação conforme **regulação** × **faturamento** |
| `CodCid1`, `CodCid2` | Diagnósticos da guia |
| `Tabela` | Origem da linha (`GUIA_QUITADA`, `FATURAMENTO`, `FATURAMENTO_OK`, `PPE_*`, `GEAP_INTEGRACAO`) |

---

## 9. Cuidados e limitações

1. **`limit 100` hardcoded** — a query retorna apenas 100 linhas; remover antes de usar em demanda.
2. **UNION ALL com número de colunas divergente**: a 1ª ramificação (`GUIA_QUITADA`)
   seleciona **31 colunas** (falta `NroTpoItem`), enquanto as demais selecionam 32.
   Como `UNION ALL` exige o mesmo número de colunas, **a query falha na execução**
   — incluir `FT003.NroTpoItem` na 1ª ramificação antes de rodar.
3. **Ramificação `GEAP_INTEGRACAO` é estruturalmente diferente**: usa LEFT JOIN
   (item/detalhe podem ser NULL), colunas nulas podem aparecer; o filtro
   `CTE.NroGsp IS NULL` depende de as 6 origens estarem atualizadas para deduplicar.
4. **Joins mortos no `SELECT` final**: `GS11f`, `GS11g`, `GS11h` (caráter de
   internação) não são usados — o CASE de `CaraterAtendimento_Fat` usa apenas
   `GS11e.tTxt` no `ELSE`.
5. **Joins mortos na ramificação `GEAP_INTEGRACAO`**: `PS01`, `PS50`, `PS49`,
   `PS47`, `TI029`, `D024` são LEFT JOINados dentro do CTE sem selecionar colunas
   (o `SELECT` final refaz o join de serviço/SIP/contratado).
6. **Sem filtro de contratado/data no final** — varre todas as guias desde 2020
   (2024 na integração); o custo é alto e o `limit 100` esconde isso.
7. **`REGULACAO` por autorização apenas**: GSPs sem autorização (ou autorização
   ausente nas RT001) ficam sem os campos `_Reg` (internação da regulação).
8. **PPE**: `NroTpoGsp = 3` fixo e campos de internação nulos — não comparar
   `_Reg × _Fat` para linhas PPE.

---

## 10. Como usar numa demanda

1. Corrija a 1ª ramificação: adicione `FT003.NroTpoItem` na lista de colunas do bloco `GUIA_QUITADA`.
2. Remova o `limit 100`.
3. Para demandas específicas, filtre externamente (`WHERE ...`) por `NroContratado`,
   `AnoMes`, `NroServico`, `NroSubGrpSIP` ou `Tabela` — ou acrescente o filtro ao final da query.
4. Leia o resultado:
   - `VlrGlosa > 0` → item com diferença entre informado e calculado.
   - `Tabela` distingue o estágio do fluxo (quitada × faturamento × integração).
   - Compare `*_Reg` × `*_Fat` para identificar divergência entre o autorizado na regulação e o faturado.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — visão consolidada (camada prata) do mesmo dado
- `prata\faixa_etaria.md` — dimensão usada na coluna `FaixaEtaria`
- `relações\despesa.md` — junções do domínio de faturamento/despesa
- `relações\cadastro.md` — beneficiário, contratado e endereços (D030/CL81/D024)
- `queries\remessa_reconciliacao_tms_sisgeap.md` — contexto das TI028/TI029 (envio à terceirizada)
- `bronze\README.md` — convenções do banco bronze (tabelas `geap_ft*`/`geap_d*` sem doc própria)
