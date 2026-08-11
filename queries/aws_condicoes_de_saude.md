# Query: Condições de Saúde por Matrícula (Iron Resumo Saúde)

> Arquivo: `queries\Query's\AWS - Condições de Saúde.txt`
> Uso: consolidar, por matrícula (beneficiário), 22 flags de condições crônicas
> de saúde declaradas na plataforma Iron (resumo de saúde), com total de
> condições por beneficiário — população de beneficiários ativos com primeiro
> inquérito finalizado.

---

## 1. Objetivo

Produz uma tabela **1 linha por matrícula** com presença (0/1) de cada condição
crônica (diabetes, hipertensão, cardiopatia, câncer, saúde mental, etc.) e o
`Total_Condicoes` (0 a 22). O resultado permite responder, por exemplo:

- "Quantos beneficiários ativos têm diabetes e hipertensão simultaneamente?"
- "Qual a distribuição de comorbidades por matrícula?"
- "Quais matrículas têm o maior número de condições cadastradas?"

A união beneficiário ↔ resumo de saúde é feita pelo **CPF**; a matrícula é
montada como `NroInscricao-SeqCliente` do cadastro.

---

## 2. Fluxo geral (CTEs)

Não há CTEs — pipeline em dois níveis de agregação dentro do `FROM`:

```
iron_resumo_saude IRS (registros de resumo de saúde por usuário)
│  LEFT JOIN por CPF normalizado (11 dígitos)
▼
geap_vw_beneficiario VW
│  WHERE VW.Situacao = 'Ativo'
│  AND usuario_primeiro_inq_finalizado = TRUE
▼
Sub: MAX(CASE flag=TRUE → 1) por condição, GROUP BY matricula
│      + Total_Condicoes (soma das 22 flags)
▼
SELECT externo: SUM(...) GROUP BY Matricula  (agregação sobre Sub)
▼
ORDER BY Matricula
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_resumo_saude` | bronze | Registros de resumo de saúde da Iron; flags `resumosaude_*` (boolean) e `usuario_cpf`, `usuario_primeiro_inq_finalizado` | — |
| `geap_vw_beneficiario` | bronze | Cadastro de beneficiários (view); fornece `NroInscricao`, `SeqCliente`, `NroCpfCliente`, `Situacao` | — |

> As duas tabelas não possuem documentação própria em `bronze\`. Contexto da
> integração Iron em `relações\integracao_iron.md`.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Resumo de saúde × beneficiário | `CAST(IRS.usuario_cpf AS VARCHAR) = LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0')` — CPF normalizado com zeros à esquerda (11 dígitos) |
| Matrícula (agrupamento) | `CONCAT(NroInscricao, '-', SeqCliente)` |

---

## 5. Detalhamento (estágios)

### Subquery `Sub` — flags por matrícula
- `MAX(CASE WHEN IRS.resumosaude_<condicao> = true THEN 1 ELSE 0 END)` para
  cada uma das 22 condições: a flag vale **1 se ao menos um registro** do
  usuário tiver a condição `true` (não é contagem de registros).
- `Total_Condicoes` = soma das 22 flags (0 a 22).
- Agrupa por matrícula — o `MAX` neutraliza a multiplicação de linhas do
  `LEFT JOIN` (um usuário pode ter vários registros no resumo de saúde).
- `WHERE VW.Situacao = 'Ativo'` e `usuario_primeiro_inq_finalizado = TRUE`
  restringem a população.

### `SELECT` externo — passagem
- `SUM(...)` + `GROUP BY Matricula`: como `Sub` já entrega 1 linha por
  matrícula, o `SUM` é identidade (redundante) — só reordena e limpa o nome
  das colunas.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `VW.Situacao = 'Ativo'` | `WHERE` da subquery | **hardcoded** — restringe a beneficiários ativos; a lista de condições (22 colunas) também é fixa |
