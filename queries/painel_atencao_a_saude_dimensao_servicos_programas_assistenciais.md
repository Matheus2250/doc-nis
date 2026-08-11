# Query: Painel Atenção à Saúde — Dimensão Serviços dos Programas Assistenciais

> Arquivo: `queries\Query's\Painel Atenção à Saúde\Dimensão Serviços Programas Assistenciais.txt`
> Uso: gerar a **dimensão de serviços** dos programas assistenciais do painel
> (PGC, Tratamento Seriado, Hiperdia e Internação Domiciliar), enriquecida com as
> descrições do catálogo SIP (`ps01/ps45/ps47/ps49/ps50`) e chave `SKSERVICO`.

---

## 1. Objetivo

Materializar a lista fechada de serviços que definem os programas assistenciais,
com os nomes do catálogo, para:

- Servir de "dicionário" da dimensão nos fatos do painel (juntar por `nroservico`);
- Garantir que a classificação PGC/Tratamento Seriado/Hiperdia/Internação Domiciliar
  use a mesma lista em todas as análises;
- Exibir a hierarquia SIP do serviço: grupo, subgrupo, tabela e grupo de serviço.

O resultado permite responder: "quais serviços compõem cada programa e como eles se
classificam no catálogo SIP?"

---

## 2. Fluxo geral (CTEs)

