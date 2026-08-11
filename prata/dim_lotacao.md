# dim_lotacao

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de lotação (setor/área interna da GEAP): código e nome da lotação com
a lotação superior (hierarquia). Usada em análises administrativas/operacionais.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | sklotacao | int | Surrogate key da dimensão |
| 2 | nrolotacao | int | Código da lotação |
| 3 | nmelotacao | string | Nome da lotação |
| 4 | nmeltcsuperior | string | Nome da lotação superior (hierarquia) |
| 5 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (3 linhas)

| nrolotacao | nmelotacao | nmeltcsuperior |
|---|---|---|
| 20 | Gerência de Serviços e Instalações | ADMINISTRATIVO |
| 3 | FINANCEIRO | (nulo) |
| 43 | Gerência Regional Nordeste | SUEST |

## Observações

- Estrutura obtida via `SELECT * LIMIT 3` (DESCRIBE não executado).
- `nmeltcsuperior` pode vir nulo para lotações de topo.

## Consultas de referência

```sql
SELECT nrolotacao, nmelotacao, nmeltcsuperior
FROM prata.dim_lotacao
ORDER BY nmeltcsuperior, nmelotacao;
```
