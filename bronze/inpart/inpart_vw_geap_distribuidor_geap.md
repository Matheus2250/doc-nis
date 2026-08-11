# inpart_vw_geap_distribuidor_geap

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Distribuidores/fornecedores OPME vistos pelo cadastro GEAP: cada linha tem a
UA (`ua`), o `codigo` do contratado GEAP (nrocontratado), CNPJ, razão social,
nome fantasia, classes primária/secundária, contatos e o `iddistribuidor`
Inpart correspondente. Ponte entre o mundo Inpart e o cadastro de contratados
GEAP.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | ua | string | Unidade administrativa (UF) |
| 2 | codigo | string | Código do contratado GEAP (nrocontratado) |
| 3 | cnpj | string | CNPJ |
| 4 | razaosocial | string | Razão social |
| 5 | nomefantasi | string | Nome fantasia |
| 6 | nmeclasseprimaria | string | Classe primária (ex.: FORNECEDORES DIVERSOS) |
| 7 | nmeclassesecundaria | string | Classe secundária (ex.: FORNECEDOR DE OPME) |
| 8 | emailadm | string | E-mail administrativo |
| 9 | emailfat | string | E-mail de faturamento |
| 10 | ddd | string | DDD |
| 11 | telefone | string | Telefone |
| 12 | iddistribuidor | int | Id do distribuidor no Inpart |
| 13 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| ua | codigo | cnpj | razaosocial | nmeclasseprimaria | nmeclassesecundaria | iddistribuidor |
|---|---|---|---|---|---|---|
| RN | 18017550 | 05472000000108 | ENDO MEDICAL NORDESTE COMERCIAL LTDA | FORNECEDORES DIVERSOS | FORNECEDOR DE OPME | 4585 |
| RN | 18017576 | 54756242000139 | HANDLE COMERCIO DE EQUIPAMENTOS MEDICOS S.A. | FORNECEDORES DIVERSOS | FORNECEDOR DE OPME | 43 |

## Observações

- Sem coluna de data de atualização na amostra — não usar para séries temporais.
- `codigo` liga ao `nrocontratado` das tabelas GEAP do bronze/prata.
- `emailfat` pode vir com texto "NULL" (string).

## Consultas de referência

```sql
-- Distribuidores OPME por UF
SELECT ua, codigo, razaosocial, nmeclassesecundaria, iddistribuidor
FROM bronze.inpart_vw_geap_distribuidor_geap
WHERE nmeclassesecundaria LIKE '%OPME%'
ORDER BY ua;
```
