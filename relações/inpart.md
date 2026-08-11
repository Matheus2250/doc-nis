# Relações — Inpart Saúde (domínio `inpart` do bronze)

Como as 19 views `inpart_vw_geap_*` se conectam entre si e com o cadastro
GEAP (prata/bronze). Junções validadas com consultas no Athena em 2026-08.

## Tabelas cobertas

`inpart_vw_geap_cotacao`, `inpart_vw_geap_cotacao_distribuidor`,
`inpart_vw_geap_cotacao_item`, `inpart_vw_geap_cotacao_item_preco_medio`,
`inpart_vw_geap_cotacao_historico`, `inpart_vw_geap_pedido`,
`inpart_vw_geap_pedido_item`, `inpart_vw_geap_pedido_historico`,
`inpart_vw_geap_integracao_exportacao`, `inpart_vw_geap_integracao_exportacao_log`,
`inpart_vw_geap_hospital`, `inpart_vw_geap_medico`, `inpart_vw_geap_fabricante`,
`inpart_vw_geap_item`, `inpart_vw_geap_distribuidor`,
`inpart_vw_geap_distribuidor_geap`, `inpart_vw_geap_codigo_fornecedor_uf`,
`inpart_vw_geap_convenio`, `inpart_vw_geap_usuario`.

## Chaves-síntese

- `chavecotacao` = `numerocotacao-idcliente-idconvenio` (ex.: `44236-49550-2262`).
- `chavepedido` = `nro pedido-idcliente-idconvenio` (ex.: `19-50732-2262`).
- `idconvenio` = `idseguradora` = 2262 (GEAP Autogestão).
- `idcliente` = hospital Inpart ↔ `cdexterno` = `nrocontratado` GEAP.
- `cdprodutoinpart` (12 dígitos) = produto OPME Inpart — **vazio em 99,96% de
  `cotacao_item`** (só 140/352.090 preenchidos); juntar com `item` pela chave
  `idfabricante` + `cdprodutofabricante` (em `pedido_item` o `cdprodutoinpart`
  está 100% preenchido).

## Junções internas

| De | Para | Chave | Observações |
|---|---|---|---|
| `cotacao` | `cotacao_distribuidor` | `chavecotacao` | 1 cotação → N distribuidores participantes |
| `cotacao` | `cotacao_item` | `chavecotacao` + `iddistribuidor` | 1 cotação → N itens; validado: 352.090 itens em 41.957 cotações (~8,4/cotação) |
| `cotacao_item` | `cotacao_item_preco_medio` | `chavecotacao` + `iddistribuidor` + `idfabricante` (+ `cdprodutofabricante`) | mesmas chaves; a de preço médio é superset (acrescenta referências de preço) |
| `cotacao_item` | `item` | `idfabricante` + `cdprodutofabricante` | catálogo (2.605.937 pares); `cdprodutoinpart`+`iddistribuidor` só casa ~160 itens (chave quase vazia) |
| `cotacao_item` | `fabricante` | `idfabricante` | |
| `cotacao` | `pedido` | `chavecotacao` | validado: 100% dos pedidos (30.950/30.950) têm cotação; 1 cotação → N pedidos (29.662 cotações distintas para 30.948 pedidos) |
| `pedido` | `pedido_item` | `chavepedido` (+ `cdprodutoinpart`) | 1 pedido → N itens |
| `pedido_item` | `item` | `cdprodutoinpart` + `iddistribuidor` | catálogo |
| `pedido` | `pedido_historico` | `chavepedido` | auditoria, múltiplas linhas por pedido |
| `cotacao` | `cotacao_historico` | `idcotacao` (= `numerocotacao`) + `idcliente` + `idseguradora` (= `idconvenio`) | validado: 4.894.850/4.894.870 eventos ligam (99,9996%); NÃO usar `chavecotacao` (não existe nessa tabela) |
| `pedido` | `integracao_exportacao` | `idcotacao` + `idcliente` + `idseguradora` (composta) | exportação via webservice GEAP; **não há `chavepedido` na exportação**; validado: 42.286 pedidos ↔ 39.644 exportações (108%) |
| `integracao_exportacao` | `integracao_exportacao_log` | `idintegracaoexportacao` | 1 exportação → N logs (tentativas/erros) |
| `cotacao_distribuidor` | `distribuidor` | `iddistribuidor` | `iddistribuidor = 0` = "Distribuidor Inpart" genérico |
| `pedido_item` | `distribuidor` | `iddistribuidor` | 100% (99.715/99.715 itens); **`pedido` não tem `iddistribuidor`** |
| `pedido` | `codigo_fornecedor_uf` | `cdexternofornecedor` (+ `iddistribuidor`) | código externo do fornecedor por UF |
| `cotacao` | `hospital` | `idcliente` | deduplicar hospital antes (ver cuidados) |
| `cotacao_historico` | `hospital` | `idhospital` ↔ `idcliente` | |
| `cotacao` | `medico` | `idmedico` | deduplicar médico antes |
| `cotacao_historico` | `usuario` | `idusuario` | usuário que executou a ação |
| `cotacao` / `pedido` | `convenio` | `idconvenio` / `idseguradora` | 2262 = GEAP |
| `distribuidor` | `distribuidor_geap` | `iddistribuidor` | `distribuidor_geap.codigo` = código GEAP do distribuidor (nrocontratado) |

## Pontes com o GEAP (tabelas bronze/prata)

