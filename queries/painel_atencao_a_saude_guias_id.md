# Query: Guias de Internação Domiciliar — GUIAS ID (Painel Atenção à Saúde — camada prata)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\GUIAS ID.txt`
> Uso: extrair os itens de guias de **internação domiciliar** a partir de
> `prata.faturamento_consolidado` (filtro por tipo e regime de internação), no
> formato de fato estrela (`sk_*`), para alimentar o Painel Atenção à Saúde.

---

## 1. Objetivo

Diferente das outras extrações do lote (que filtram por lista de `nroservico`),
esta query seleciona as guias pelo **tipo de internação domiciliar**
(`nrotpointernacao_reg = 1` e `nroregimeinternacao_reg = 3`), trazendo também
atributos de autorização (`nrosenhaautorizacaomae`, `nroautorizacao`) e de
internação.

O resultado permite responder, por exemplo:
- "Quais GSPs de internação domiciliar foram pagas por beneficiário desde 2021?"
- "Qual o valor calculado e a participação por contratado e por UA?"
- "Quantas internações domiciliares derivam de uma mesma autorização mãe
  (`nrosenhaautorizacaomae`)?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (1 SELECT simples com filtro):

```
PRATA.FATURAMENTO_CONSOLIDADO (item de GSP quitada)
   │ WHERE nrotpointernacao_reg = 1   -- Internação
   │   AND nroregimeinternacao_reg = 3 -- Regime domiciliar
   │   AND DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE
   ▼
SELECT com aliases sk_* + atributos de autorização/internação
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Fonte única: itens de GSP quitada, com colunas `_reg` de internação e autorização | ~100 mil linhas (2026) |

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
- Renomeações padrão do lote (`nroua → sk_localizacao`, `idcliente →
  sk_beneficiario`, `nrocontratado → sk_prestador`, `nroservico → sk_servico`,
  `qtdinformada → qtdservico`, `anomes → anomesatendimento`, `autorizacao →
  nroautorizacao`).
- Colunas exclusivas desta query: `nrosenhaautorizacaomae`,
  `nroregimeinternacao_reg`, `nrotpointernacao_reg`.
- **Colunas duplicadas no SELECT**: `dtabasecalculo` e `nrotpogsp` aparecem
  duas vezes (lista de colunas desorganizada, sem efeito no resultado).
- Sem agregação.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nrotpointernacao_REG = 1 AND nroregimeinternacao_reg = 3` | WHERE | **hardcoded** — Internação Domiciliar (comentário no arquivo); substitui a lista de serviços usada nos outros programas |
| `DATE(dtaatendimento) BETWEEN DATE '2021-01-01' AND CURRENT_DATE` | WHERE | **hardcoded** — janela do painel com teto dinâmico |
| `vlrcalculado > 0` | — | **ausente** — diferente das demais queries prata do lote, itens com valor zero entram no resultado |

---

## 7. Regras de negócio

- **Definição de internação domiciliar**: `nrotpointernacao_reg = 1`
  (internação) e `nroregimeinternacao_reg = 3` (regime domiciliar) — recorte por
  atributo da GSP, não por procedimento.
- **Janela com teto `CURRENT_DATE`**: mesma convenção de Hiperdia.
- **Sem filtro de valor**: itens com `vlrcalculado = 0` são mantidos (útil para
  conferência de cobertura, mas impacta totais se não filtrado na agregação).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `anomesatendimento` | Ano-mês do atendimento (`anomes`, AAAAMM) |
| `nrogsp` | Número da GSP |
| `nroautorizacao` | Número da autorização (`autorizacao`) |
| `sk_prestador` | `nrocontratado` |
| `sk_localizacao` | Código da UA |
| `nrotpogsp` | Tipo da GSP (duplicada no SELECT) |
| `nrocartao` | Número da carteira |
| `nroinscricao`, `seqcliente` | Identificação do beneficiário |
| `sk_beneficiario` | `idcliente` |
| `dtabasecalculo` | Data base do cálculo (duplicada no SELECT) |
| `dtaquitada` | Data de quitação |
| `dtaatendimento` | Data de atendimento |
| `sk_servico` | `nroservico` |
| `qtdservico` | Quantidade informada (`qtdinformada`) |
| `qtdpaga` | Quantidade paga |
| `vlrcalculado`, `vlrparticipacao` | Valor calculado/pago e participação |
| `nrosenhaautorizacaomae` | Senha da autorização mãe (hierarquia de autorização) |
| `nroregimeinternacao_reg`, `nrotpointernacao_reg` | Regime (3 = domiciliar) e tipo (1 = internação) |

---

## 9. Cuidados e limitações

1. **Sem filtro `vlrcalculado > 0`**: ao agregar valores, filtrar itens sem
   valor na consulta consumidora (as demais queries do lote já filtram).
2. **`_reg` como recorte de domínio**: depende da qualidade das colunas
   `nrotpointernacao_reg`/`nroregimeinternacao_reg` — GSPs sem o atributo
   preenchido ficam de fora mesmo sendo domiciliares.
3. **Colunas duplicadas** (`dtabasecalculo`, `nrotpogsp`): inofensivas, mas
   geram ambiguidade se o resultado for consumido por nome (usar posição ou
   deduplicar).
4. **Uma linha por item**: guias com múltiplos itens repetem `nrogsp`,
   `nroautorizacao` e `nrosenhaautorizacaomae` — contar guias exige
   `DISTINCT nrogsp`.
5. **Teto dinâmico**: resultado varia diariamente; fixar a data para
   reproduzibilidade.
6. **Sem lista de serviços**: qualquer procedimento dentro de internação
   domiciliar entra — o equivalente ao fato T-SQL
   (`FATO_INTERNACAO_DOMICILIAR` sobre `GEPROM.GUIAS_ID`) usa a mesma
   definição via autorização (tipo 1, regime 3).

---

## 10. Como usar numa demanda

1. Junte com `dim_servico` (`sk_servico`), `dim_geografica` (`sk_localizacao`)
   e `beneficiario` (`sk_beneficiario`) para análise multidimensional.
2. Agregue `SUM(vlrcalculado)` **com filtro `vlrcalculado > 0`** por
   `sk_prestador`/`sk_localizacao`/`anomesatendimento`.
3. Conte internações por `DISTINCT nrogsp` (ou `nroautorizacao`) — não por
   linhas.
4. Para comparar com o painel legado, cruze por `nrogsp` com a fato
   `FATO_INTERNACAO_DOMICILIAR`/staging `STG.GEPROM.GUIAS_ID`.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte da query (colunas `_reg`, `anomes`, `autorizacao`)
- `prata\dim_servico.md`, `prata\dim_geografica.md` — dimensões para enriquecimento
- `prata\beneficiario.md`, `prata\prestador.md` — dimensões alvo de `sk_beneficiario`/`sk_prestador`
- `queries\painel_atencao_a_saude_fato_internacao_domiciliar.md` — versão T-SQL da mesma fato (sobre `GEPROM.GUIAS_ID`, com complexidade/pacote/UF)
- `queries\painel_atencao_a_saude_stg_geprom_guias_id.md` — staging que define o recorte de internação domiciliar (tipo 1 + regime 3)
