# Query: Beneficiários IRON por Competência (enquadramento A–E)

> Arquivo: `queries\Query's\Prata.Beneficiarios_Iron.txt`
> Uso: gerar o extrato mensal de beneficiários com enquadramento IRON (A–E) —
> provável query-fonte de `prata.beneficiarios_iron`.

---

## 1. Objetivo

- Para cada competência, uma linha por beneficiário enquadrado (A, B, C, D, E)
  com matrícula unificada, dados cadastrais, situação GEAP, enquadramento e
  status validado (Ativo/Cancelado).
- A regra `ordem = 1` resolve a "linha correta" quando há mais de um registro do
  beneficiário na mesma competência (prioriza registros sem cancelamento e o
  mais recente).
- Permite responder: "qual a base mensal de beneficiários elegíveis IRON, com
  status Ativo/Cancelado validado?".

## 2. Fluxo geral (CTEs)

```
bronze.iron_enquadramento (IE)
    enquadramento IN ('A','B','C','D','E')
        │
        ├─LEFT JOIN─► prata.beneficiario (VW)
        │   ON CAST(NULLIF(REGEXP_REPLACE(usuario_cpf,'[^0-9]',''),'') AS BIGINT)
        │      = VW.NroCpfCliente
        ▼
CTE Captacao: Matricula, DtCompetencia, StatusValidacao (CASE),
              ROW_NUMBER() OVER (PARTITION BY usuario_cpf, competencia
                 ORDER BY cancelamento NULL 1º, dtacancelamento DESC,
                          dtainscricao DESC) AS ordem
        ▼
SELECT ... FROM Captacao WHERE ordem = 1
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_enquadramento` | bronze | Enquadramento mensal por beneficiário (CPF + competência) | — |
| `beneficiario` | prata | Cadastro de beneficiário (join por CPF) | — |

## 4. Chaves de junção

- `usuario_cpf` limpo de não-dígitos (BIGINT) = `VW.NroCpfCliente`

## 5. Detalhamento

- CTE `Captacao`: monta `Matricula` (`NroInscricao` + '-' + `SeqCliente`),
  `DtCompetencia` (primeiro dia do mês via `date_parse` de `competencia` em
  `%Y%m`), `StatusValidacao` (CASE de §7) e `ordem` (ROW_NUMBER).
- SELECT final: projeta as colunas e filtra `ordem = 1`.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `IE.enquadramento IN ('A','B','C','D','E')` | CTE `Captacao` | **hardcoded** — categorias de enquadramento IRON |

## 7. Regras de negócio

- `StatusValidacao`: `'Cancelado'` se `dtacancelamento` preenchida e a diferença
  em meses entre o cancelamento e a competência for `>= 2`; senão `'Ativo'`.
- Prioridade da linha (`ordem`): registros **sem cancelamento** primeiro
  (CASE 1/2); depois `dtacancelamento` mais recente (DESC); depois
  `dtainscricao` mais recente (DESC).
- `DtCompetencia`: primeiro dia do mês da competência.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `competencia` | Competência AAAAMM |
| `Matricula` | `NroInscricao`-`SeqCliente` |
| `NmeCliente` | Nome do beneficiário |
| `sglsexo`, `idadeatual` | Sexo e idade |
| `SitGEAP` | Situação cadastral na GEAP (tabela origem) |
| `dtacancelamento` | Data de cancelamento (quando houver) |
| `enquadramento` | Categoria A–E |
| `StatusValidacao` | Ativo / Cancelado (validado por competência) |
| `DtCompetencia` | Primeiro dia do mês da competência |

## 9. Cuidados e limitações

1. **CPF**: `REGEXP_REPLACE` remove não-dígitos e `NULLIF` evita string vazia;
   o join é por BIGINT — beneficiário com CPF ausente/inválido não casa com o
   cadastro.
2. LEFT JOIN: beneficiário não encontrado em `prata.beneficiario` mantém a linha
   (colunas do VW nulas).
3. `ordem = 1` descarta outros registros da mesma competência — mudanças de
   cadastro no mês são resolvidas pela prioridade de §7 (intencional).
4. `StatusValidacao` difere de `SitGEAP`: o primeiro é regra de validade por
   competência; o segundo é a situação cadastral original.

## 10. Como usar numa demanda

1. A query não filtra competência — retorna todas; adicione
   `WHERE competencia = 'AAAAMM'` fora ou dentro do CTE para recorte mensal.
2. Para validar a carga, compare com `prata.beneficiarios_iron` na mesma
   competência.
3. Use `StatusValidacao = 'Ativo'` como elegibilidade mensal da integração.

## 11. Referências relacionadas

- `prata\beneficiarios_iron.md` — tabela destino (mesmas colunas)
- `prata\beneficiario.md` — cadastro de beneficiários (lado do join)
- `relações\integracao_iron.md` — contexto da integração Iron
