# inpart_vw_geap_hospital

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Hospitais/clientes no Inpart: `idcliente` (chave Inpart), nome, UF, tipo
(Próprio/Credenciado...), CNPJ e `cdexterno` — o código do contratado GEAP
(nrocontratado). Ponta da junção entre cotação (`idcliente`) e o cadastro de
contratados GEAP.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idcliente | int | Id do hospital no Inpart |
| 2 | nome | string | Nome (ex.: "PHD - PACE HOSPITAL LTDA - 11109980") |
| 3 | uf | string | UF |
| 4 | tipohospital | string | Tipo (Próprio, Credenciado...) |
| 5 | cnpj | string | CNPJ |
| 6 | cdexterno | string | Código externo = nrocontratado GEAP |
| 7 | dtcotacao | timestamp(3) | Data de inclusão |
| 8 | dataultimaalteracao | timestamp(3) | Última alteração |
| 9 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idcliente | nome | uf | tipohospital | cnpj | cdexterno |
|---|---|---|---|---|---|
| 49322 | PHD - PACE HOSPITAL LTDA - 11109980 | MG | Próprio | 00064842000107 | 11109980 |
| 49322 | PHD - PACE HOSPITAL LTDA - 11109980 | MG | Próprio | 00064842000107 | 11109980 |

## Observações

- Linhas duplicadas (mesmo `idcliente` com `dtcotacao` diferentes) — deduplicar
  por `idcliente` + `dataultimaalteracao` ou usar `cdexterno` para joins.
- `cdexterno` é o elo com `nrocontratado` das tabelas GEAP (bronze/prata).

## Consultas de referência

```sql
-- Hospitais próprios
SELECT DISTINCT idcliente, nome, uf, cnpj, cdexterno
FROM bronze.inpart_vw_geap_hospital
WHERE tipohospital = 'Próprio';
```
