# dim_vinculo

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de vínculos familiares entre beneficiários (ex.: COMPANHEIRO(A), MAE,
ADOTANTE, MADRASTA, FILHO(A) ESTUDANTE, MENOR CURATELADO): descrição, limite de
idade, quantidade máxima de ocorrências e códigos ANS/e-Social. Referência para
joins por `nrovinculo` (vínculo do dependente com o titular).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | skvinculo | int | Surrogate key da dimensão |
| 2 | nrovinculo | int | Código do vínculo |
| 3 | desresumo | string | Descrição resumida (ex.: MAE) |
| 4 | desvinculo | string | Descrição completa (ex.: MAE, ADOTANTE, MADRASTA) |
| 5 | limmaxidade | int | Limite máximo de idade para o vínculo |
| 6 | dtainibicao | timestamp | Data de início da vigência |
| 7 | dtaatualizacao | timestamp | Data da última atualização |
| 8 | qtdmaxocorrencia | int | Quantidade máxima de ocorrências |
| 9 | nrovinculoans | int | Código do vínculo na ANS |
| 10 | nrovinculoesocial | int | Código do vínculo no e-Social |
| 11 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (5 linhas)

| nrovinculo | desvinculo | qtdmaxocorrencia | nrovinculoans | nrovinculoesocial |
|---|---|---|---|---|
| 30 | MENOR CURATELADO | 255 | 10 | 11 |
| 2 | COMPANHEIRO(A) | 1 | 3 | 2 |
| 4 | MAE, ADOTANTE, MADRASTA | 2 | 8 | 9 |
| 6 | ENTEADO(A) | 255 | 6 | 3 |
| 25 | FILHO(A) ESTUDANTE | 255 | 10 | (nulo) |

## Observações

- Estrutura obtida via `SELECT * LIMIT 5` (DESCRIBE não executado).
- `qtdmaxocorrencia` = 255 sugere "sem limite prático" em alguns vínculos.
- `nrovinculoesocial` pode vir nulo (ex.: FILHO(A) ESTUDANTE).

## Consultas de referência

```sql
-- Vínculos com limite de idade
SELECT nrovinculo, desvinculo, limmaxidade, qtdmaxocorrencia
FROM prata.dim_vinculo
WHERE limmaxidade IS NOT NULL
ORDER BY limmaxidade;
```
