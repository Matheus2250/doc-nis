# Query: CIDs de Oncologia por Beneficiário

> Arquivo: `queries\Query's\CIDs Oncologia.txt`
> Uso: identificar beneficiários com CID de oncologia (C00–C97 ou D45/D46/D47/D75/
> D69) nas solicitações de autorização — TISS (RT001) e TMS — desde 2024, com os
> CIDs agregados e dados cadastrais.

---

## 1. Objetivo

A query consolida, por beneficiário:

- `CIDs_principal` / `CIDs_operadora`: CIDs (3 primeiros caracteres) de todas as
  solicitações oncológicas do beneficiário, separados por `, `.
- `CIDs_Unificado`: prioriza o CID da operadora, com fallback para o principal.
- Idade, faixa etária ANS, situação (Ativo/Cancelado), UF, sexo e datas.

Duas fontes de solicitação alimentam a mesma estrutura:

| Fonte | Tabelas | Critério oncológico |
|---|---|---|
| TISS (regulação) | `geap_rt001_solicitacao_autorizacao_regulacao_tiss` × `geap_rt003_item_solicitacao_autorizacao` × `geap_ps01_servico` | `NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)` |
| TMS (TopSaúde) | `ts_autorizacao` × `ts_autorizacao_item` × `geap_ps01_servico` | idem (nos itens) |

Permite responder: "quais beneficiários tiveram solicitação oncológica desde 2024
e com quais CIDs? Quem está ativo hoje?"

---

## 2. Fluxo geral (CTEs)

```
RT001 × RT003 × PS01 (TISS, subgrupo onco)   ts_autorizacao × itens onco (TMS)
        │                                          │
        └─────────────► Cid_P (UNION ALL) ◄────────┘
                 num_associado + cid(3) + data_solicitacao (>= 2024-01-01)
                        │
        INNER JOIN prata.beneficiario (num_associado)
                        ▼
FINAL_CIDs (1 linha por NroInscricao+SeqCliente; ARRAY_AGG DISTINCT dos CIDs)
                        │
        JOIN prata.beneficiario (Ben) + LEFT JOIN faixa_etaria (idade = nroidade)
                        ▼
SELECT final → 1 linha por beneficiário oncológico (ORDER BY IDCliente)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_rt001_solicitacao_autorizacao_regulacao_tiss` | bronze | Solicitações TISS (datas, cartão, CID) | — |
| `geap_rt003_item_solicitacao_autorizacao` | bronze | Itens da solicitação TISS (serviço) | — |
| `geap_ps01_servico` | bronze | Serviços: `nrogrpservico`, `NroServico`, `NroSubGrpSip` | — |
| `ts_autorizacao` | bronze | Pedidos TMS (datas, cartão, CIDs) | — |
| `ts_autorizacao_item` | bronze | Itens do pedido TMS (`item_medico`) | — |
| `beneficiario` | prata | Cadastro (cartão, nascimento, faixa etária, situação) | — |
| `faixa_etaria` | (prata) | Descritivo ANS por idade (`nroidade` = idade em anos) | — |

> `faixa_etaria` sem schema na query (default do usuário; documentada em
> `prata\faixa_etaria.md`). Tabelas `geap_rt*`/`geap_ps*`/`ts_autorizacao*` sem
> documentação própria.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Solicitação TISS × item | `RT003.nrogspsolicitacao = RT001.nrogspsolicitacao` |
| Item TISS × serviço | `RT003.nroservico = PS01.nrogrpservico` |
| Item TMS × serviço | `CAST(PS01.NroServico AS VARCHAR) = Item.item_medico` |
| Pedido TMS × itens onco | `B.Num_pedido = A.num_pedido` (subquery B restringe itens onco) |
| Solicitações × beneficiário | `CAST(Cid_P.num_associado AS VARCHAR) = CAST(Ben.num_associado AS VARCHAR)` |
| Beneficiário × faixa etária | `DATE_DIFF('YEAR', Dtanascimento, CURRENT_DATE) = FE.nroidade` |

---

## 5. Detalhamento (CTE a CTE)

### `Cid_P` (UNION ALL de duas fontes)
- **Ramo TISS**: `RT001` × `RT003` × `PS01`, com `PS01.NroSubGrpSip IN (3030, 3035,
  8102, 8103, 8104)` e `RT001.dtasolicitacao >= DATE '2024-01-01'`. Seleciona
  `nrocartao` como `num_associado` e `SUBSTR(codcid1, 1, 3)` para **as duas**
  colunas de CID (`cod_cid_principal` e `cod_cid_principal_operadora` — mesmo valor).
- **Ramo TMS**: `ts_autorizacao` × subquery `B` (pedidos com item em serviço onco),
  com `A.data_solicitacao >= DATE '2024-01-01'` e o critério de CID:
  - primeira letra `'C'` em **qualquer** das colunas (`cod_cid_principal` ou
    `cod_cid_principal_operadora`), **ou**
  - ambas as colunas em `('D45','D46','D47','D75','D69')`.
- `DISTINCT` em cada ramo (não entre os ramos).

