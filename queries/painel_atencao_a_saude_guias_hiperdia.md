# Query: Guias Hiperdia (Painel Atenção à Saúde — camada prata)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Guias Hiperdia.txt`
> Uso: extrair os itens de guias do programa **Hiperdia** a partir de
> `prata.faturamento_consolidado`, no formato de fato estrela (`sk_*`), para
> alimentar o Painel Atenção à Saúde.

---

## 1. Objetivo

Seleciona itens de GSP cujo `nroservico` pertence à lista **Hiperdia** (11
códigos — programa de hipertensão e diabetes), com janela de atendimento até a
data corrente, e renomeia as colunas para o padrão de fato do painel.

O resultado permite responder, por exemplo:
- "Quantos itens/serviços de Hiperdia foram pagos por beneficiário desde 2021?"
- "Qual o valor calculado por contratado e por UA (UF)?"
- "Há diferença entre quantidade informada e paga (glosa de quantidade)?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (1 SELECT simples com filtro):

```
PRATA.FATURAMENTO_CONSOLIDADO (item de GSP quitada)
   │ WHERE nroservico IN (11 códigos)        -- Hiperdia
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
- Renomeações idênticas às demais queries do lote: `nroua → sk_localizacao`,
  `idcliente → sk_beneficiario`, `nrocontratado → sk_prestador`,
  `nroservico → sk_servico`, `qtdinformada → qtdservico`.
- Sem agregação.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nroservico IN (11 códigos)` | WHERE | **hardcoded** — lista Hiperdia (97850012, 97850322, 97850330, 97850446, 97960179, 97960187, 98920006, 98920014, 98920022, 98920030, 97060046); comentário `-- Hiperdia` |
| `DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE` | WHERE | **hardcoded** — janela do painel com teto dinâmico (data corrente) |
| `vlrcalculado > 0` | WHERE | exclui itens sem valor calculado |

---

## 7. Regras de negócio

- **Domínio Hiperdia**: lista de 11 `nroservico`; o código `97060046` consta
  também na lista de **Auxílio Financeiro** — um mesmo serviço pode pertencer a
  mais de um programa.
- **Janela com teto `CURRENT_DATE`**: única query do lote com limite superior
  dinâmico (as demais prata usam apenas `>= 2021-01-01`).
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

1. **Lista curta (11 códigos)**, mas com sobreposição: `97060046` também é de
   Auxílio Financeiro — para contagens "por programa" decidir a qual domínio
   pertence (ou usar `DISTINCT` ao unir as duas extrações).
2. **Só itens quitados/consolidados**: `faturamento_consolidado` é de GSP
   quitada — sessões em faturamento não aparecem.
3. **Uma linha por item**: `nrogsp` se repete para guias com vários itens —
   totais de guia exigem `DISTINCT nrogsp`.
4. **Teto dinâmico**: resultado muda diariamente; para reproduzibilidade em
   auditoria, fixar a data (`BETWEEN '2021-01-01' AND 'AAAA-MM-DD'`).

---

## 10. Como usar numa demanda

1. Junte `sk_servico` com `dim_servico` para descrição/classificação do
   procedimento e `sk_localizacao` com `dim_geografica` para UF/região.
2. Totais: `SUM(vlrcalculado)`, `SUM(qtdservico)`, `SUM(qtdpaga)` por
   `sk_beneficiario`/`sk_prestador`.
3. Para série histórica anterior a 2021, remover o limite inferior.
4. Se o serviço `97060046` for demandado, cruzar com
   `painel_atencao_a_saude_guias_auxilio_financeiro.md` para não perder itens.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte da query
- `prata\dim_servico.md`, `prata\dim_geografica.md` — dimensões para enriquecimento
- `prata\beneficiario.md`, `prata\prestador.md` — dimensões alvo de `sk_beneficiario`/`sk_prestador`
- `queries\painel_atencao_a_saude_guias_auxilio_financeiro.md` — mesma estrutura de extração (compartilha o serviço `97060046`)
