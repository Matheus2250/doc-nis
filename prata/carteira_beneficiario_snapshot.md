# carteira_beneficiario_snapshot

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Snapshot mensal da carteira de beneficiários (mesmo conteúdo e colunas da tabela
`carteira_beneficiario`, acrescido da partição `data_snapshot` e de campos
descritivos extras). Usada para análises históricas de elegibilidade com a visão
"como a carteira era no mês do snapshot".

## Estrutura (colunas)

A estrutura é praticamente a mesma de `carteira_beneficiario` (ver
`carteira_beneficiario.md` para descrição das colunas comuns), com as seguintes
adições:

| Coluna | Tipo | Descrição |
|---|---|---|
| data_snapshot | varchar | **Partição**: data do snapshot (ex.: 2026-08-01) |
| nmeuaproprietaria | string | Nome/estado da UA proprietária (variação de `ua_proprietaria`) |
| nromunicipioresidencia | double | Código IBGE do município de residência (variação de `nromunicipio`) |
| descrmotivamentocancelamentotitular | string | Descrição do motivo de cancelamento do titular (variação de `desmotivotitulargeap`) |

Observações:

- As colunas `data_snapshot`, `nmeuaproprietaria`, `nromunicipioresidencia` e
  `descrmotivamentocancelamentotitular` foram confirmadas no schema via
  `information_schema`.
- `anomescarga` (competência da linha, ex.: 201912) **não** é necessariamente
  igual a `data_snapshot` — a carga representa o mês dos dados; o snapshot
  representa quando a fotografia foi gerada.

## Amostra de dados (1 linha)

| data_snapshot | anomescarga | nroinscricao | nmecliente | nmeplano | tpobeneficiario | nrodetsitbeneficiario | origem |
|---|---|---|---|---|---|---|---|
| 2026-08-01 | 201912 | 1199909 | ISAIAS AVILA DE PAULA | GEAPCLASSICO | TITULAR | 4 | SISGEAP |

## Consultas de referência

```sql
-- Carteira de um mês, na visão do snapshot mais recente
SELECT nmeplano, ua_proprietaria, COUNT(*) AS qtd
FROM prata.carteira_beneficiario_snapshot
WHERE data_snapshot = DATE '2026-08-01'
  AND anomescarga = '202608'
  AND nrodetsitbeneficiario IN (1, 2, 4)
GROUP BY nmeplano, ua_proprietaria;
```
