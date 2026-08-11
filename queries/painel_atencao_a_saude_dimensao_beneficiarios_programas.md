# Query: Painel Atenção à Saúde — Dimensão Beneficiários dos Programas

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Dimensão Beneficiários Programas.txt`
> Uso: gerar a **dimensão de beneficiários** do painel de atenção à saúde: quem
> participou de **programas assistenciais** (PGC, Tratamento Seriado, Hiperdia e
> Internação Domiciliar) desde 2021, com os dados cadastrais atuais (última
> atualização) e chave `SK_BENEFICIARIO`.

---

## 1. Objetivo

Identificar o conjunto de beneficiários que utilizou algum programa assistencial no
faturamento (a partir de 2021-01-01 e com valor calculado > 0) e materializá-lo como
dimensão, com o cadastro **mais recente** de cada beneficiário (última
`dataatualizacao` no `prata.beneficiario`), sem acentos nos campos de texto.

O resultado permite responder:

- "Quantos beneficiários únicos participaram dos programas, por idade, sexo, UF, plano?"
- "Qual a composição da carteira dos programas (endereço, situação, data de cancelamento)?"
- "Quais beneficiários juntar aos fatos do painel (Hiperdia, Auxílio Financeiro)?"

---

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado (serviços PGC/TS/Hiperdia OU internação domiciliar,
                          dtaatendimento >= 2021-01-01, vlrcalculado > 0)
        │  SELECT DISTINCT nroinscricao, seqcliente
        ▼
beneficiarios_programas (pares inscrição/seq dos usuários de programas)
        │
prata.beneficiario (stareciprocidade = 0, ROW_NUMBER por
        │  nroinscricao+seqcliente ORDER BY dataatualizacao DESC)
        ▼
beneficiario_ultimo (rn = 1 → cadastro mais recente)
        │  INNER JOIN por nroinscricao + seqcliente
        ▼
DIMENSÃO (SK_BENEFICIARIO = "inscricao-seqcliente", dados atuais sem acentos)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Identificação dos usuários de programas (CTE `beneficiarios_programas`) | — |
| `beneficiario` | prata | Cadastro do beneficiário (CTE `beneficiario_ultimo`) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Usuário de programa × cadastro | `b.nroinscricao = bp.nroinscricao` e `b.seqcliente = bp.seqcliente` |
| Dimensão (saída) | `SK_BENEFICIARIO = CONCAT(nroinscricao, '-', seqcliente)` |

---

## 5. CTE a CTE

### `beneficiarios_programas`
- `SELECT DISTINCT nroinscricao, seqcliente` de `faturamento_consolidado` onde:
  - `nroservico IN (...34 PGC + 16 Tratamento Seriado + 11 Hiperdia...)`, **ou**
  - internação domiciliar: `nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3`;
  - e `DATE(dtaatendimento) >= DATE '2021-01-01'` e `vlrcalculado > 0`.

### `beneficiario_ultimo`
- `prata.beneficiario b` com `stareciprocidade = 0`, com
  `ROW_NUMBER() OVER (PARTITION BY nroinscricao, seqcliente
  ORDER BY dataatualizacao DESC)`; mantém `rn = 1` (cadastro mais recente por par).

### `SELECT` final
- `INNER JOIN` das duas CTEs pelo par (inscrição, seq) e montagem das colunas
  com `TRANSLATE` para remoção de acentos em: `nmecliente`, `logradourotitular`,
  `nmecidadetitular`, `nmeplano`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nroservico IN (...)` (61 códigos) | CTE `beneficiarios_programas` | **hardcoded** — 34 PGC + 16 Tratamento Seriado + 11 Hiperdia |