| `usuario_primeiro_inq_finalizado = TRUE` | `WHERE` da subquery | **hardcoded** — só usuários que concluíram o primeiro inquérito |
| `resumosaude_<condicao> = true` | CASEs | **hardcoded** — 22 condições fixas no SQL |

Não há filtros de data, contratado ou plano.

---

## 7. Regras de negócio

- **Flag de condição** = `MAX(CASE WHEN flag = true THEN 1 ELSE 0 END)`:
  presença da condição em qualquer registro histórico do usuário (janela
  temporal do resumo de saúde, definida na origem Iron).
- **`Total_Condicoes`** = soma aritmética das 22 flags — valor entre 0 e 22.
- **Matrícula** = `NroInscricao-SeqCliente` (formato usado pelo cadastro GEAP
  para identificar o indivíduo da família).
- **Junção por CPF**: o CPF do resumo de saúde é comparado com o CPF do
  cadastro padronizado em 11 dígitos (zeros à esquerda).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | `NroInscricao-SeqCliente` do beneficiário |
| `Diabetes`, `Hipertensao`, `Cardiopatia`, `Doenca_Respiratoria`, `Asma_Bronquite`, `Renal`, `Renal_Cronico`, `Renal_Cronico_Dialise`, `Doenca_Osteomuscular`, `Dislipidemia`, `Cancer`, `Saude_Mental`, `Hipotireoidismo`, `Anemia_Falciforme`, `Insuficiencia_Hepatica`, `HIV_AIDS`, `Transplante`, `Imunossuprimido`, `Artrite`, `Osteoporose`, `Doenca_Cerebrovascular`, `Doenca_Sistema_Endocrino` | Flags 0/1 de presença de cada condição |
| `Total_Condicoes` | Soma das 22 flags (0 a 22) |

---

## 9. Cuidados e limitações

1. **`LEFT JOIN` efetivamente INNER**: o `WHERE VW.Situacao = 'Ativo'` elimina
   usuários sem correspondência no cadastro (ou com CPF divergente) — a
   população final é só de beneficiários casados por CPF.
2. **Dependência do CPF**: beneficiário sem CPF no `geap_vw_beneficiario`, ou
   com máscara/pontuação no CPF do resumo de saúde, não casa (`LPAD` só
   completa zeros — não remove pontuação).
3. **`usuario_primeiro_inq_finalizado = TRUE`**: usuários sem inquérito
   finalizado ficam de fora da análise.
4. **`SUM` externo redundante**: a subquery já agrupa por matrícula; o `SUM`
   não altera o resultado, apenas re-emite os valores.
5. **Flags booleanas da origem**: a janela temporal dos registros do resumo de
   saúde (e o significado de `true`/ausência) é definida na plataforma Iron —
   não é controlada pela query.
6. **Sem data/contratado**: o resultado é um retrato consolidado de toda a
   população ativa; não dá para filtrar por competência dentro da query.

---

## 10. Como usar numa demanda

1. Execute como está para obter a base completa de matrículas com condições.
2. Para recortes (plano, UF, contratado), faça um `JOIN` externo com a carteira
   (ex.: `prata\carteira_beneficiario*.md`) usando `Matricula` (ou `NroInscricao`
   + `SeqCliente` separados).
3. Para cruzar com despesa, junte por `NroInscricao/SeqCliente` com
   `faturamento_consolidado` (`IDCliente` no formato `inscricao-seq`).
4. Leia o resultado: `Total_Condicoes = 0` indica beneficiário ativo com
   inquérito finalizado mas sem nenhuma condição marcada; `Total_Condicoes > 0`
   permite priorizar carteiras por comorbidade.

---

## 11. Referências relacionadas

- `relações\integracao_iron.md` — relações das tabelas Iron com o cadastro GEAP
- `prata\iron_pessoa.md` — dados de pessoas na Iron (CPF/carteira)
- `prata\beneficiarios_iron.md` — cadastro de beneficiários enviados à Iron
- `prata\faturamento_consolidado.md` — para cruzar condições com despesa
