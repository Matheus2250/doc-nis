# Query: Identificação de Clientes PGC / Domiciliar (com flag de oncologia)

> Arquivo: `queries\Query's\AWS - PGC - ID.txt`
> Uso: levantar a lista de **clientes** (`idcliente`) que tiveram serviços PGC
> (Programa de Gerenciamento de Crônicos) ou assistência domiciliar desde 2025,
> distinguindo `tipo_domiciliar` (Domiciliar × PGC) e marcando se o cliente tem
> **algum** serviço de subgrupo oncológico no faturamento.

---

## 1. Objetivo

A query resolve duas perguntas:

1. "Quais clientes tiveram pedidos PGC ou domiciliares a partir de 01/01/2025?"
   → CTE `PGC_ID` com `DISTINCT (nrogsp, idcliente, autorizacao)` para 17 serviços;
2. "Esse cliente é PGC ou Domiciliar? E tem algum evento oncológico no faturamento?"

O resultado é uma lista **por cliente** (`idcliente`) com dados demográficos
(idade, sexo, UF) e duas flags: `tipo_domiciliar` (Domiciliar/PGC) e `oncologia`
(SIM/`NULL`). Serve como insumo de cadastro/identificação para campanhas e análises
de crônicos e oncologia.

---

## 2. Fluxo geral (CTEs)

