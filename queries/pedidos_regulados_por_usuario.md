# Query: Pedidos Regulados por Usuário

> Arquivo: `queries\Query's\Pedidos regulados por usuário.txt`
> Uso: listar os itens de pedidos de autorização (regulação TMS) em que um
> usuário específico foi o último a alterar, com situação do pedido e do item,
> dados do beneficiário, datas do fluxo e valor negociado — auditoria de
> produtividade por regulador.

---

## 1. Objetivo

- Extrai os itens de pedidos (`ts_autorizacao_item`) cujo usuário de alteração
  (`usuario_altera`, com fallback para o 1º item do pedido) seja o regulador
  `'G.STELA.CARVALHO'`, a partir de 2025.
- Junta situação do pedido, situação do item, liberação, datas (solicitação,
  autorização, liberação, internação, realização) e valor negociado.
- Permite responder: "quais pedidos o usuário X regulou/alimentou e qual o
  desfecho (autorizado, negado, quantidade liberada)?".

## 2. Fluxo geral (CTEs)

```
ts_autorizacao (Aut)
├─ INNER JOIN ts_autorizacao_item (Aut_Item) ON num_pedido
├─ LEFT JOIN ts_autorizacao_grupo_ocorrencia (c) ON num_pedido  ← fonte provável de UF
├─ LEFT JOIN ts_autorizacao_situacao (Sit) ON cod_situacao
├─ LEFT JOIN (ts_autorizacao_liberacao → MAX(dt_liberacao) por pedido/seq) Aut_Lib
├─ LEFT JOIN (ts_autorizacao_item onde seq_item=1 e seq_pedido=1) Item_2 ← fallback usuário
└─ LEFT JOIN prata.ts_v1_autorizacao (alias "Sit" duplicado) ← não usado
        ↓
SELECT DISTINCT
WHERE UPPER(COALESCE(usuario_altera, Item_2.usuario_altera)) = 'G.STELA.CARVALHO'
AND YEAR(data_inclusao) >= 2025
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `ts_autorizacao` | bronze | Cabeçalho do pedido (solicitante, associado, situação) | — |
| `ts_autorizacao_item` | bronze | Itens do pedido (serviço, qtd, situação, `usuario_altera`, datas) | — |
| `ts_autorizacao_grupo_ocorrencia` | bronze | Ocorrências do pedido (fonte provável de `UF`) | — |
| `ts_autorizacao_situacao` | bronze | Nome da situação do pedido (`nom_situacao`) | — |
| `ts_autorizacao_liberacao` | bronze | Liberações (MAX `dt_liberacao` por pedido/sequência) | — |
| `ts_v1_autorizacao` | prata | Visão de autorização — join com alias conflitante, não usado | — |

## 4. Chaves de junção

- `Aut.num_pedido` = `Aut_Item.num_pedido` (INNER)
- `c.num_pedido` = `Aut.num_pedido` (grupo de ocorrência)
- `Aut.cod_situacao` = `Sit.cod_situacao`
- `Aut_Lib.num_pedido` + `num_seq_pedido` = `Aut.num_pedido` + `Aut_Item.num_seq_pedido`
- `Item_2.num_pedido` = `Aut_Item.num_pedido`

## 5. Detalhamento

- `Nme_Usuario = UPPER(COALESCE(Aut_Item.usuario_altera, Item_2.usuario_altera))`:
  usa o usuário do item; se nulo, o usuário do 1º item do pedido (`Item_2`,
  restrito a `num_seq_item = 1 AND num_seq_pedido = 1`).
- `Aut_Lib` agrega `MAX(dt_liberacao)` por pedido + sequência (subquery com
  `WHERE num_pedido` comentado).
- Situação do item via CASE (`A/C/N/E`); situação do pedido via
  `ts_autorizacao_situacao.nom_situacao`.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `UPPER(COALESCE(Aut_Item.usuario_altera, Item_2.usuario_altera)) = 'G.STELA.CARVALHO'` | WHERE | **hardcoded** — trocar pelo login do usuário da demanda |
| `YEAR(CAST(Aut_Item.data_inclusao AS DATE)) >= 2025` | WHERE | **hardcoded** — período |
| `-- WHERE num_pedido = '6829625'` | subquery `Aut_Lib` | comentado — restringir liberação por pedido |

## 7. Regras de negócio

- Fallback de usuário: item sem `usuario_altera` herda o usuário do 1º item do
  pedido (`Item_2`).
- Situação do item (CASE `Aut_Item.ind_situacao`): 'A' → Autorizado; 'C' →
  Cancelado; 'N' → Negado; 'E' → Em Análise; senão 'Verificar'.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `SitPedido`, `Sit_Item` | Situação do pedido e do item |
| `Nro_Pedido`, `SeqPedido`, `SeqItem` | Pedido e sequências |
| `qtd_solicitada`, `Qtd_Liberada` | Quantidade solicitada e liberada |
| `NroServico`, `NmeServico` | Serviço (código e nome em UPPER) |
| `Nro_Autorizacao` | Número da autorização |
| `Nme_Usuario` | Usuário que alterou (UPPER) |
| `UF` | UF (origem provável: `ts_autorizacao_grupo_ocorrencia`) |
| `Nme_Solicitante`, `nme_associado`, `Nro_Associado`, `Ind_sexo`, `Dta_Nascimento` | Solicitante e beneficiário |
| `Dta_Solicitacao`, `Dta_autorizacao`, `dt_liberacao`, `Dta_internacao`, `Dta_Realizacao` | Datas do fluxo de regulação |
| `Vlr_Negociado` | Valor negociado do item |

## 9. Cuidados e limitações

1. **Alias duplicado `Sit`**: a segunda junção (`prata.ts_v1_autorizacao`
   também aliasada como `Sit`) conflita com `ts_autorizacao_situacao`; não é
   usada em SELECT nem WHERE — código morto que pode até impedir a execução em
   engines que rejeitam alias duplicado.
2. Coluna `UF` sem origem explícita: nenhuma tabela principal do FROM a
   declara; provavelmente vem de `ts_autorizacao_grupo_ocorrencia` (alias `c`),
   que de resto é um join morto.
3. `SELECT DISTINCT` mascara duplicatas reais dos joins (1 pedido × N itens).
4. Filtro de usuário com `UPPER` — comparação case-insensitive.
5. Muitos LEFT JOINs comentados (EXIGENCIA, `cod_usuario_liberacao`, etc.)
   indicam versões anteriores da query; não afetam o resultado.

## 10. Como usar numa demanda

1. Troque `'G.STELA.CARVALHO'` pelo login do usuário a auditar (a comparação é
   com `UPPER`, então use maiúsculas ou mantenha o COALESCE).
2. Ajuste o ano em `YEAR(...) >= 2025`.
3. Leia `Sit_Item`/`Vlr_Negociado`/`Qtd_Liberada` para o desfecho da regulação e
   `Nme_Usuario` para confirmar quem alterou.

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — visão prata de autorizações (usada no join morto)
- `prata\ts_v1_autorizacao_itens.md` — itens de autorização no prata
- `prata\autorizacao.md` — contexto de autorizações
