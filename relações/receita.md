# Relações — Receita e Arrecadação

Como as tabelas de receita/cobrança se conectam entre si e com cadastro/dimensões.

## Tabelas cobertas

`arrecadacao_ficha_financeira_cliente`, `arrecadacao_historico_calculo_cliente`,
`receita_historico_calculo`, `desempenho_carteira`,
`desempenho_carteira_snapshot`, `tb_custeio_planos_geap`,
`potencial_conveniadas`, `faixa_etaria`, `faixa_etaria_snapshot`.

## Junções entre receita

| De | Para | Chave | Observações |
|---|---|---|---|
| `receita_historico_calculo` | `tb_custeio_planos_geap` | `nroconveniada` + `nroplano` + `desfxaidade` + `nrovldcusteio` | conferir a mensalidade da tabela de custeio contra o `vlrplano` calculado |
| `receita_historico_calculo` | `faixa_etaria` | `idade` → `nroidade` (ou `desfxaidade`) | validar faixa ANS/GEAP |
| `receita_historico_calculo` | `arrecadacao_historico_calculo_cliente` | `nroinscricao` (+ `competencia`) | um é por beneficiário; o outro por cliente |
| `receita_historico_calculo` | `arrecadacao_ficha_financeira_cliente` | `nroinscricao` + `competencia` | cobrado vs. arrecadado |
| `arrecadacao_historico_calculo_cliente` | `arrecadacao_ficha_financeira_cliente` | `nroinscricao` + `competencia` | |
| `desempenho_carteira` | `desempenho_carteira_snapshot` | `nroinscricao` + `seqcliente` + `competencia` | com `data_snapshot` do mês |
| `desempenho_carteira` | `receita_historico_calculo` | `nroinscricao` + `seqcliente` + `competencia` | conferir receita (contrib+percapita+participação) |
| `desempenho_carteira` | `faixa_etaria` | `idade` → `nroidade` | |
| `potencial_conveniadas` | `dim_conveniada` | `id_conveniada` → `nroconveniada` | nome do convênio |

## Junções com cadastro/dimensões

| De | Para | Chave | Observação |
|---|---|---|---|
| `receita_historico_calculo` | `beneficiario` | `nroinscricao` + `seqcliente` | nome, situação, vínculo |
| `receita_historico_calculo` | `dim_plano` | `nroplano` | |
| `receita_historico_calculo` | `dim_conveniada` | `nroconveniada` | |
| `receita_historico_calculo` | `dim_geografica` | `nrouaproprietario` → `nroua` | UA proprietária |
| `desempenho_carteira` | `beneficiario` | `nroinscricao` + `seqcliente` | |
| `desempenho_carteira` | `dim_plano` | `nroplano` | |
| `desempenho_carteira` | `dim_conveniada` | `nroconveniada` | |
| `arrecadacao_*` | `beneficiario` | `nroinscricao` (+`seqcliente`) | |
| `tb_custeio_planos_geap` | `dim_plano` | `nroplano` | |
| `tb_custeio_planos_geap` | `dim_conveniada` | `nroconveniada` | |

## Exemplos

```sql
-- Sinistralidade por faixa etária (receita vs. despesa) na mesma base
SELECT f.desfxaidade,
       SUM(f.total_contrib_paga) AS receita,
       SUM(f.total_despesas_avisada) AS despesa,
       ROUND(SUM(f.total_despesas_avisada) / NULLIF(SUM(f.total_contrib_paga),0) * 100, 2) AS sinistralidade
FROM prata.desempenho_carteira f
WHERE f.competencia >= DATE '2026-01-01'
GROUP BY f.desfxaidade
ORDER BY sinistralidade DESC;

-- Conferir mensalidade calculada vs. tabela de custeio
SELECT r.nroinscricao, r.competencia, r.desplano, r.vlrplano AS calculado,
       c.vlrplano AS tabela_custeio
FROM prata.receita_historico_calculo r
LEFT JOIN prata.tb_custeio_planos_geap c
       ON c.nroconveniada = r.nroconveniada
      AND c.nroplano = r.nroplano
      AND c.desfxaidade = r.desfxaidade
      AND c.nrovldcusteio = r.nrovldcusteio
      AND r.competencia BETWEEN c.dtainivalidade AND COALESCE(c.dtafimvalidade, DATE '2999-12-31')
WHERE r.competencia = DATE '2026-06-01'
  AND ABS(r.vlrplano - c.vlrplano) > 0.01
LIMIT 20;
```
