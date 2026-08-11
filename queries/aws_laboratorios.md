# Query: Faturamento de Laboratórios (2024+, classe 21) com grupo econômico

> Arquivo: `queries\Query's\AWS - Laboratórios.txt`
> Uso: analisar o faturamento de **laboratórios** (contratados da classe 21) a partir
> de 2024 — por GSP/item de conta, com valores informado/calculado/glosa, serviço e
> grupo/subgrupo SIP, UF do beneficiário, contratado (UF/cidade/fantasia) e **grupo
> econômico do laboratório** (via raiz de CNPJ).

---

## 1. Objetivo

Para cada linha de faturamento de laboratório (filtro `D045.NroClasse = 21`), a query
expõe:

- identificação da conta (`NroGsp`, `NroFolha`, `NroItem`) e datas;
- o serviço e a classificação SIP (`NmeServico`, `NmeGrpSIP`, `NmeSubGrpSIP`);
- valores informados, calculados e a **glosa** (`informado − calculado`);
- beneficiário (UF), contratado (UF, cidade, fantasia, classe) e o **grupo econômico**
  do laboratório (`NmeGrpEconomico`), consolidado por raiz de CNPJ.

Permite responder: "qual o volume e a glosa por laboratório/grupo econômico?",
"quais exames (subgrupos SIP) concentram a glosa?", "quanto cada rede de laboratórios
faturou por mês?" — base para negociação e auditoria de rede de laboratórios.

---

## 2. Fluxo geral (CTEs)

Sem CTEs — junção direta com `SELECT DISTINCT`:

```
prata.faturamento_consolidado NIS
   │ INNER JOIN geap_viw001_cliente_informacao_geral (NroInscricao+SeqCliente) → UF
   │ LEFT JOIN geap_ps01_servico PS01              (NroServico) → NmeServico
   │ LEFT JOIN geap_ps50_sub_grupo_sip PS50        (NroSubGrpSip) → NmeSubGrpSIP
   │ LEFT JOIN geap_ps49_grupo_sip PS49            (NroGrpSIP) → NmeGrpSIP
   │ LEFT JOIN geap_d024_contratado D024           (NroContratado) → nome/fantasia/cidade
   │ LEFT JOIN geap_d045_classe_contratado D045    (NroClasse) → DesClasse
   │ LEFT JOIN geap_pr166_grupo_economico_raiz_cnpj PR166 (CodCgcCpf = NroRaizCnpj)
   │ LEFT JOIN geap_pr165_grupo_economico PR165    (GrupoEconomicoId) → NmeGrpEconomico
   ▼
WHERE YEAR(NIS.DtaAtendimento) >= 2024
  AND D045.NroClasse = 21
  (+ 2 filtros comentados)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Fato — contas de faturamento (GSP/folha/item, valores, contratado) | ~226M |
| `geap_viw001_cliente_informacao_geral` | bronze | Beneficiário → UF (`Uf`) | — |
| `geap_ps01_servico` | bronze | Serviço → nome do serviço | — |
| `geap_ps50_sub_grupo_sip` | bronze | Serviço → subgrupo SIP | — |
| `geap_ps49_grupo_sip` | bronze | Subgrupo → grupo SIP | — |
| `geap_d024_contratado` | bronze | Contratado → nome/fantasia/UF/cidade, classe, CNPJ | — |
| `geap_d045_classe_contratado` | bronze | Classe do contratado → `DesClasse` (filtro `NroClasse = 21`) | — |
| `geap_pr166_grupo_economico_raiz_cnpj` | bronze | Raiz de CNPJ → `GrupoEconomicoId` | — |
| `geap_pr165_grupo_economico` | bronze | Grupo econômico → nome (`NmeGrpEconomico`) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Fato × beneficiário | `NIS.NroInscricao = VIW001.NroInscricao AND NIS.SeqCliente = VIW001.SeqCliente` (INNER) |
| Fato × serviço | `NIS.NroServico = PS01.NroServico` |
| Serviço × subgrupo | `PS01.NroSubGrpSip = PS50.NroSubGrpSIP` |
| Subgrupo × grupo | `PS50.NroGrpSIP = PS49.NroGrpSIP` |
| Fato × contratado | `NIS.NroContratado = D024.NroContratado` |
| Contratado × classe | `D024.NroClasse = D045.NroClasse` |
| Contratado × grupo econômico | `D024.CodCgcCpf = PR166.NroRaizCnpj` e `PR166.GrupoEconomicoId = PR165.GrupoEconomicoId` |

---

## 5. Detalhamento (estágios)

1. **Fato** `faturamento_consolidado` com `INNER JOIN` ao beneficiário (VIW001) — linhas sem beneficiário cadastrado somem.
2. **Dicionários de serviço** (PS01/PS50/PS49) em cadeia — traduzem o serviço para nome, subgrupo e grupo SIP.
3. **Contratado** (D024) com classe (D045), cidade/UF/fantasia e `IdMF`.
4. **Grupo econômico**: D024 → raiz de CNPJ (PR166) → grupo econômico (PR165) — um grupo pode ter vários CNPJs (um contratado por CNPJ).
5. **Derivações**: `VALORGLOSA = VlrTotalInformadoPrestador − VlrCalculado`; `ANOATEND`/`MESATEND` via `YEAR`/`MONTH`.
6. `SELECT DISTINCT` no final.
7. **Comentados**: CASE de caráter de atendimento (`FT002` — tabela **não está no FROM**), `GS11.tTxt` (tipo de intermediação) e os filtros de grupo econômico/regulação.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `YEAR(NIS.DtaAtendimento) >= 2024` | WHERE | **hardcoded** — recorte temporal (não-sargável sobre `DtaAtendimento`) |
| `D045.NroClasse = 21` | WHERE | **hardcoded** — classe de contratado do recorte (laboratórios, conforme o nome da query) |
| `--AND PR166.GrupoEconomicoId IN ('6', '10', '12')` | comentado | restringe a grupos econômicos específicos |
| `--AND NroRegInternacao IS NOT NULL` | comentado | restringe a contas de internação |
| `CASE FT002.CodCrtAtendimento ...` / `GS11.tTxt` | comentado | exigem adicionar os joins `FT002`/`GS11` ao FROM (não existem na query) |

---

## 7. Regras de negócio

- **Classe 21** = contratados considerados laboratórios (recorte do nome da query; a semântica do código está em `geap_d045_classe_contratado`).
- **Glosa**: `VlrTotalInformadoPrestador − VlrCalculado` — pode ser negativa se o informado < calculado.
- **Grupo econômico**: consolidado pela **raiz do CNPJ** do contratado (`CodCgcCpf = NroRaizCnpj`); contratados sem raiz válida ficam sem grupo.
- `NroTpoGsp` (tipo de GSP) é exposto cru — distingue tipos de conta no SISGEAP.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroGsp`, `NroFolha`, `NroItem`, `DtaAtendimento` | Identificação e data da conta |
| `NroServico`, `NroTpoGsp`, `NmeServico` | Serviço/tipo de GSP |
| `NmeGrpSIP`, `NmeSubGrpSIP` | Classificação SIP do exame |
| `QtdPaga`, `VlrTotalInformadoPrestador`, `VlrCalculado`, `VALORGLOSA` | Quantidade, valores e glosa |
| `IDCliente`, `UFBeneficiario` | Cliente e UF do beneficiário |
| `ANOATEND`, `MESATEND` | Ano/mês do atendimento (para agregação mensal) |
| `NroContratado`, `NmeUa` (UF), `Cidade`, `IdMF`, `NmeFantasia` | Contratado (laboratório) |
| `DesClasse` | Descrição da classe do contratado |
| `Grupo_Laboratorio` (`NmeGrpEconomico`) | Grupo econômico do laboratório |