| De (inpart) | Para (GEAP) | Chave | Observação |
|---|---|---|---|
| `hospital.cdexterno` | `nrocontratado` (prata `prestador`, `guia_prestador`, `despesa_item`...) | string de dígitos | ponta principal hospital ↔ contratado |
| `distribuidor_geap.codigo` | `nrocontratado` | string | distribuidor sob código GEAP |
| `cotacao.codigoassociado` | carteira (`num_associado`/`nrocartao`) | validar dígitos | beneficiário associado à cotação |
| `cotacao.senhaconvenio` | `opme.senhaconvenio` / `remessa_inpart.senhaconvenio` | formato `NNN-N` | autorização GEAP; cadeia validada: `remessa_inpart.num_autorizacao` → `autorizacao.numero_autorizacao` → `sisgeap.nrosenhaautorizacao` (leilão); `opme.chavecotacao` → `cotacao` casa 14% das chaves |
| `pedido.numeroguia` | `guia` (`num_guia`/`nrogsp`) | validar formato | guia vinculada |
| `cotacao.idmedico` | `geap_pr01_profissional.nroprofissional` | **hipótese** (formato numérico compatível) | validar antes de usar |
| `integracao_exportacao` | faturamento OPME (`faturamento_opme_ppe`...) | via `cotacao.senhaconvenio` (cadeia do item 5) | exportação "MateriaisUtilizados" pós-cirurgia |

## Cuidados com JOINs

1. **`chavecotacao` é montada** (`numerocotacao-idcliente-idconvenio`) — só
   funciona entre tabelas inpart que a exportam. `cotacao_historico` e
   `integracao_exportacao` **não** têm essa chave: use as chaves compostas
   indicadas acima.
2. **1 cotação → N pedidos**: `chavecotacao` não é única em `pedido`
   (validado: 29.662 cotações ↔ 30.948 pedidos). Agregue por `chavecotacao`
   ou por pedido conforme a análise.
3. **22,6% das cotações não têm item** (12.261 de 54.217) — preferir
   `LEFT JOIN` saindo de `cotacao`; itens só existem para cotações com
   distribuidores participantes.
4. **`hospital` está ~40x duplicado** (54.215 linhas / 1.371 `idcliente` /
   1.360 `cdexterno`) — deduplicar com `ROW_NUMBER()` por `idcliente`
   (ou `cdexterno`) ordenando por `dataultimaalteracao DESC`, senão os joins
   inflam contagens.
5. **`medico` também duplica** — idem por `idmedico`.
6. **`integracao_exportacao` não tem `chavepedido`** — juntar com `pedido` pela
   chave composta `idcotacao` + `idcliente` + `idseguradora` (valores únicos por
   exportação; validado: 42.286/39.644 pares). `idcotacao`/`idcliente`/
   `idseguradora` aparecem = 1 na amostra, mas a composta casa — preferir
   sempre a chave composta e `idintegracaoexportacao`.
7. **`cotacao_historico.idcotacaoitem`** é id interno Inpart, sem
   correspondente nas views exportadas (`cotacao_item` não tem essa coluna) —
   não tentar juntar por item.
8. **`strenviado`** (log de exportação) carrega XML SOAP completo — evitar
   `SELECT *` em massa nessa tabela.
9. **Valores simbólicos**: `valorinteiro`/`vlprecotabela` = `0.01` indicam
   preço não tabelado/negociado.
10. **Datas** em dois formatos (ISO `T` e `YYYY-MM-DD HH:MM:SS.mmm`) —
    normalizar com `date_parse` antes de comparações.

## Exemplos

```sql
-- Fluxo completo: cotação → distribuidor → item → pedido → item do pedido
SELECT c.chavecotacao, c.numerocotacao,
       d.fornecedor AS distribuidor,
       ci.cdprodutoinpart, ci.valorinteiro AS valor_cotacao,
       p.chavepedido, pi.valornegociado AS valor_pedido
FROM bronze.inpart_vw_geap_cotacao c
JOIN bronze.inpart_vw_geap_cotacao_distribuidor cd
       ON cd.chavecotacao = c.chavecotacao
LEFT JOIN bronze.inpart_vw_geap_distribuidor d
       ON d.iddistribuidor = cd.iddistribuidor
LEFT JOIN bronze.inpart_vw_geap_cotacao_item ci
       ON ci.chavecotacao = c.chavecotacao
      AND ci.iddistribuidor = cd.iddistribuidor
LEFT JOIN bronze.inpart_vw_geap_pedido p
       ON p.chavecotacao = c.chavecotacao
LEFT JOIN bronze.inpart_vw_geap_pedido_item pi
       ON pi.chavepedido = p.chavepedido
      AND pi.cdprodutoinpart = ci.cdprodutoinpart
LIMIT 20;

-- Cotações sem pedido gerado
SELECT COUNT(*) AS cotacoes_sem_pedido
FROM bronze.inpart_vw_geap_cotacao c
LEFT JOIN bronze.inpart_vw_geap_pedido p
       ON p.chavecotacao = c.chavecotacao
WHERE p.chavepedido IS NULL;

-- Hospital deduplicado (evita fan-out nos joins)
SELECT idcliente, nome, uf, tipohospital, cnpj, cdexterno
FROM (
  SELECT idcliente, nome, uf, tipohospital, cnpj, cdexterno,
         ROW_NUMBER() OVER (
           PARTITION BY idcliente ORDER BY dataultimaalteracao DESC
         ) AS rn
  FROM bronze.inpart_vw_geap_hospital
) h
WHERE rn = 1;
```
