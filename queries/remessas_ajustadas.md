# Query: Remessas Ajustadas (espelho TS × SISGEAP via guia_prestador)

> Arquivo: `queries\Query's\Remessas Ajustadas.txt`
> Uso: extrair o espelho de remessas (situação SISGEAP × TMS, valores,
> recursos e devoluções) para uma lista de contratados a partir da tabela
> materializada `prata.guia_prestador` — versão "pronta" da reconciliação
> `remessa_reconciliacao_tms_sisgeap`.

---

## 1. Objetivo

- Seleciona as colunas do espelho de remessas (mesmo layout da query de
  reconciliação TMS × SISGEAP) já materializado em `prata.guia_prestador`.
- O arquivo termina no início do filtro (`where nrocontratado in (`) — a lista
  de contratados **não está salva**; deve ser preenchida na execução.
- Permite responder, para os contratados da lista: situação de cada remessa,
  valores (informado × calculado × glosa), existência de recurso e devolução.

## 2. Fluxo geral (CTEs)

Sem CTEs — `SELECT` direto de `prata.guia_prestador` com normalizações:

```
prata.guia_prestador
  ├─ substr(dtaentrada/dtaquitada/..., 1, 10)  → datas yyyy-MM-dd
  ├─ TRANSLATE(...) em situações → remove acentos
  └─ WHERE nrocontratado in ( ... )            ← lista pendente no arquivo
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `guia_prestador` | prata | Espelho materializado remessa TMS × SISGEAP (por GSP) | — |

## 4. Chaves de junção

— (consulta de tabela única, sem joins)

## 5. Detalhamento

- Projeção das colunas do espelho; `TRANSLATE` remove acentos de
  `situacao_sisgeap`, `situacaotms` e situações de recurso; datas recortadas
  com `substr(..., 1, 10)`.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nrocontratado in (` | WHERE | **incompleto no arquivo** — a lista de contratados deve ser preenchida na execução |

## 7. Regras de negócio

- Sem regras de cálculo na query: os indicadores (`tem_recurso`, valores,
  devoluções) já vêm calculados na tabela materializada.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nrocontratado`, `nmecontratado` | Prestador e nome |
| `nroprotocolo`, `nrolote`, `nrogsp` | Identificação da remessa/GSP |
| `dtaentrada`, `dtaquitada` | Datas (yyyy-MM-dd) |
| `vlrinformado`, `vlrcalculado`, `glosa` | Valores |
| `situacao_sisgeap`, `situacaotms` | Situações (sem acentos) |
| `tem_recurso` | 'S'/'N' |
| `nrogsprecsigeap`, `nrogsprectms`, `remessarecsigeap`, `remessarectms`, `situacao_rec_sisgeap`, `situacao_rec_tms`, `dtaentrada_rec`, `dtaquitada_rec`, `vlrinformado_rec`, `vlrcalculado_rec`, `vlrglosa_rec` | Recurso(s) dos dois lados |
| `dt_devolucao`, `obs_devolucao` | Devolução da remessa |

## 9. Cuidados e limitações

1. **Arquivo truncado**: termina em `where nrocontratado in (` — sem a lista de
   contratados a query não executa.
2. Sem filtro de data ou remessa: retorna o histórico completo dos contratados
   da lista (custo proporcional ao período materializado).
3. Semântica das colunas: idêntica à da query de reconciliação
   (`remessa_reconciliacao_tms_sisgeap`) — usar aquele documento como
   referência de leitura.

## 10. Como usar numa demanda

1. Complete `nrocontratado in (...)` com os contratados da demanda.
2. Se a demanda for de remessa específica, filtre `nrolote`/`nrogsp` num
   `WHERE` externo.
3. Leia o resultado como na reconciliação: `tem_recurso = 'S'` → conferir
   colunas `*rec*`; `situacaotms = 'Devolvida'` → ler `obs_devolucao`;
   `vlrinformado ≠ vlrcalculado` → glosa.

## 11. Referências relacionadas

- `prata\guia_prestador.md` — estrutura da tabela
- `queries\remessa_reconciliacao_tms_sisgeap.md` — semântica do espelho de remessas
- `bronze\geap_ti029_batimento_remessa_tms.md` — batimento subjacente à tabela