---

## 9. Cuidados e limitações

1. **`YEAR()` não-sargável**: a filtragem por `YEAR(DtaAtendimento)` impede pushdown por partição de data — para períodos curtos, preferir filtro `>= DATE 'AAAA-MM-DD'` sobre a coluna.
2. **Glosa sem CAST**: a subtração usa os tipos nativos; se as colunas tiverem tipos/máscaras distintas (decimal × string), conferir o resultado.
3. **CASEs comentados exigem joins novos**: `FT002` e `GS11` não estão no FROM — descomentar sem adicionar as tabelas quebra a execução.
4. **`INNER JOIN` VIW001**: beneficiários sem cadastro em `geap_viw001_cliente_informacao_geral` são excluídos.
5. **Grupo econômico pode multiplicar linhas**: um CNPJ pode estar em mais de uma raiz/grupo; o `DISTINCT` deduplica, mas confira totais vs. base original.
6. **Volume**: sem filtro de mês, varre todo o histórico ≥ 2024 (~226M linhas × joins de dicionário) — filtrar por `DtaAtendimento`/contratado quando possível.
7. O recorte "laboratório" depende da classe 21 e **não** do nome do serviço — exames de laboratório fora dessa classe não aparecem.

---

## 10. Como usar numa demanda

1. Ajuste o recorte temporal (`YEAR >= AAAA` ou adicione `AND NIS.DtaAtendimento >= DATE 'AAAA-MM-DD'`).
2. Para restringir a redes específicas, descomente `PR166.GrupoEconomicoId IN (...)` com os IDs da demanda.
3. Para análise mensal: `GROUP BY ANOATEND, MESATEND, Grupo_Laboratorio` somando `VlrCalculado` e `VALORGLOSA`.
4. Leia o resultado: `VALORGLOSA > 0` indica glosa sobre o informado; `NroContratado`/`NmeFantasia` localizam o laboratório; `Grupo_Laboratorio` agrega por rede.
5. Para caráter de atendimento (eletivo × urgência), adicione o join `FT002` e descomente o CASE.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da tabela central (GSP, valores, contratado)
- `bronze\geap_d024_contratado.md` — cadastro de contratados (nome, CNPJ, classe)
- `relações\despesa.md` — junções de faturamento/guia
- `prata\prestador.md` — contexto de prestadores/contratados
