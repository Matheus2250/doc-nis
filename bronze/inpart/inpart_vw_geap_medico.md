# inpart_vw_geap_medico

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Médicos solicitantes de OPME no Inpart: CRM, nome, UF e código externo
(`cdexterno`). Pode conter linhas duplicadas para o mesmo `idmedico`
(atualizações ao longo do tempo).

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idmedico | int | Id do médico no Inpart |
| 2 | crm | string | Número do CRM |
| 3 | nome | string | Nome do médico |
| 4 | uf | string | UF do CRM |
| 5 | cdexterno | string | Código externo (nroprofissional GEAP?) |
| 6 | dtcotacao | timestamp(3) | Data de inclusão |
| 7 | dataultimaalteracao | timestamp(3) | Última alteração |
| 8 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idmedico | crm | nome | uf | dtcotacao | dataultimaalteracao |
|---|---|---|---|---|---|
| 135025427 | 99999 | Médico Teste | SC | 1900-01-01 00:00:00.000 | 2025-10-10 19:30:07.706 |
| 135025427 | 99999 | Médico Teste | SC | 1900-01-01 00:00:00.000 | 2026-01-15 20:37:57.300 |

## Observações

- **Duplicação**: mesmo `idmedico` com `dataultimaalteracao` distintas —
  deduplicar (ex.: `ROW_NUMBER()` por `idmedico` ordenado por
  `dataultimaalteracao DESC`).
- Existe registro de teste ("Médico Teste", CRM 99999) — filtrar em análises.
- `cdexterno` nulo na amostra.

## Consultas de referência

```sql
-- Última versão de cada médico
SELECT idmedico, crm, nome, uf
FROM (
  SELECT idmedico, crm, nome, uf,
         ROW_NUMBER() OVER (PARTITION BY idmedico ORDER BY dataultimaalteracao DESC) rn
  FROM bronze.inpart_vw_geap_medico
) t
WHERE rn = 1;
```
