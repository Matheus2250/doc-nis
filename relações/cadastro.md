# Relações — Cadastros Mestres e Dimensões

Tabelas de referência (cadastro) e dimensões, e como se conectam entre si e com
as tabelas fato.

## Tabelas cobertas

`beneficiario`, `beneficiario_snapshot`, `v1_geap_base_beneficiario`,
`carteira_beneficiario`, `carteira_beneficiario_snapshot`,
`carteira_beneficiario_snapshot_bkp_202607`, `conveniada`, `prestador`,
`dim_calendario`, `dim_conveniada`, `dim_custeio`, `dim_geografica`,
`dim_lotacao`, `dim_plano`, `dim_servico`, `dim_status_documento`,
`dim_sub_tipo_documento`, `dim_tipo_documento`, `dim_vinculo`,
`faixa_etaria`, `faixa_etaria_snapshot`, `cep_logradouro`, `cep_municipio`.

## Junções diretas (cadastro → cadastro)

| De | Para | Chave | Observações |
|---|---|---|---|
| `beneficiario` | `v1_geap_base_beneficiario` | `nroinscricao` + `seqcliente` | `v1` também tem `idcliente` e `num_carteira` |
| `beneficiario` | `beneficiario_snapshot` | `nroinscricao` + `seqcliente` | filtrar `data_snapshot` desejado |
| `beneficiario` | `carteira_beneficiario` | `nroinscricao` + `seqcliente` | carteira é por competência |
| `beneficiario` | `carteira_beneficiario_snapshot` | `nroinscricao` + `seqcliente` + `data_snapshot` | mesmo mês da foto |
| `beneficiario` | `dim_plano` | `nroplano` | considerar vigência do plano |
| `beneficiario` | `dim_vinculo` | `nrovinculo` | vínculo do dependente |
| `beneficiario` | `faixa_etaria` | `idade` → `nroidade` | ou por `desfxaidade` |
| `beneficiario` | `dim_geografica` | `ufresidencia`/`nroua` → `abrua`/`nroua` | UF da UA |
| `beneficiario` | `dim_conveniada` | `nroconveniada` | |
| `conveniada` | `dim_conveniada` | `nroconveniada` | mesmos códigos (ex.: 22=MS, 0=INAMPS) |
| `prestador` | `dim_geografica` | `ua`/`nro_ua` → `abrua`/`nroua` | UA do prestador |
| `cep_municipio` | `cep_logradouro` | `uf`/`cidade` (nomes) | conferir chave exata nos docs |
| `dim_tipo_documento` | `dim_sub_tipo_documento` | agrupamento por classificação | sem chave numérica direta documentada |
| `faixa_etaria` | `faixa_etaria_snapshot` | `nroidade` + `data_snapshot` | |
| `carteira_beneficiario` | `carteira_beneficiario_snapshot` | `nroinscricao` + `seqcliente` + `competencia` | foto do mês |

### Exemplo — beneficiário com plano e vínculo

```sql
SELECT b.nroinscricao, b.nmecliente, b.desvinculo, p.nmeplano, p.sglplano
FROM prata.beneficiario b
LEFT JOIN prata.dim_plano p ON p.nroplano = b.nroplano
LEFT JOIN prata.dim_vinculo v ON v.nrovinculo = b.nrovinculo
WHERE b.situacao = 'ATIVO'
LIMIT 10;
```

## Junções com fato (como as dimensões enriquecem fatos)

| Fato | Dimensão | Chave | Observação |
|---|---|---|---|
| `desempenho_carteira` | `dim_plano` | `nroplano` | |
| `desempenho_carteira` | `dim_conveniada` | `nroconveniada` | |
| `desempenho_carteira` | `faixa_etaria` | `desfxaidade` | mesma nomenclatura de faixa |
| `carteira_beneficiario` | `dim_plano` | `nroplano` | |
| `carteira_beneficiario` | `dim_conveniada` | `nroconveniada` | |
| `faturamento_consolidado` | `dim_plano` | `nroplano` | |
| `faturamento_consolidado` | `dim_conveniada` | `nroconveniada` | |
| `faturamento_consolidado` | `dim_geografica` | `nroua` → `nroua` | UA do beneficiário |
| `faturamento_consolidado` | `dim_servico` | `nroservico` | procedimento |
| `despesa_item` | `dim_servico` | `cod_procedimento` | |
| `guia` | `dim_plano` | `cod_plano` | |
| `guia` | `dim_geografica` | `nroua` → `nroua` | |
| `item` | `dim_servico` | `cod_procedimento` | |
| `pagamento` | `dim_servico` | `numero_servico` | |
| `pagamento` | `dim_plano` | via guia/beneficiário | não tem `nroplano` direto |
| `ts_v1_autorizacao` | `prestador` | `cod_prestador` | |
| `ts_v1_autorizacao` | `dim_servico` | via `ts_v1_autorizacao_itens.item_medico` | |

### Exemplo — enriquecer faturamento com dimensões

```sql
SELECT f.anomes, p.nmeplano, c.nmeconveniada, s.nmegrpsip,
       SUM(f.vlrcalculado) AS despesa
FROM prata.faturamento_consolidado f
LEFT JOIN prata.dim_plano p       ON p.nroplano = f.nroplano
LEFT JOIN prata.dim_conveniada c  ON c.nroconveniada = f.nroconveniada
LEFT JOIN prata.dim_servico s     ON s.nroservico = f.nroservico
WHERE f.year = 2026
GROUP BY f.anomes, p.nmeplano, c.nmeconveniada, s.nmegrpsip
ORDER BY f.anomes, despesa DESC;
```

## Calendário e faixas

- `dim_calendario.data` → qualquer `date`/`timestamp` (competencia, dta*,
  data_snapshot) via `DATE_TRUNC('day', ...)`; `ano_mes` (AAAA-MM) ↔ `anomes`
  (AAAAMM) com `REPLACE`/`date_format`.
- `faixa_etaria.desfxaidade` (ex.: ">= 59") casa com `desempenho_carteira`
  e `receita_historico_calculo`; o `nroidade` casa com `idade`.

```sql
-- Cruzar competência com calendário para marcar dia útil
SELECT c.data, cal.is_dia_util
FROM prata.desempenho_carteira c
LEFT JOIN prata.dim_calendario cal
       ON cal.data = c.competencia
WHERE c.competencia = DATE '2026-06-01'
LIMIT 5;
```
