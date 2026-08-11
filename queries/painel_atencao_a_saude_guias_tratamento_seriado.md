# Query: Guias Tratamento Seriado (Painel Atenção à Saúde — camada prata)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Guias Tratamento Seriado.txt`
> Uso: extrair os itens de guias do programa **Tratamento Seriado** a partir de
> `prata.faturamento_consolidado`, no formato de fato estrela (`sk_*`), para
> alimentar o Painel Atenção à Saúde.

---

## 1. Objetivo

Seleciona itens de GSP cujo `nroservico` pertence à lista de **tratamento
seriado** (16 códigos — a mesma lista do `FATO_TRATAMENTO_SERIADO` T-SQL) e
renomeia as colunas para o padrão de fato do painel, com janela de atendimento
desde 2021.

O resultado permite responder, por exemplo:
- "Quanto foi pago em sessões de tratamento seriado por contratado e por
  serviço desde 2021?"
- "Quantas sessões (quantidade informada) foram realizadas por beneficiário?"
- "Qual a UF com maior volume de tratamento seriado?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (1 SELECT simples com filtro):

```
PRATA.FATURAMENTO_CONSOLIDADO (item de GSP quitada)
   │ WHERE nroservico IN (16 códigos)        -- Tratamento Seriado
   │   AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
   │   AND vlrcalculado > 0
   ▼
SELECT com aliases sk_* (fato do painel)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Fonte única: itens de GSP quitada com beneficiário, prestador, UA, serviço e valores | ~100 mil linhas (2026) |

---

## 4. Chaves de junção

Sem joins — tabela única. Aliases `sk_*` = chaves estrangeiras do fato:

| Coluna do fato | Dimensão alvo |
|---|---|
| `sk_beneficiario` (`idcliente`) | `prata\beneficiario.md` |
| `sk_prestador` (`nrocontratado`) | `prata\prestador.md` |
| `sk_localizacao` (`nroua`) | `prata\dim_geografica.md` |
| `sk_servico` (`nroservico`) | `prata\dim_servico.md` |

---

## 5. Detalhamento

### SELECT final (única etapa)
- Fonte: `PRATA.FATURAMENTO_CONSOLIDADO` (uma linha por item de GSP).
- Renomeações padrão do lote: `nroua → sk_localizacao`, `idcliente →
  sk_beneficiario`, `nrocontratado → sk_prestador`, `nroservico → sk_servico`,
  `qtdinformada → qtdservico`.
- Sem agregação.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nroservico IN (16 códigos)` | WHERE | **hardcoded** — lista de tratamento seriado (97870803 ... 97930180); comentário `-- Tratamento Seriado`; idêntica à do `FATO_TRATAMENTO_SERIADO` |
| `DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE` | WHERE | **hardcoded** — janela do painel com teto dinâmico |
| `vlrcalculado > 0` | WHERE | exclui itens sem valor calculado |

---

## 7. Regras de negócio

- **Domínio tratamento seriado**: lista de 16 `nroservico` (faixas
  9787xxxx/9792xxxx/9793xxxx) — mesma definição do fato T-SQL
  `FATO_TRATAMENTO_SERIADO`.
- **Janela do painel**: 2021-01-01 a `CURRENT_DATE` (a versão T-SQL parte de
  2017 e não tem teto).
- **Valores**: `vlrcalculado` > 0; `qtdinformada` × `qtdpaga` lado a lado
  (útil para conferir sessões glosadas em quantidade).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `sk_localizacao` | Código da UA (chave da dimensão localização) |
| `ua` | Sigla/UF da Unidade de Atendimento |
| `nroinscricao`, `seqcliente` | Identificação do beneficiário |
| `sk_beneficiario` | `idcliente` ("nroinscricao-seqcliente") |
| `sk_prestador` | `nrocontratado` |
| `sk_servico` | `nroservico` |
| `dtaquitada` | Data de quitação |
| `nrogsp` | Número da GSP |
| `dtaatendimento` | Data de atendimento |
| `vlrcalculado` | Valor calculado/pago |
| `qtdservico` | Quantidade informada (`qtdinformada`) |
| `qtdpaga` | Quantidade paga |

---

## 9. Cuidados e limitações

1. **Lista em dois lugares**: manter sincronizada com a lista do
   `FATO_TRATAMENTO_SERIADO` (T-SQL) — janelas de data diferem (2017 vs 2021).
2. **Uma linha por item**: sessões do mesmo serviço na mesma guia geram linhas
   separadas — `nrogsp` se repete; somar `qtdservico` sem `DISTINCT nrogsp`
   duplica sessões de guias com vários itens.
3. **Só itens quitados/consolidados**: itens em faturamento ficam de fora
   (para incluí-los, usar a staging `STG.GEPROM.GUIAS_ID`).
4. **Teto dinâmico**: resultado varia diariamente; fixar a data para
   reproduzibilidade.

---

## 10. Como usar numa demanda

1. Junte com `dim_servico` (`sk_servico`) e `dim_geografica` (`sk_localizacao`)
   para análise multidimensional.
2. Totais: `SUM(vlrcalculado)` e `SUM(qtdservico)` por
   `sk_beneficiario`/`sk_prestador`; para guias, `DISTINCT nrogsp`.
3. Compare com o painel legado via `FATO_TRATAMENTO_SERIADO` (cruze por
   `nrogsp`/`nroservico`, considerando a diferença de janela).
4. Para série anterior a 2021, remover o limite inferior.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_fato_tratamento_seriado.md` — versão T-SQL da mesma fato (lista idêntica de 16 serviços, janela 2017+, só guias quitadas)
- `prata\faturamento_consolidado.md` — fonte da query
- `prata\dim_servico.md`, `prata\dim_geografica.md` — dimensões para enriquecimento
- `prata\beneficiario.md`, `prata\prestador.md` — dimensões alvo de `sk_beneficiario`/`sk_prestador`
- `queries\painel_atencao_a_saude_guias_pgc.md` — mesma estrutura de extração para o programa PGC
