# Relações — Autorização e OPME

Como as tabelas de autorização (pedidos), SLA e OPME se conectam entre si, com
o faturamento/guia e com o cadastro.

## Tabelas cobertas

`autorizacao`, `pedido_datas`, `ts_v1_autorizacao`, `ts_v1_autorizacao_base_sla`,
`ts_v1_autorizacao_itens`, `opme`, `opme_pedido`, `remessa_inpart`,
`faturamento_opme_sisgeap`, `faturamento_opme_ppe`.

## Junções entre autorização

| De | Para | Chave | Observações |
|---|---|---|---|
| `ts_v1_autorizacao` | `ts_v1_autorizacao_itens` | `num_pedido` + `num_seq_pedido` | 1 pedido → N itens |
| `ts_v1_autorizacao` | `ts_v1_autorizacao_base_sla` | `num_pedido` + `num_seq_pedido` | base SLA pode ter duplicatas — deduplicar |
| `ts_v1_autorizacao` | `pedido_datas` | `num_pedido` | `pedido_datas` também tem `num_seq_pedido` |
| `pedido_datas` | `ts_v1_autorizacao_base_sla` | `num_pedido` + `num_seq_pedido` | SLA calculado em ambos |
| `autorizacao` | `ts_v1_autorizacao` | `numero_autorizacao` ↔ `num_pedido` | 74% das linhas casam (118,5M/159,5M); `autorizacao` é nível item/sequência; `ts_v1` nível pedido |
| `autorizacao` | `faturamento_consolidado` | `numero_autorizacao` ↔ `nrosenhaautorizacao` | senha = autorização |
| `autorizacao` | `guia` | `numero_autorizacao` ↔ `autorizacao`/`nrosenhaautorizacaomae` | |

## Junções entre OPME

| De | Para | Chave | Observações |
|---|---|---|---|
| `opme` | `opme_pedido` | `senhaconvenio` (+ `nrocartao`, `nroservico`) | `opme` = cotação; `opme_pedido` = pedido |
| `opme` | `remessa_inpart` | `senhaconvenio` | contas do Inpart por autorização |
| `opme_pedido` | `remessa_inpart` | `senhaconvenio` + `fonte = 'Inpart'` | |
| `faturamento_opme_sisgeap` | `autorizacao` | `nrosenhaautorizacao` ↔ `numero_autorizacao` | leilão → autorização (53%; ambos 11 dígitos) |
| `autorizacao` | `remessa_inpart` | `numero_autorizacao` ↔ `num_autorizacao` | 64.587 pares / 3.810 remessas |
| `remessa_inpart` | `opme`/`opme_pedido` | `senhaconvenio` | ponte leilão → cotação/pedido |
| `faturamento_opme_sisgeap` | `opme` | `nrocartao` | fraco (fan-out, cartão não é único) — preferir cadeia acima |
| `faturamento_opme_ppe` | `faturamento_consolidado` | `nrogsp` + `nroitem` | mesma estrutura (PPE) |
| `faturamento_opme_ppe` | `guia`/`item` | `nrosenhaautorizacao` | senha da autorização |

## Junções com cadastro/dimensões

| De | Para | Chave | Observação |
|---|---|---|---|
| `ts_v1_autorizacao` | `beneficiario` | `num_associado` → carteira (`num_associado`) | |
| `ts_v1_autorizacao` | `prestador` | `cod_prestador` | |
| `ts_v1_autorizacao_itens` | `dim_servico` | `item_medico` → `nroservico` | |
| `autorizacao` | `beneficiario` | `numero_beneficiario` → carteira | decimal — normalizar |
| `autorizacao` | `prestador` | `numero_prestador` | string |
| `autorizacao` | `dim_servico` | `numero_servico` → `nroservico` | |
| `opme` / `opme_pedido` | `beneficiario` | `nrocartao` → carteira | bigint |
| `opme` / `opme_pedido` | `dim_plano` | `nmeplano` (nome) | sem `nroplano` direto — validar |
| `opme` / `opme_pedido` | `prestador` | `nrocontratado` → `geap_nrocontratado` | |
| `faturamento_opme_sisgeap` | `beneficiario` | `nrocartao` | |
| `remessa_inpart` | `prestador` | `cod_prestador` | |

## Exemplos

```sql
-- Volume e TMA de autorização por grupo de tratamento
SELECT t.nom_grupo_tratamento,
       COUNT(*) AS pedidos,
       ROUND(AVG(s.duracao_analise_autorizacao) / 3600.0, 2) AS tma_horas
FROM prata.ts_v1_autorizacao t
LEFT JOIN prata.ts_v1_autorizacao_base_sla s
       ON s.num_pedido = t.num_pedido AND s.num_seq_pedido = t.num_seq_pedido
WHERE t.data_soliticao_seq >= TIMESTAMP '2026-01-01'
GROUP BY t.nom_grupo_tratamento
ORDER BY pedidos DESC;

-- OPME autorizada x valor pago via leilão, pela cadeia autorização → remessa → cotação
SELECT o.senhaconvenio, o.desproduto, o.vlrlancetotal AS autorizado,
       l.vlrlancetotal AS pago_leilao
FROM prata.opme o
JOIN prata.remessa_inpart r
  ON r.senhaconvenio = o.senhaconvenio
JOIN prata.autorizacao a
  ON a.numero_autorizacao = r.num_autorizacao
JOIN prata.faturamento_opme_sisgeap l
  ON CAST(l.nrosenhaautorizacao AS VARCHAR) = CAST(a.numero_autorizacao AS VARCHAR)
WHERE o.situacao = 'Compra Autorizada'
LIMIT 20;
```
