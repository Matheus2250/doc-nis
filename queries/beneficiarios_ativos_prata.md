# Query: Beneficiários Ativos (Crianças e Adolescentes ≤ 14 anos)

> Arquivo: `queries\Query's\Beneficiários ativos (prata).txt`
> Uso: extrair a carteira de beneficiários **ativos/suspensos com até 14 anos** e
> sem reciprocidade (`stareciprocidade = 0`) da `prata.beneficiario`, com dados
> cadastrais normalizados (sem acentos).

---

## 1. Objetivo

Lista simples, 1 linha por beneficiário, com:

- Identificação: UA, CIB (`num_associado`) e nome.
- Idade atual, plano, endereço completo (logradouro, número, bairro, cidade, UF).
- Textos limpos via `TRANSLATE` (remoção de acentos em nome, plano, endereço, cidade).

O resultado permite responder: "qual é a carteira atual de crianças/adolescentes
(≤ 14 anos) sem reciprocidade, com endereço e plano?" — tipicamente usado para
programas assistenciais (pediatria, saúde bucal) ou malings.

---

## 2. Fluxo geral

```
prata.beneficiario
   │  WHERE idadeatual <= 14
   │    AND stareciprocidade = 0
   │    AND situacao IN ('A', 'S')
   ▼
SELECT direto (10 colunas, TRANSLATE remove acentos)
   → 1 linha por beneficiário
```

Não há CTEs nem joins — um único SELECT com filtros.

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `beneficiario` | prata | Fonte única — cadastro de beneficiários com dados de plano e endereço do titular | — |

---

## 4. Chaves de junção

Não há junções (consulta de tabela única).

---

## 5. Detalhamento

- **Filtros** (WHERE):
  - `idadeatual <= 14` — crianças e adolescentes (idade calculada na execução).
  - `stareciprocidade = 0` — sem vínculo de reciprocidade.
  - `situacao IN ('A', 'S')` — Ativo ou Suspenso.
- **Tratamento de texto**: `TRANSLATE` aplicado em `nmecliente`, `nmeplano`,
  `logradourotitular` e `nmecidadetitular` (mapeamento completo de acentos
  maiúsculos/minúsculos → sem acentos). `bairro` e demais campos numéricos vão
  direto.
- Saída com aliases em PT: `Nome`, `Idade`, `Plano`, `Endereco`, `Numero`,
  `Cidade`, `UF`, `UA`, `CIB`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `idadeatual <= 14` | WHERE | hardcoded — limite de idade da carteira |
| `stareciprocidade = 0` | WHERE | hardcoded — exclui reciprocidade |
| `situacao IN ('A', 'S')` | WHERE | hardcoded — Ativo e Suspenso (não inclui Cancelado) |

---

## 7. Regras de negócio

- **Faixa etária**: idade no momento da execução (`idadeatual` da tabela), não na
  data de referência — a lista muda conforme a data.
- **`situacao = 'S'`** (suspenso) é incluído propositalmente; se a demanda exigir
  só ativos, trocar para `situacao = 'A'`.
- **Endereço do titular**: as colunas `logradourotitular`/`numerotitular`/
  `nmecidadetitular`/`ufresidenciatitular` vêm do titular do contrato (dependents
  herdam o endereço do titular).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `UA` | Unidade de arrecadação (`ua_proprietaria`) |
| `CIB` | `num_associado` (carteira) |
| `Nome` | `nmecliente` sem acentos |
| `Idade` | `idadeatual` |
| `Plano` | `nmeplano` sem acentos |
| `Endereco`, `Numero`, `bairro` | Endereço (do titular) |
| `Cidade`, `UF` | Cidade (sem acentos) e UF de residência |

---

## 9. Cuidados e limitações

1. **Consulta sem filtro de data**: varre `prata.beneficiario` inteira; sem
   partição por situação — custo proporcional à tabela.
2. **`idadeatual` é dinâmica** — beneficiários mudam de faixa diariamente; para
   reproduzir um corte histórico é preciso congelar a data.
3. **`situacao = 'S'` (suspenso)** entra na lista — confirmar se é o desejado.
4. `TRANSLATE` remove acentos mas não normaliza outros caracteres (cedilha é
   mapeado para `c`/`C`; demais pontuações permanecem).
5. Endereço é o do **titular** — dependentes compartilham o endereço do titular.

---

## 10. Como usar numa demanda

1. Ajuste o limite de idade (`idadeatual <= 14`) se a faixa mudar.
2. Se a demanda for só de ativos, use `situacao = 'A'` (ou mantenha 'A','S' e
   filtre depois).
3. Exporte a lista para ações/malings: `Nome`, `Endereco`, `Cidade`, `UF` já vêm
   normalizados para integração.

---

## 11. Referências relacionadas

- `prata\beneficiario.md` — estrutura e semântica da tabela `prata.beneficiario`