```
prata.faturamento_consolidado
  └─ Filtro: nroservico IN (17 códigos PGC/Domiciliar)
              e dtaatendimento BETWEEN 2025-01-01 AND current_date
        ▼
   PGC_ID (DISTINCT nrogsp, idcliente, autorizacao)
     │   tipo_domiciliar: nroservico ∈ 12 códigos 980120xx/50000xxx → 'Domiciliar'
     │                    senão (5 códigos 9795xxxx) → 'PGC'
     ▼
JOIN prata.faturamento_consolidado F ON P.idcliente = F.idcliente   (TODOS os serviços do cliente)
  ├─ LEFT bronze.geap_vw_beneficiario (nroinscricao+seqcliente) → nome/UF
  └─ LEFT bronze.geap_ps01_servico (F.nroservico) → NroSubGrpSip
        ▼
SELECT DISTINCT: idcliente, demografia, tipo_domiciliar,
                 oncologia = 'Oncologia' se NroSubGrpSip ∈ (3030,3035,8102,8103,8104)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Fato: 1ª passada filtra serviços PGC/Domiciliar; 2ª passada traz todos os serviços do cliente | ~226M |
| `geap_vw_beneficiario` | bronze | Nome e UF do beneficiário (por inscrição/seq) | — |
| `geap_ps01_servico` | bronze | Serviço → `NroSubGrpSip` (base da flag oncologia) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Cliente PGC → faturamento | `PGC_ID.idcliente = F.idcliente` (apenas `idcliente`!) |
| Faturamento → beneficiário | `F.nroinscricao = VW.nroinscricao AND F.seqcliente = VW.seqcliente` |
| Faturamento → serviço | `F.nroservico = PS01.nroservico` |

---

## 5. Detalhamento (CTE a CTE)

### `PGC_ID`
- `SELECT DISTINCT nrogsp, idcliente, autorizacao` de `faturamento_consolidado`.
- Filtro de serviço: `nroservico IN (97950238, 97950246, 97950254, 97950262, 97930172, 98012053, 98012010, 98012029, 98012169, 98012126, 98012134, 98012118, 98012142, 98012150, 98012002, 50000543, 50000551)` (17 códigos).
- `tipo_domiciliar`: `'Domiciliar'` para os 12 códigos `980120xx`/`50000xxx`; `'PGC'` para os 5 códigos `9795xxxx`/`97930172`.
- Recorte temporal: `DATE(F.dtaatendimento) BETWEEN DATE '2025-01-01' AND current_date` (**hardcoded**).

### `SELECT` final
- **`JOIN` por `idcliente` apenas** com o `faturamento_consolidado` — traz **todos os atendimentos do cliente** (qualquer serviço, qualquer data), não só os PGC/Domiciliar.
- `LEFT JOIN geap_vw_beneficiario` para `nmecliente`/`ufresidencia`.
- `LEFT JOIN geap_ps01_servico` em `F.nroservico` (do join amplo) → `NroSubGrpSip`.
- `oncologia = 'Oncologia'` quando `NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)`, senão `NULL`.
- `DISTINCT` no final (o join por `idcliente` multiplica linhas).

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `F.nroservico IN (97950238, 97950246, 97950254, 97950262, 97930172, 98012053, 98012010, 98012029, 98012169, 98012126, 98012134, 98012118, 98012142, 98012150, 98012002, 50000543, 50000551)` | CTE `PGC_ID` | hardcoded — lista de serviços PGC/Domiciliar |
| `DATE(F.dtaatendimento) BETWEEN DATE '2025-01-01' AND current_date` | CTE `PGC_ID` | **hardcoded** — recorte temporal |
| `NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)` | SELECT final | hardcoded — subgrupos oncológicos |

---

## 7. Regras de negócio

- `tipo_domiciliar`: os serviços `98012053, 98012010, 98012029, 98012169, 98012126, 98012134, 98012118, 98012142, 98012150, 98012002, 50000543, 50000551` → **Domiciliar**; os demais da lista (5 códigos `9795xxxx`/`97930172`) → **PGC**.
- **Flag oncologia é do cliente, não do pedido**: como o join final usa só `idcliente`, a flag considera **qualquer serviço oncológico** do cliente no faturamento (mesmo fora do recorte 2025 e fora da lista PGC/Domiciliar).
- Demografia (`faixaetaria`, `idade`, `sglsexo`) vem do fato `F` — pode variar por atendimento; o `DISTINCT` mantém as combinações.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `idcliente` | Chave do cliente |
| `faixaetaria`, `idade`, `sglsexo` | Demografia no fato |
| `nmecliente`, `ufresidencia` | Nome e UF (via `geap_vw_beneficiario`) |
| `tipo_domiciliar` | `Domiciliar` ou `PGC` |
| `oncologia` | `Oncologia` se há subgrupo oncológico; `NULL` caso contrário |

---

## 9. Cuidados e limitações

1. **Join final só por `idcliente`**, sem filtro de data/serviço: varre **todo** o `faturamento_consolidado` do cliente para calcular a flag de oncologia — custo alto e a flag pode vir de atendimento antigo.
2. **Oncologia ≠ oncologia do pedido PGC**: um cliente com consulta oncológica aparece como `Oncologia` mesmo que o serviço PGC/Domiciliar em questão não seja oncológico.
3. **Sem `NroGsp`/`autorizacao` na saída**: o `DISTINCT` da CTE é usado só para definir os clientes; o resultado não traz qual GSP/pedido foi o PGC.
4. **`idcliente` NULL**: se `faturamento_consolidado.idcliente` for NULL em alguma linha PGC, o cliente não casa no join final (linha perdida).
5. **Recorte 2025 hardcoded**: para janelas diferentes, ajustar o `BETWEEN`.
6. `geap_vw_beneficiario` e `geap_ps01_servico` são views/dicionários sem documentação própria no repositório — validar aliases antes de confiar nas colunas.

---

## 10. Como usar numa demanda

1. Rode como está para obter a base de clientes PGC/Domiciliar desde 2025 (atualize o ano se a demanda for de outro período).
2. Para restringir a oncologia ao recorte PGC, filtre `F.dtaatendimento` **dentro** do join final (hoje o filtro só existe na CTE).
3. Leia o resultado: `tipo_domiciliar = 'PGC'` + `oncologia = 'Oncologia'` → clientes crônicos com evento oncológico; `tipo_domiciliar = 'Domiciliar'` → clientes de assistência domiciliar.
4. Use `idcliente` como chave para cruzar com outras bases (autorização, mailing, carteira).

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura e semântica da tabela central (filtros de `nroservico`, `idcliente`)
- `relações\despesa.md` — junções de faturamento (incl. beneficiário, serviço, guia)
