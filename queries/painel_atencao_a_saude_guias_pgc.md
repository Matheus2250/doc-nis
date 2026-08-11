# Query: Guias PGC (Painel Atenção à Saúde — camada prata)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Guias PGC.txt`
> Uso: extrair os itens de guias do programa **PGC** (Programa de Gerenciamento
> de Crônicos) a partir de `prata.faturamento_consolidado`, no formato de fato
> estrela (`sk_*`), para alimentar o Painel Atenção à Saúde.

---

## 1. Objetivo

Seleciona itens de GSP cujo `nroservico` pertence à lista **PGC** (34 códigos —
a mesma lista do `FATO_PGC` T-SQL) e renomeia as colunas para o padrão de fato
do painel, com janela de atendimento desde 2021.

O resultado permite responder, por exemplo:
- "Quanto foi pago em serviços PGC por contratado, UF e serviço desde 2021?"
- "Quantos beneficiários distintos usaram o programa PGC?"
- "Há diferença entre quantidade informada e paga por item?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (1 SELECT simples com filtro):

```
PRATA.FATURAMENTO_CONSOLIDADO (item de GSP quitada)
   │ WHERE nroservico IN (34 códigos)        -- PGC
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
| `nroservico IN (34 códigos)` | WHERE | **hardcoded** — lista PGC (97890014 ... 97960209); comentário `-- PGC`; idêntica à do `FATO_PGC` |
| `DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE` | WHERE | **hardcoded** — janela do painel com teto dinâmico |
| `vlrcalculado > 0` | WHERE | exclui itens sem valor calculado |

---

## 7. Regras de negócio

- **Domínio PGC**: lista de 34 `nroservico` (faixas 978xxxxx/979xxxxx, incl.
  97860115/97880060) — mesma definição do fato T-SQL `FATO_PGC`.
- **Janela do painel**: 2021-01-01 a `CURRENT_DATE` (a versão T-SQL parte de
  2017 e não tem teto).
- **Valores**: `vlrcalculado` > 0; `qtdinformada` × `qtdpaga` lado a lado.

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
   `FATO_PGC` (T-SQL) — a janela de data difere (2017 vs 2021), então os totais
   não batem diretamente.
2. **Uma linha por item**: `nrogsp` se repete para guias com vários itens —
   contar guias exige `DISTINCT nrogsp`.
3. **Só itens quitados/consolidados**: `faturamento_consolidado` é de GSP
   quitada; itens em faturamento ficam de fora (para incluí-los, usar a staging
   `STG.GEPROM.GUIAS_ID`).
4. **Teto dinâmico**: resultado varia diariamente; fixar a data para
   reproduzibilidade.

---

## 10. Como usar numa demanda

1. Junte com `dim_servico` (`sk_servico`) para descrição/classificação e com
   `dim_geografica` (`sk_localizacao`) para UF/região.
2. Totais do programa: `SUM(vlrcalculado)` e `SUM(qtdservico)` por
   `sk_beneficiario`/`sk_prestador`/`anomes` (coluna externa).
3. Para comparar com o painel legado, rode o `FATO_PGC` e cruze por
   `nrogsp`/`nroservico`, considerando a diferença de janela.
4. Para série anterior a 2021, remover o limite inferior.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_fato_pgc.md` — versão T-SQL da mesma fato (lista idêntica de 34 serviços, janela 2017+, só guias quitadas)
- `prata\faturamento_consolidado.md` — fonte da query
- `prata\dim_servico.md`, `prata\dim_geografica.md` — dimensões para enriquecimento
- `prata\beneficiario.md`, `prata\prestador.md` — dimensões alvo de `sk_beneficiario`/`sk_prestador`
- `queries\painel_atencao_a_saude_guias_tratamento_seriado.md` — mesma estrutura de extração para o programa Tratamento Seriado
