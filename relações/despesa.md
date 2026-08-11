# Relações — Despesa e Pagamento

Como as tabelas de despesa assistencial, faturamento, glosa e pagamento se
conectam entre si e com cadastro/dimensões.

## Tabelas cobertas

`faturamento_consolidado`, `faturamento_eventos`, `faturamento_opme_ppe`,
`faturamento_opme_sisgeap`, `guia`, `guia_prestador`, `item`, `despesa_item`,
`contas`, `pagamento`, `remessa`, `remessa_inpart`, `report107_quitados`,
`report107_todas_contas`, `report108_controle_gerencial_eventos_liquidar`,
`report108_todas_contas`, `viw_rpt_report002`.

## Fluxo do documento (hierarquia)

```
remessa (lote do prestador)
  └─ guia / contas (documento, nível GSP)
       └─ item / despesa_item (nível procedimento)
            └─ pagamento (nível item pago)
```

## Junções entre despesa (fato ↔ fato)

| De | Para | Chave | Observações |
|---|---|---|---|
| `guia` | `item` | `nrogsp` + `nrofolha` | `guia.nrogsp` é decimal(38,0) e `item.nrogsp` é double → `CAST(... AS BIGINT)`; `item` tem `num_guia` também |
| `guia` | `faturamento_consolidado` | `nrogsp` | cast para bigint |
| `guia` | `faturamento_eventos` | `nrogsp` + `nrofolha` + `nroitem` | eventos por item |
| `item` | `faturamento_consolidado` | `nrogsp` + `nrofolha` + `cod_procedimento` | validar correspondência de itens |
| `guia` | `guia_prestador` | `nrogsp` + `nrocontratado` | `guia_prestador` é a reconciliação SISGEAP × TMS |
| `guia` | `pagamento` | `num_guia` → `numero_guia_geap` (ou `numerododocumento`) | validar qual campo representa a GSP |
| `guia` | `remessa` | `nro_remessa_prestador` | caveat: `remessarecsigeap` ↔ `nro_remessa_prestador` casa só ~7% (4,5M/61,6M guias) — preferir joins por `nrogsp` |
| `item` | `remessa` | `nro_remessa_prestador` | |
| `faturamento_consolidado` | `pagamento` | `nrogsp` → `numero_documento` + `nroitem` | |
| `pagamento` | `report107_todas_contas` | `numero_documento` → `numerododocumento` | relatório 107 por evento |
| `report107_quitados` | `report107_todas_contas` | `nrogsp` → `numerododocumento` | quitadas ⊆ todas |
| `report107_todas_contas` | `guia` | `numerododocumento` → `nrogsp` | |
| `report108_controle_gerencial_eventos_liquidar` | `report108_todas_contas` | `"numero do documento"` | evento a liquidar vs. todas |
| `report108_todas_contas` | `report107_todas_contas` | `"numero do documento"` → `numerododocumento` + `ano`/`mes` | |
| `viw_rpt_report002` | `guia` | `nrogsp` | view de pagamento/OL |
| `viw_rpt_report002` | `pagamento` | `nrogsp` → `numero_documento` | |
| `faturamento_opme_ppe` | `faturamento_consolidado` | `nrogsp` + `nroitem` | subconjunto OPME (mesma estrutura) |
| `faturamento_opme_sisgeap` | `guia` | `nrosenhaautorizacao` ↔ `guia.autorizacao` | leilão por autorização (144.329 pares; 0 via `nrosenhaautorizacaomae`) |
| `remessa_inpart` | `opme_pedido` | `senhaconvenio` (fonte Inpart) | ver `autorizacao_opme.md` |
| `contas` | `guia`/`faturamento` | chaves de conta (validar no doc `contas.md`) | contas médicas com glosas |

## Junções com cadastro/dimensões

| De | Para | Chave | Observação |
|---|---|---|---|
| `faturamento_consolidado` | `beneficiario` | `idcliente` (ou `nroinscricao`+`seqcliente`) | |
| `guia` | `beneficiario` | `idcliente` | |
| `item` | `beneficiario` | `idcliente` / `num_associado` | |
| `pagamento` | `beneficiario` | `numero_beneficiario` → carteira (`num_associado`) | validar máscara |
| `despesa_item` | `beneficiario` | `nroinscricao` + `seqcliente` | |
| `guia` | `prestador` | `cod_prestador` → `cod_prestador` (ou `geap_nrocontratado`) | |
| `faturamento_consolidado` | `prestador` | `nrocontratado` → `geap_nrocontratado` | |
| `remessa` | `prestador` | `cod_prestador` | |
| `report108_*` | `prestador` | `"numero do prestador"` → `geap_nrocontratado` | |
| `viw_rpt_report002` | `prestador` | `nrocontratado` → `geap_nrocontratado` | |
| `faturamento_consolidado` | `dim_servico` | `nroservico` | |
| `item` | `dim_servico` | `cod_procedimento` | |
| `despesa_item` | `dim_servico` | `cod_procedimento` | |
| `pagamento` | `dim_servico` | `numero_servico` | |
| `faturamento_consolidado` | `dim_plano` | `nroplano` | |
| `guia` | `dim_plano` | `cod_plano` | |
| `faturamento_consolidado` | `dim_conveniada` | `nroconveniada` | |
| `guia` | `dim_conveniada` | `nroconveniada` (via `sglconveniada`) | |
| `faturamento_consolidado` | `dim_geografica` | `nroua` | |
| `guia` | `dim_geografica` | `nroua` | |
| `faturamento_consolidado` | `dim_calendario` | `competencia`/`anomes` → `data`/`ano_mes` | |

## Exemplos

```sql
-- Sinistralidade: despesa paga (guia quitada) por beneficiário com cadastro
SELECT g.idcliente, b.nmecliente, b.desvinculo,
       SUM(g.vlrcalculado) AS despesa_paga
FROM prata.guia g
LEFT JOIN prata.beneficiario b ON b.nroinscricao || '-' || b.seqcliente = g.idcliente
WHERE g.etapa = 'GUIA QUITADA'
  AND g.dt_quitada >= TIMESTAMP '2026-01-01'
GROUP BY g.idcliente, b.nmecliente, b.desvinculo
ORDER BY despesa_paga DESC
LIMIT 20;

-- Glosa de remessa vs. guias (validação)
SELECT r.nro_remessa_prestador, r.nome_prestador,
       r.vlrinformado, r.vlrglosa, r.vlraprovado,
       SUM(g.vlrglosa) AS glosa_guias
FROM prata.remessa r
LEFT JOIN prata.guia g
       ON g.nro_remessa_prestador = r.nro_remessa_prestador
      AND g.etapa = 'GUIA QUITADA'
WHERE r.ind_etapa_atual = 'S'
GROUP BY r.nro_remessa_prestador, r.nome_prestador, r.vlrinformado, r.vlrglosa, r.vlraprovado
HAVING ABS(r.vlrglosa - SUM(g.vlrglosa)) > 0.01
LIMIT 20;
```
