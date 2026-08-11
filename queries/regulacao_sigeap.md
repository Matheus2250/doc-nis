# Query: Regulação SIGEAP (solicitações de autorização por serviço)

> Arquivo: `queries\Query's\Regulação SIGEAP.txt`
> Uso: listar solicitações de autorização da regulação TISS (RT001/RT003) para
> um conjunto de serviços, com status traduzido, quantidades e prestador —
> acompanhamento de demandas reguladas no SIGEAP.

---

## 1. Objetivo

- Extrai solicitações de autorização (GSP de solicitação) com seus itens e
  quantidades (solicitada × autorizada) para **19 serviços específicos**.
- Traduz `stasolicitacao` (códigos 1 a 255) em status legível e acrescenta nome
  do serviço e do prestador.
- Permite responder: "quantos pedidos foram autorizados/negados para esses
  serviços desde 2023?" e "qual a taxa solicitada × autorizada por prestador?".

## 2. Fluxo geral (CTEs)

```
geap_rt001_solicitacao_autorizacao_regulacao_tiss (RT01)
├─ LEFT JOIN geap_rt003_item_solicitacao_autorizacao (RT03)
│    ON nrogspsolicitacao
├─ LEFT JOIN geap_ps01_servico (PS01) ON CAST(RT03.nroservico AS INT) = PS01.nroservico
└─ LEFT JOIN geap_d024_contratado (P) ON CAST(RT01.nrocontratado AS INTEGER) = P.nrocontratado
        ▼
WHERE date(dtaautorizacao) BETWEEN date '2023-01-01' AND current_date
  AND RT03.nroservico IN (19 códigos)
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_rt001_solicitacao_autorizacao_regulacao_tiss` | bronze | Solicitações de autorização (cabeçalho) | — |
| `geap_rt003_item_solicitacao_autorizacao` | bronze | Itens da solicitação (qtd, serviço) | — |
| `geap_ps01_servico` | bronze | Nome do serviço | — |
| `geap_d024_contratado` | bronze | Nome fantasia do contratado | — |

## 4. Chaves de junção

- `RT01.nrogspsolicitacao` = `RT03.nrogspsolicitacao`
- `CAST(RT03.nroservico AS INT)` = `PS01.nroservico`
- `CAST(RT01.nrocontratado AS INTEGER)` = `P.nrocontratado`

## 5. Detalhamento

- SELECT direto (sem CTEs): CASE de status sobre `RT01.stasolicitacao`;
  `AnoAutorizacao`/`MesAutorizacao` derivados da data.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `date(RT01.dtaautorizacao) BETWEEN date '2023-01-01' AND current_date` | WHERE | **hardcoded** — janela temporal |
| `RT03.nroservico IN (30101271, 30101972, 31002218, 31002390, 30301220, 30401054, 30401070, 30501342, 30501369, 30602033, 30602114, 30602327, 30602351, 31009050, 30301165, 30301181, 30907136, 30907144, 30907152)` | WHERE | **hardcoded** — 19 serviços-alvo |

## 7. Regras de negócio

Status da solicitação (CASE `stasolicitacao`):

| Código | Status |
|---|---|
| 1 | Autorizado |
| 2 | Em análise |
| 3 | Negado |
| 4 | Aguardando justificativa técnica do solicitante |
| 5 | Aguardando documentação do prestador |
| 6 | Solicitação cancelada |
| 7 | Autorizado parcialmente |
| 99 | Concluir |
| 101 | Autorizado TMS (Senha no TMS) |
| 255 | Em Edição |
| outro | Status desconhecido |

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nrogspsolicitacao` | GSP de solicitação |
| `nrosenhaautorizacao` | Senha da autorização |
| `stasolicitacao`, `status_solicitacao` | Código e status traduzido |
| `qtdsolicitada`, `qtdautorizada` | Quantidades solicitada/ autorizada |
| `nroservico`, `nmeservico` | Serviço |
| `nrocontratado`, `nmefantasia` | Contratado e nome fantasia |
| `nroinscricao`, `seqcliente` | Beneficiário |
| `dtaautorizacao`, `AnoAutorizacao`, `MesAutorizacao` | Data de autorização |

## 9. Cuidados e limitações

1. O filtro em `RT03.nroservico` degrada o LEFT JOIN de RT03 em **INNER** —
   solicitações sem item correspondente saem do resultado.
2. Casts obrigatórios: `nroservico` para INT e `nrocontratado` para INTEGER —
   falham se houver valores não numéricos.
3. `qtdsolicitada` vs `qtdautorizada` permite medir taxa de autorização por
   serviço; `dtaautorizacao` é a base do recorte temporal (não a data de
   solicitação).
4. Códigos 99/255/101 são estados de sistema (workflow TMS), não desfechos.

## 10. Como usar numa demanda

1. Troque a lista `RT03.nroservico IN (...)` pelos serviços da demanda.
2. Ajuste a janela `BETWEEN` conforme o período.
3. Agregue por `status_solicitacao` e `MesAutorizacao` para medir desfecho, ou
   filtre por `nrocontratado` para acompanhar um prestador.

## 11. Referências relacionadas

- `bronze\geap_d024_contratado.md` — cadastro de contratados (nome fantasia)
- `prata\autorizacao.md` — contexto de autorizações
