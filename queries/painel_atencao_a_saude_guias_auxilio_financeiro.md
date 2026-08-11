# Query: Guias de Auxílio Financeiro (Painel Atenção à Saúde — camada prata)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Guias Auxilio Financeiro.txt`
> Uso: extrair os itens de guias do programa **Auxílio Financeiro** a partir de
> `prata.faturamento_consolidado`, já no formato de fato estrela (`sk_*`), para
> alimentar o Painel Atenção à Saúde.

---

## 1. Objetivo

A query é o "pipeline" de extração da fato de **Auxílio Financeiro** na camada
prata: seleciona itens de GSP cujo `nroservico` está na lista do programa (65
códigos) e renomeia as colunas para o padrão de fato do painel
(`sk_beneficiario`, `sk_prestador`, `sk_localizacao`, `sk_servico`).

O resultado permite responder, por exemplo:
- "Quantas guias/itens de auxílio financeiro foram pagos desde 2021, por
  contratado e por serviço?"
- "Qual o valor calculado e a quantidade informada × paga por beneficiário?"
- "Qual a UF (UA) com maior volume de auxílio financeiro?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (1 SELECT simples com filtro):

```
PRATA.FATURAMENTO_CONSOLIDADO (item de GSP quitada)
   │ WHERE nroservico IN (65 códigos)   -- Auxílio Financeiro
   │   AND DATE(dtaatendimento) >= DATE '2021-01-01'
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

Sem joins — tabela única. Os aliases `sk_*` são as chaves estrangeiras do fato
para as dimensões do painel (prata):

| Coluna do fato | Dimensão alvo |
|---|---|
| `sk_beneficiario` (`idcliente` = "nroinscricao-seqcliente") | `prata\beneficiario.md` |
| `sk_prestador` (`nrocontratado`) | `prata\prestador.md` |
| `sk_localizacao` (`nroua`) | `prata\dim_geografica.md` |
| `sk_servico` (`nroservico`) | `prata\dim_servico.md` |

---

## 5. Detalhamento

### SELECT final (única etapa)
- Fonte: `PRATA.FATURAMENTO_CONSOLIDADO` (uma linha por item de GSP).
- Renomeações: `nroua → sk_localizacao`, `idcliente → sk_beneficiario`,
  `nrocontratado → sk_prestador`, `nroservico → sk_servico`,
  `qtdinformada → qtdservico`.
- Mantém colunas contextuais: `ua`, `nroinscricao`, `seqcliente`, `dtaquitada`,
  `nrogsp`, `dtaatendimento`, `vlrcalculado`, `qtdpaga`.
- Sem agregação: uma linha por item de guia (a agregação fica para o painel).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nroservico IN (65 códigos)` | WHERE | **hardcoded** — lista de Auxílio Financeiro (97060046, 97030201, ..., 97960098); comentário `-- Auxilio Financeiro` no arquivo |
| `DATE(dtaatendimento) >= DATE '2021-01-01'` | WHERE | **hardcoded** — janela do painel (sem limite superior) |
| `vlrcalculado > 0` | WHERE | exclui itens sem valor calculado |

---

## 7. Regras de negócio

- **Domínio Auxílio Financeiro**: definido pela lista de 65 `nroservico` (faixas
  97xxxxxx/90xxxxxx/901xxxxx/902xxxxx/903xxxxx). O código `97060046` aparece
  também na lista de **Hiperdia** — o mesmo serviço pode pertencer a dois
  programas do painel.
- **Janela do painel**: `dtaatendimento >= 2021-01-01` (padrão das queries
  prata do lote; as versões T-SQL usam 2017).
- **Valores**: `vlrcalculado` > 0 e quantidades `qtdinformada` (informada) e
  `qtdpaga` (paga) lado a lado.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `sk_localizacao` | Código da UA (chave da dimensão localização) |
| `ua` | Sigla/UF da Unidade de Atendimento |
| `nroinscricao`, `seqcliente` | Identificação do beneficiário |
| `sk_beneficiario` | `idcliente` ("nroinscricao-seqcliente") — chave da dimensão beneficiário |
| `sk_prestador` | `nrocontratado` — chave da dimensão prestador |
| `sk_servico` | `nroservico` — chave da dimensão serviço |
| `dtaquitada` | Data de quitação |
| `nrogsp` | Número da GSP |
| `dtaatendimento` | Data de atendimento |
| `vlrcalculado` | Valor calculado/pago |
| `qtdservico` | Quantidade informada (`qtdinformada`) |
| `qtdpaga` | Quantidade paga |

---

## 9. Cuidados e limitações

1. **Lista hardcoded longa (65 códigos)**: conferir com a versão T-SQL
   (`DWGEAP.GEPROM.FATO_AUXILIO_FINANCEIRO.sql`, fora deste lote) para manter
   paridade entre os painéis legado e prata.
2. **Sobreposição de programas**: `97060046` consta também em Hiperdia —
   agregar os dois arquivos sem `DISTINCT` pode duplicar o mesmo item.
3. **Janela 2021+**: não captura histórico anterior — para séries longas,
   remover/ajustar o filtro de data.
4. **Uma linha por item**: a mesma GSP com vários itens gera várias linhas
   (`nrogsp` repetido) — totais de guia exigem `DISTINCT nrogsp`.
5. **Sem agregação**: volumes por beneficiário/contratado devem ser calculados
   na consulta consumidora.

---

## 10. Como usar numa demanda

1. Para janela diferente de 2021+, ajuste o `DATE(dtaatendimento) >= ...`.
2. Junte com `dim_servico` (`sk_servico`) para descrição do procedimento e com
   `dim_geografica` (`sk_localizacao`) para UF/região.
3. Totais do programa: `SUM(vlrcalculado)` e `SUM(qtdservico)` — para valor por
   guia, agregue por `nrogsp` antes.
4. Para comparar com o painel legado (T-SQL), cruze por `nrogsp`/`nroservico`.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte da query (itens de GSP quitada, `idcliente`, `qtdinformada`, `vlrcalculado`)
- `prata\dim_servico.md` — descrição dos serviços da lista de Auxílio Financeiro
- `prata\dim_geografica.md` — dimensão de UA/UF (`nroua`/`ua`)
- `prata\beneficiario.md`, `prata\prestador.md` — dimensões alvo de `sk_beneficiario`/`sk_prestador`
- `queries\painel_atencao_a_saude_guias_hiperdia.md` — mesma estrutura de extração para o programa Hiperdia (compartilha o serviço `97060046`)
