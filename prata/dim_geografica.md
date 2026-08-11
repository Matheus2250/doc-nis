# dim_geografica

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão geográfica das Unidades de Atendimento (UA) da GEAP: código e nome da
UA, UF e região. Inclui entradas especiais como "CALL CENTER". Referência para
agregações por UF/região.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | skgeografica | int | Surrogate key da dimensão |
| 2 | nroua | int | Código da Unidade de Atendimento |
| 3 | abrua | string | Sigla/UF da Unidade de Atendimento |
| 4 | nmeua | string | Nome da Unidade de Atendimento/UF |
| 5 | codregiao | string | Código da região (N, NE, S, SE, CO) |
| 6 | nmeregiao | string | Nome da região (Norte, Sul...) |
| 7 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (3 linhas)

| nroua | abrua | nmeua | codregiao | nmeregiao |
|---|---|---|---|---|
| 19 | RS | RIO GRANDE DO SUL | S | Sul |
| 24 | AC | ACRE | N | Norte |
| 98 | CALL | CALL CENTER | (nulo) | (nulo) |

## Observações

- `DESCRIBE` retornou erro de acesso ao S3; estrutura obtida via `SELECT * LIMIT 3`.
- Entrada especial "CALL CENTER" (nroua 98) sem região — tratar como categoria
  própria em agregações.
- `abrua` funciona como UF para joins com beneficiário/carteira.

## Consultas de referência

```sql
-- Todas as UAs por região
SELECT nmeregiao, abrua, nmeua
FROM prata.dim_geografica
ORDER BY nmeregiao, abrua;
```