| `nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3` | CTE `beneficiarios_programas` | internação domiciliar |
| `DATE(dtaatendimento) >= DATE '2021-01-01'` | CTE `beneficiarios_programas` | janela do painel |
| `vlrcalculado > 0` | CTE `beneficiarios_programas` | só eventos com valor |
| `stareciprocidade = 0` | CTE `beneficiario_ultimo` | exclui beneficiários com reciprocidade |
| `rn = 1` | CTE `beneficiario_ultimo` | última atualização por beneficiário |

---

## 7. Regras de negócio

- **`SK_BENEFICIARIO`**: `CONCAT(nroinscricao, '-', seqcliente)` — chave da dimensão
  para os fatos do painel.
- **Cadastro vigente**: `ROW_NUMBER()` por `dataatualizacao DESC` dentro de cada par
  (inscrição, seq) — o beneficiário entra 1× com os dados mais recentes.
- **Anonimização leve**: todos os campos de texto passam por `TRANSLATE` (remoção de
  acentos) — compatível com o padrão do painel.
- **`idade`** = `b.idadeatual` (coluna calculada do prata); **`cib`** = `num_associado`.
- **Endereço do titular**: `logradourotitular`/`numerotitular`/`nmecidadetitular`/
  `ufresidenciatitular` — a dimensão carrega o endereço do **titular**, não do dependente.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `SK_BENEFICIARIO` | Chave da dimensão (`nroinscricao-seqcliente`) |
| `nroinscricao`, `seqcliente` | Chaves naturais do beneficiário |
| `nmecliente` | Nome sem acentos |
| `dtanascimento`, `idade`, `sglsexo` | Perfil demográfico |
| `cpf`, `email`, `telefone`, `cib` | Documento e contatos (`cib` = `num_associado`) |
| `endereco`, `numero`, `bairro`, `cidade`, `uf` | Endereço do titular, sem acentos |
| `plano` | Plano sem acentos |
| `situacao`, `dtacancelamento` | Situação atual do beneficiário |
| `sglconveniada`, `dataatualizacao` | Conveniada e versão do cadastro |

---

## 9. Cuidados e limitações

1. **Lista de serviços duplicada** com a `Dimensão Serviços Programas Assistenciais`
   — novos serviços de programa precisam ser atualizados nos dois arquivos.
2. **Só entra quem teve `vlrcalculado > 0`** — beneficiário que usou o programa com
   valor zero (glosa total, cortesia) fica fora da dimensão.
3. **Endereço é do titular** — dependentes herdam o endereço do titular, não o próprio.
4. **`beneficiario` com várias linhas** — resolvido por `dataatualizacao` mais recente;
   se o cadastro tiver atualizações com data igual, o `ROW_NUMBER` é arbitrário.
5. **Janela fixa 2021-01-01 → hoje** — a dimensão cresce conforme novos eventos entram;
   reprocessar periodicamente.
6. **`stareciprocidade = 0`** exclui beneficiários em reciprocidade — pode subestimar
   a carteira dos programas se houver uso nesse regime.

---

## 10. Como usar numa demanda

1. Rode a query e materialize a dimensão (ex.: `CREATE TABLE prata.dim_beneficiarios_programas AS ...`).
2. Junte com os fatos do painel por `SK_BENEFICIARIO` (ou `nroinscricao`+`seqcliente`).
3. Para ajustar a janela, altere `DATE '2021-01-01'` (e o WHERE de período se houver).
4. Leia o resultado: agrupe por `uf`, `plano`, `situacao`, faixa de `idade` para o
   perfil dos usuários de programas.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte de identificação dos usuários de programas
- `prata\beneficiario.md` — cadastro usado na CTE `beneficiario_ultimo`
- `prata\dim_geografica.md` — cruzamentos por UF/cidade
- `queries\painel_atencao_a_saude_dimensao_servicos_programas_assistenciais.md` —
  lista de serviços dos programas (manter sincronizada)
- `queries\painel_atencao_a_saude_fato_hiperdia.md`,
  `queries\painel_atencao_a_saude_dwgeap_geprom_fato_auxilio_financeiro.md` —
  fatos do mesmo painel
