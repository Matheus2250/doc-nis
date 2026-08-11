# beneficiarios_iron

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Base de beneficiários por competência, preparada para integração/enriquecimento
no sistema IRON: traz matrícula unificada, dados básicos, situação na GEAP,
enquadramento de categoria e validação de status (Ativo/Cancelado) por mês.
É um extrato mensal (uma linha por competência × beneficiário).

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | competencia | string | Competência no formato AAAAMM (coluna 1, não retornada pelo DESCRIBE) |
| 2 | matricula | string | Matrícula unificada do beneficiário composta por NroInscricao-SeqCliente |
| 3 | nmecliente | string | Nome completo do beneficiário |
| 4 | sglsexo | string | Sigla do sexo do beneficiário (M/F) |
| 5 | idadeatual | bigint | Idade atual do beneficiário |
| 6 | sitgeap | string | Situação cadastral do beneficiário na GEAP |
| 7 | dtacancelamento | timestamp | Data de cancelamento do beneficiário (quando houver) |
| 8 | enquadramento | string | Classificação da categoria de enquadramento IRON (A, B, C, D, E) |
| 9 | statusvalidacao | string | Status validado: 'Cancelado' (se cancelado há 2 meses ou mais da competência) ou 'Ativo' |
| 10 | dtcompetencia | date | Data convertida do primeiro dia do mês da competência (formato YYYY-MM-DD) |

## Amostra de dados (2 linhas)

| competencia | matricula | nmecliente | sglsexo | idadeatual | sitgeap | enquadramento | statusvalidacao | dtcompetencia |
|---|---|---|---|---|---|---|---|---|
| 202604 | 1357688-0 | LUCIANO LOPES DE QUEIROZ | M | 45 | A | A | Ativo | 2026-04-01 |
| 202603 | 1415083-2 | DAISE PLACIDO XAVIER | F | 3 | A | B | Ativo | 2026-03-01 |

## Observações

- `matricula` = `nroinscricao` + '-' + `seqcliente` (ex.: `1357688-0`).
- `dtcompetencia` é a versão date de `competencia` (primeiro dia do mês).
- `statusvalidacao` difere de `sitgeap`: marca como 'Cancelado' beneficiários
  cancelados há 2+ meses da competência — usar `statusvalidacao` para validar
  elegibilidade mensal.
- `dtacancelamento` pode vir preenchida mesmo com `statusvalidacao = Ativo`
  (cancelamento futuro/previsto, ex.: fim de dependência).

## Consultas de referência

```sql
-- Beneficiários elegíveis por competência e enquadramento
SELECT competencia, enquadramento, COUNT(*) AS qtd
FROM prata.beneficiarios_iron
WHERE statusvalidacao = 'Ativo'
GROUP BY competencia, enquadramento
ORDER BY competencia, enquadramento;

-- Série histórica da base por competência
SELECT dtcompetencia, COUNT(*) AS total
FROM prata.beneficiarios_iron
GROUP BY dtcompetencia
ORDER BY dtcompetencia;
```
