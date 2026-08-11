# Query: Programas Assistenciais — Nutrição (atendimentos de beneficiários PGC / Internação Domiciliar)

> Arquivo: `queries\Query's\Programas Assistenciais - Nutrição.txt`
> Uso: extrair os atendimentos de **nutrição** (lista de ~3.080 `nroservico`)
> de beneficiários participantes de programas assistenciais (PGC — Programa de
> Gerenciamento de Crônicos — ou Internação Domiciliar) no faturamento.

---

## 1. Objetivo

- O CTE `programas` identifica os beneficiários (`idcliente`) participantes de
  programas assistenciais: **PGC** (34 serviços específicos de
  PGC) ou **Internação Domiciliar** (`nrotpointernacao_reg = 1` e
  `nroregimeinternacao_reg = 3`).
- O SELECT final traz todos os eventos de nutrição (3.079 códigos de serviço)
  desses beneficiários em `faturamento_consolidado`.
- Permite responder: "quanto o plano gastou com nutrição para participantes de
  programas assistenciais?" — por beneficiário, serviço, prestador e UF.

## 2. Fluxo geral (CTEs)

```
CTE programas
├─ SELECT DISTINCT idcliente, 'PGC' FROM faturamento_consolidado
│    WHERE nroservico IN (34 códigos 9789xxxx/9791xxxx/9786xxxx/9788xxxx)
└─ UNION
└─ SELECT DISTINCT idcliente, 'INTERNACAO_DOMICILIAR' FROM faturamento_consolidado
     WHERE nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3
        ▼
faturamento_consolidado f
INNER JOIN programas p ON f.idcliente = p.idcliente
WHERE f.nroservico IN (3.079 códigos)  -- Nutrição
  AND DATE(dtaatendimento) >= DATE '2021-01-01'
  AND vlrcalculado > 0
  AND nroregimeinternacao_reg <> 1
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Eventos de faturamento (item de GSP) — fonte única | — (ver doc) |

## 4. Chaves de junção

- `f.idcliente = p.idcliente` (INNER — só beneficiários de programas)

## 5. Detalhamento

- CTE `programas`: duas consultas `SELECT DISTINCT` com `UNION` (rótulos
  'PGC' e 'INTERNACAO_DOMICILIAR'); sem limite de data.
- SELECT final: projeção de colunas de faturamento + rótulo `programa`.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `nroservico IN (34 códigos 9789…/9791…/9786…/9788…)` | CTE `programas` (PGC) | **hardcoded** — serviços do PGC |
| `nrotpointernacao_reg = 1 AND nroregimeinternacao_reg = 3` | CTE `programas` (Internação Domiciliar) | **hardcoded** |
| `f.nroservico IN (3.079 códigos)` | SELECT final | **hardcoded** — serviços de nutrição (arquivo: linhas 44–3124) |
| `DATE(dtaatendimento) >= DATE '2021-01-01'` | SELECT final | **hardcoded** — recorte temporal |
| `vlrcalculado > 0` | SELECT final | **hardcoded** — só valores positivos |
| `nroregimeinternacao_reg <> 1` | SELECT final | **hardcoded** — exclui internações |

## 7. Regras de negócio

- Um beneficiário em **ambos** os programas gera 2 linhas (uma por `programa`).
- `nroregimeinternacao_reg <> 1` no final evita misturar eventos de internação
  com o recorte ambulatorial/domiciliar da análise de nutrição.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `sk_localizacao` (`nroua`), `ua` | Localização (chave e descrição) |
| `nroinscricao`, `seqcliente`, `sk_beneficiario` (`idcliente`) | Beneficiário |
| `sk_prestador` (`nrocontratado`) | Prestador |
| `sk_servico` (`nroservico`), `nmeservico` | Serviço de nutrição |
| `dtaquitada`, `nrogsp`, `dtaatendimento` | Datas e GSP |
| `vlrcalculado` | Valor calculado |
| `qtdservico` (`qtdinformada`), `qtdpaga` | Quantidades |
| `programa` | 'PGC' ou 'INTERNACAO_DOMICILIAR' |

## 9. Cuidados e limitações

1. **Listas hardcoded gigantes**: 3.079 códigos de nutrição e 34 de PGC — manutenção
   difícil, risco de códigos duplicados dentro da própria lista e leitura do
   arquivo comprometida (a lista ocupa quase todo o arquivo, 3.127 linhas).
2. Sem filtro de competência: varre o histórico completo de
   `faturamento_consolidado`; o `dtaatendimento >= 2021` limita o resultado,
   não o scan.
3. Beneficiário PGC **e** domiciliar aparece 2× (produto do INNER JOIN com 2
   linhas de `programas`) — agregar exige cuidado (contar por `nrogsp` ou
   DEDUPLICAR).
4. `vlrcalculado > 0` corta eventos com glosa total ou estorno (valor zero ou
   negativo).
5. `nroregimeinternacao_reg <> 1` no final anula parte da interseção com o
   critério domiciliar do CTE — revisar se a intenção é excluir internação
   hospitalar apenas.

## 10. Como usar numa demanda

1. Para outro programa: altere o CTE `programas` (serviços ou tipo/regime).
2. Para outra especialidade: troque a lista de `nroservico` do SELECT final.
3. Agregue por `programa`, `nmeservico`/`sk_servico`, `ua` ou
   `sk_beneficiario` (atente ao item 3 dos cuidados para não duplicar).

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte dos eventos de faturamento
- `relações\despesa.md` — junções de faturamento (serviço, prestador, beneficiário)