### `FINAL_CIDs`
- `Cid_P` INNER JOIN `prata.beneficiario` pelo `num_associado` (cartão).
- `ARRAY_AGG(DISTINCT cid)` por `(NroInscricao, SeqCliente)` unido com `, `.

### `SELECT` final
- `beneficiario Ben` JOIN `FINAL_CIDs` por `(NroInscricao, SeqCliente)`; LEFT JOIN
  `faixa_etaria` pela idade em anos.
- `IDCliente = CONCAT(NroInscricao, '-', SeqCliente)` (coalesce redundante).
- `CIDs_Unificado = COALESCE(NULLIF(CIDs_operadora, ''), CIDs_principal)`.
- `Situacao`: `'Ativo'` se `dtacancelamento >= CURRENT_DATE` ou NULL; senão
  `'Cancelado'`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `PS01.NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)` | ambos os ramos | **hardcoded** — subgrupos oncológicos |
| `RT001.dtasolicitacao >= DATE '2024-01-01'` | ramo TISS | **hardcoded** — período |
| `A.data_solicitacao >= DATE '2024-01-01'` | ramo TMS | **hardcoded** — período |
| CID `'C'` inicial / D45/D46/D47/D75/D69 | ramo TMS | critério oncológico do CID (ver §7) |
| `A.cod_cid_principal(_operadora) IS NOT NULL` | comentado | filtros opcionais desativados |
| `A.nom_grupo_analise LIKE 'GEAP GAO%'` | comentado | restringir ao grupo de análise oncológico |

---

## 7. Regras de negócio

- **CID oncológico (ramo TMS)**: primeira letra `'C'` (CID C00–C97) em qualquer
  coluna, **ou** D45/D46/D47/D75/D69 presentes nas **duas** colunas.
- **Ramo TISS**: não há filtro de CID — o critério é apenas o subgrupo de serviço;
  as duas colunas de CID recebem o mesmo `SUBSTR(codcid1, 1, 3)`.
- **CIDs agregados por beneficiário**: múltiplas solicitações/CIDs viram lista
  `', '`-separada (sem duplicatas).
- **Situação**: `'Ativo'` se sem cancelamento ou cancelamento futuro.
- **Faixa etária ANS** via `desfaixaetariaans` de `faixa_etaria`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `IDCliente` | `NroInscricao-SeqCliente` |
| `CIDs_principal` / `CIDs_operadora` | CIDs (3 dígitos) agregados por fonte de coluna |
| `CIDs_Unificado` | Operadora, com fallback para principal |
| `Idade`, `desfaixaetariaans` | Idade atual e faixa ANS |
| `Dta_ultimo_ingresso`, `dtacancelamento` | Datas de ingresso/cancelamento |
| `uf_beneficiario`, `sglsexo` | UF e sexo |
| `Situacao` | `'Ativo'`/`'Cancelado'` |

---

## 9. Cuidados e limitações

1. **Ramo TISS não filtra CID**: todo beneficiário com solicitação em subgrupo onco
   entra, mesmo sem CID `C`/D45-D69 — o CID listado é o `codcid1` da solicitação.
2. **No ramo TISS as duas colunas de CID são idênticas** (`SUBSTR(codcid1,1,3)` nas
   duas) — a distinção "principal × operadora" só existe no ramo TMS.
3. **Critério D45–D69 exige as duas colunas** no ramo TMS (AND), enquanto `'C'`
   basta em uma (OR) — beneficiário com D45 só na coluna principal não entra.
4. **Filtros comentados** (`IS NOT NULL` dos CIDs, `nom_grupo_analise LIKE
   'GEAP GAO%'`) — reativar se a demanda quiser restringir o grupo de análise.
5. **`Cid_P` não deduplica entre fontes** (só DISTINCT por ramo); o `FINAL_CIDs`
   deduplica por beneficiário, então não há duplicidade no resultado.
6. **`num_associado`** é o elo com o beneficiário (cartão) — solicitações sem
   beneficiário correspondente em `prata.beneficiario` ficam fora (INNER JOIN).
7. **`faixa_etaria` sem schema explícito** — confirmar o schema default antes de
   executar fora do contexto original.
8. **`Dta_ultimo_ingresso` é suposição do autor** (comentário no SQL) — não é
   derivada de múltiplos ingressos.
9. **Custo**: varre TISS/TMS de 2024+ (sem filtro de prestador/UF) + join com
   `beneficiario`.

---

## 10. Como usar numa demanda

1. Ajuste a data mínima (`>= DATE '2024-01-01'`) nas duas fontes, se necessário.
2. Para restringir ao grupo de análise da GEAP, descomente
   `A.nom_grupo_analise LIKE 'GEAP GAO%'` (ramo TMS).
3. Leia o resultado: `CIDs_Unificado` dá o panorama oncológico do beneficiário;
   `Situacao` separa ativos/cancelados; `uf_beneficiario`/`desfaixaetariaans`
   segmentam a população.

---

## 11. Referências relacionadas

- `prata\beneficiario.md` — cadastro de beneficiários
- `prata\faixa_etaria.md` — descritivo de faixa etária ANS
- `prata\autorizacao.md` — contexto de autorizações (regulação)
