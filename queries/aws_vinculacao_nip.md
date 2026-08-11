# Query: Vinculação de Registros NIP (ANS)

> Arquivo: `queries\Query's\AWS - Vinculação NIP.txt`
> Uso: listar vínculos entre NIP (Número de Identificação do Profissional, ANS)
> e registros vinculados, a partir de `DtaAtualizacao >= 2023-01-01`.

---

## 1. Objetivo

Extrai os vínculos de registro NIP da tabela `geap_nip013_ans_vinculacao_registros_nip`:
para cada vínculo, informa o NIP, o tipo de vinculação, o registro vinculado e
sua descrição, usuário e data de atualização, além da flag de flexibilização.

O resultado permite responder:
- "Quais profissionais (NIP) estão vinculados a quais registros (ANS)?"
- "Quais tipos de vinculação existem e desde quando foram atualizados?"
- "Há registros com flexibilização habilitada (`StaFlexibilizacao`)?"
- "Quem atualizou os vínculos e quando?" (auditoria via `UserId`/`DtaAtualizacao`)

---

## 2. Fluxo geral (CTEs)

Sem CTEs:

```
bronze.geap_nip013_ans_vinculacao_registros_nip
        │
        ▼
WHERE DtaAtualizacao >= date '2023-01-01'
        │
        ▼
SELECT (8 colunas) — sem DISTINCT/agregação
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_nip013_ans_vinculacao_registros_nip` | bronze | Fonte única: vínculos de registro NIP | — |

> Tabela sem documentação própria no bronze; descrição mínima acima (domínio
> `geap_nip*` — registros/profissionais ANS).

---

## 4. Chaves de junção

N/A — SELECT simples, sem joins.

---

## 5. Detalhamento (estágios)

1. `SELECT` das 8 colunas da tabela.
2. `WHERE DtaAtualizacao >= date '2023-01-01'` — apenas vínculos atualizados a
   partir de 2023.
3. Sem `DISTINCT`, sem `GROUP BY`, sem `ORDER BY` e sem `LIMIT`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `DtaAtualizacao >= date '2023-01-01'` | `WHERE` | **hardcoded** — janela fixa de atualização; aumentar/remover para ver histórico completo |

---

## 7. Regras de negócio

- Nenhuma transformação: colunas retornadas como estão.
- Semântica dos campos segue o domínio ANS:
  - `NroTpoVinculacao` — tipo do vínculo;
  - `NroRegistroVinculado`/`DesRegistroVinculado` — registro vinculado e descrição;
  - `StaFlexibilizacao` — flag de flexibilização (valores exatos não documentados na query).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `NroVinculacaoRegistro` | Identificador do vínculo |
| `NroGeapNip` | Número do NIP GEAP vinculado |
| `NroTpoVinculacao` | Tipo de vinculação |
| `NroRegistroVinculado` | Registro vinculado ao NIP |
| `DesRegistroVinculado` | Descrição do registro vinculado |
| `UserId` | Usuário que atualizou o vínculo |
| `DtaAtualizacao` | Data da atualização |
| `StaFlexibilizacao` | Flag de flexibilização |

---

## 9. Cuidados e limitações

1. **Sem `DISTINCT`/`ORDER BY`**: pode haver repetidos e a saída não é estável
   entre execuções (ordem física).
2. **Sem `LIMIT`**: retorna todos os vínculos desde 2023 — validar volume antes
   de rodar sem restrição.
3. **Filtro de data sobre `DtaAtualizacao`**: vínculos criados antes de 2023 mas
   nunca atualizados ficam de fora — se a demanda é "todos os vínculos", remover
   o filtro ou filtrar pela data de criação (campo não usado na query).
4. **Valores de `StaFlexibilizacao`/`NroTpoVinculacao`** não são traduzidos na
   query — conferir domínio na origem se necessário.

---

## 10. Como usar numa demanda

1. Execute direto para obter a base de vínculos desde 2023.
2. Para um NIP ou registro específico, adicione
   `AND NroGeapNip IN (...) ` ou `AND NroRegistroVinculado = ...`.
3. Para auditoria, filtre por `UserId` e ordene por `DtaAtualizacao DESC`.
4. Para totalizar, envolva em `SELECT COUNT(*) FROM (...) `.

---

## 11. Referências relacionadas

- Nenhuma tabela/query documentada no repositório cobre o domínio `geap_nip*`;
  relacionar com `relações\cadastro.md` para eventual cruzamento com cadastro de prestadores/profissionais.
