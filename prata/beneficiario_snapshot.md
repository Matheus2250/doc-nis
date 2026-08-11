# beneficiario_snapshot

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Snapshot (fotografia mensal) do cadastro de beneficiários. Espelha as colunas da
tabela `beneficiario`, acrescentando a coluna de partição temporal `data_snapshot`
e campos auxiliares de motivo de exclusão. Serve para análises históricas do
cadastro em um determinado mês (ex.: população vigente na competência).

## Chaves e identificadores

- `cod_ts` (double): chave TopSaúde (coluna 1, não retornada pelo DESCRIBE)
- `num_associado` (string): número da carteira (16 dígitos)
- `nroinscricao` (int) + `seqcliente` (int): chave legada (família + sequencial)
- `data_snapshot` (varchar): **coluna de partição** — competência do snapshot (ex.: 2026-06-01)

## Estrutura (colunas)

A tabela replica praticamente todas as colunas da tabela `beneficiario`
(mesmos nomes, tipos e significados — ver `beneficiario.md` para a descrição
detalhada de cada uma), com as seguintes diferenças:

### Colunas exclusivas do snapshot
| Coluna | Tipo | Descrição |
|---|---|---|
| data_snapshot | varchar | Competência do snapshot (coluna de partição; filtrar sempre) |
| staendtitular | string | Status do endereço do titular |
| cod_motivo_exclusao | double | Código do motivo de exclusão |
| txt_motivo_exclusao | string | Texto do motivo de exclusão |
| cod_motivo_exclusao_tit | double | Código do motivo de exclusão do titular |
| txt_motivo_exclusao_tit | string | Texto do motivo de exclusão do titular |

### Observações sobre campos espelhados
- Todos os campos do `beneficiario` presentes aqui têm o mesmo significado
  (dados pessoais, plano, vínculo, situação, conveniada, endereço, titular).
- O snapshot traz apenas uma visão (o cadastro como estava na data do snapshot) —
  não é a série completa de alterações cadastrais.

## Amostra de dados (2 linhas)

| data_snapshot | cod_ts | num_associado | nmecliente | tipobeneficiario | desvinculo | nmeplano | situacao | nmeconveniada | ufresidencia |
|---|---|---|---|---|---|---|---|---|---|
| 2026-06-01 | 797492.0 | 202006989850037 | CLAUDIO LAURENTINO DOS SANTOS | AGREGADO | CUNHADO(A) | GEAP FAMÍLIA | E | MINISTÉRIO DA SAÚDE | PE |
| 2026-06-01 | 620896.0 | 901013577250132 | MARIA LUISA DE SOUSA PAVAO | DEPENDENTE | FILHO(A) | GEAP SAÚDE II | A | IFMA | MA |

## Observações

- **Sempre filtrar por `data_snapshot`** — consultas sem filtro de partição são
  caras (varrem todos os meses).
- `situacao`: 'A' = Ativo, 'E' = Encerrado (validar dicionário completo antes de usar).
- Erro `Access to the specified S3 resource is denied` ao executar `DESCRIBE`
  nesta tabela (provável restrição de permissão no metadata); o `SELECT` funciona.
  A estrutura foi validada via `information_schema`.
- A amostra mostra o snapshot de 2026-06-01.

## Consultas de referência

```sql
-- População ativa na competência
SELECT nmeplano, ufresidencia, COUNT(*) AS beneficiarios
FROM prata.beneficiario_snapshot
WHERE data_snapshot = DATE '2026-06-01'
  AND situacao = 'A'
GROUP BY nmeplano, ufresidencia;

-- Comparação mês a mês (variação de carteira)
SELECT data_snapshot, COUNT(*) AS total
FROM prata.beneficiario_snapshot
WHERE situacao = 'A'
GROUP BY data_snapshot
ORDER BY data_snapshot;
```