```
CTE servicos (lista única de NroServico):
  34 códigos PGC (hardcoded)
  16 códigos Tratamento Seriado (hardcoded)
  11 códigos Hiperdia (hardcoded)
  ── UNION ──
  Internação Domiciliar (DISTINCT nroservico do faturamento com
     nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3, desde 2021)

        ▼  INNER JOIN geap_ps01_servico (nroservico)
        ▼  LEFT JOIN ps45 (nrotabservico), ps47 (nrogrpservico),
        ▼            ps50 (nrosubgrpsip), ps49 (nrogrpsip)
SELECT DISTINCT → SKSERVICO (ROW_NUMBER por nroservico) + descrições SIP
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Origem da lista de Internação Domiciliar (na CTE `servicos`) | — |
| `geap_ps01_servico` | bronze | Catálogo de serviços: nome, subgrupo, tabela, grupo | — |
| `geap_ps45_tabela_servico` | bronze | Nome da tabela de serviço (`nmetabservico`) | — |
| `geap_ps47_grupo_servico` | bronze | Nome do grupo de serviço (`nmegrpservico`) | — |
| `geap_ps50_sub_grupo_sip` | bronze | Nome do subgrupo SIP (`nmesubgrpsip`) | — |
| `geap_ps49_grupo_sip` | bronze | Nome do grupo SIP (`nmegrpsip`) | — |

> As tabelas `geap_ps*` não possuem documentação própria em `bronze\` — descrição
> mínima acima.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Lista × catálogo | `s.nroservico = ps01.nroservico` (INNER JOIN) |
| Catálogo × hierarquia | `ps01.nrotabservico = ps45.nrotabservico`; `ps01.nrogrpservico = ps47.nrogrpservico`; `ps01.nrosubgrpsip = ps50.nrosubgrpsip`; `ps50.nrogrpsip = ps49.nrogrpsip` |

---

## 5. Detalhamento

### CTE `servicos`
- Blocos `SELECT nroservico UNION ...` com os serviços **hardcoded**:
  - **PGC**: 34 códigos `9789xxxx`/`979xxxxx` (ex.: `97890014`, `97950203`, `97960209`);
  - **Tratamento Seriado**: 16 códigos (ex.: `97870803`, `97920096`, `97930180`);
  - **Hiperdia**: 11 códigos (ex.: `97850012`, `98920006`, `97060046`);
  - **Internação Domiciliar** (dinâmica): `SELECT DISTINCT nroservico FROM
    prata.faturamento_consolidado WHERE nrotpointernacao_reg = 1 AND
    nroregimeinternacao_reg = 3 AND DATE(dtaatendimento) >= DATE '2021-01-01'`.
- O `UNION` deduplica os códigos entre os blocos.

### `SELECT` final
- `INNER JOIN geap_ps01_servico` (só serviços existentes no catálogo entram);
- `LEFT JOIN` das 4 tabelas de hierarquia para trazer os nomes;
- `SELECT DISTINCT` + `SKSERVICO = ROW_NUMBER() OVER (ORDER BY ps01.nroservico)`
  (numeração determinística pela ordem do código) e `ORDER BY` implícito no row_number.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| Listas de 34+16+11 códigos | CTE `servicos` | **hardcoded** — PGC / Tratamento Seriado / Hiperdia |
| `nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3` | CTE `servicos` | internação domiciliar (bloco dinâmico) |
| `DATE(dtaatendimento) >= DATE '2021-01-01'` | CTE `servicos` | janela do bloco dinâmico |

---

## 7. Regras de negócio

- **Chave da dimensão**: `SKSERVICO = ROW_NUMBER() OVER (ORDER BY ps01.nroservico)` —
  numeração sequencial; muda se a lista ou o catálogo mudar.
- **Só catálogo conhecido**: o `INNER JOIN` com `ps01` descarta códigos da lista que
  não existam no catálogo de serviços.
- **Bloco dinâmico vs blocos fixos**: PGC/TS/Hiperdia são listas fechadas; a
  Internação Domiciliar é derivada do faturamento (novos serviços aparecem sozinhos).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `SKSERVICO` | Chave numérica da dimensão (1..N por `nroservico`) |
| `nmegrpservico` | Grupo de serviço (ps47) |
| `nmegrpsip` | Grupo SIP (ps49) |
| `nmeservico` | Nome do serviço (ps01) |
| `nmesubgrpsip` | Subgrupo SIP (ps50) |
| `nmetabservico` | Tabela de serviço (ps45) |
| `nroprtanestesico` | Flag de porte anestésico do serviço |
| `nroservico` | Código do serviço — chave de junção com os fatos |

---

## 9. Cuidados e limitações

1. **`SKSERVICO` instável** — gerado por `ROW_NUMBER`, a numeração muda se a lista
   de serviços ou o catálogo mudar; não usar como chave persistente entre execuções.
2. **Lista duplicada** com a `Dimensão Beneficiários Programas` (mesmos 61 códigos) —
   atualizar as duas queries juntas ao incluir serviços de programa.
3. **Apenas serviços com `ps01` correspondente** — código órfão na lista some da
   dimensão (e daí os fatos ficam sem linha na dimensão).
4. **Janela 2021+ só para o bloco dinâmico** — a Internação Domiciliar não traz
   serviços anteriores a 2021; os blocos fixos não têm essa restrição.
5. **LEFT JOINs de hierarquia** podem deixar nomes NULL se o serviço não estiver
   vinculado à tabela/grupo (ex.: `nmetabservico` NULL).

---

## 10. Como usar numa demanda

1. Materialize a dimensão (`CREATE TABLE prata.dim_servicos_programas AS ...`) e
   junte aos fatos do painel por `nroservico`.
2. Para incluir um novo serviço de programa: adicione o código ao bloco fixo correto
   **e** à lista da `Dimensão Beneficiários Programas`.
3. Use `nmegrpsip`/`nmesubgrpsip` para filtrar/agrupar os fatos pela hierarquia SIP.
4. Verifique se todos os códigos da lista têm descrição (`nmeservico` não NULL).

---

## 11. Referências relacionadas

- `prata\dim_servico.md` — dimensão de serviços prata (catálogo completo)
- `prata\faturamento_consolidado.md` — fonte do bloco dinâmico (internação domiciliar)
- `queries\painel_atencao_a_saude_dimensao_beneficiarios_programas.md` — mesma lista
  de serviços (manter sincronizada)
- `queries\painel_atencao_a_saude_fato_hiperdia.md` — fato que consome a dimensão (Hiperdia)
