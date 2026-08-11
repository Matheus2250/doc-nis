# Query: Beneficiários TEA por Estado e Cidade

> Arquivo: `queries\Query's\TEA Estado x Cidade.txt`
> Uso: contar **beneficiários distintos** com eventos de **terapias TEA** (12 serviços)
> por UF/cidade, a partir do faturamento (competência 2025-01 a 2026-03), usando o
> endereço vigente do beneficiário no cadastro (CL81/D044).

---

## 1. Objetivo

Agregação simples que responde: "quantos beneficiários tiveram atendimento de
terapia TEA no período, distribuídos por estado e cidade de residência (endereço
vigente no cadastro)?" O resultado permite:

- Localizar a concentração geográfica da carteira TEA;
- Cruzar com disponibilidade de prestadores por UF/cidade;
- Dimensionar o programa TEA por município (base para rede credenciada).

A identificação de TEA é feita **pelo serviço** (lista de 12 códigos de terapia
TEA), não por diagnóstico.

---

## 2. Fluxo geral

Sem CTEs — agregação direta com 6 LEFT JOINs de endereço:

```
faturamento_consolidado F (anomes 202501–202603, serviços TEA)
        │  nroinscricao + seqcliente
        ▼
geap_d030_cliente D030 (cliente)
        │  NroInscricao + SeqCliente        NroInscricao (sem seq)
        ▼                                    ▼
CL81_1 (endereço vigente)          CL81_2 (endereço vigente — fallback amplo)
        │  nrocidade                          │  nrocidade
        ▼                                    ▼
D044_1 (cidade)                    D044_2 (cidade)
        └─────────── COALESCE(1, 2) ──────────┘
                       │ uf, cidade
                       ▼
        GROUP BY uf, cidade → COUNT(DISTINCT F.idcliente)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Eventos de terapia TEA (base da contagem) | — |
| `geap_d030_cliente` | bronze | Cliente: ponte inscrição/seq do evento → cadastro | — |
| `geap_cl81_endereco_cliente` | bronze | Endereços do cliente (joiado 2× como `CL81_1` e `CL81_2`) | — |
| `geap_d044_cidade` | bronze | Cidade (`nmecidade`) a partir de `nrocidade` (joiado 2×) | — |

> `geap_d030_cliente`, `geap_cl81_endereco_cliente` e `geap_d044_cidade` não possuem
> documentação própria em `bronze\` — descrição mínima acima.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Evento → cliente | `F.nroinscricao = D030.nroinscricao` e `F.seqcliente = D030.seqcliente` |
| Cliente → endereço (1) | `CL81_1.NroInscricao = D030.nroinscricao` e `CL81_1.SeqCliente = D030.seqcliente` |
| Cliente → endereço (2) | `CL81_2.NroInscricao = D030.nroinscricao` (**sem** `SeqCliente` — fallback mais amplo) |
| Endereço → cidade | `D044_*.nrocidade = CL81_*.nrocidade` |

---

## 5. Detalhamento

- `F` = eventos de faturamento com `anomes BETWEEN 202501 AND 202603` e
  `NroServico IN (12 códigos de terapia TEA)`.
- Os dois caminhos de endereço são **alternativas** (`LEFT JOIN` duplo): `CL81_1`
  exige inscrição+seq; `CL81_2` só inscrição. A coluna final usa
  `COALESCE(NULLIF(CL81_1.uf,''), NULLIF(CL81_2.uf,''))` — o endereço com seq do
  cliente vence; se vazio, cai para o endereço por inscrição.
- `dtainibicao IS NULL OR dtainibicao > CURRENT_DATE` garante endereço **vigente**
  (não inibido na data atual).
- `COUNT(DISTINCT F.idcliente)` conta beneficiários distintos por par (uf, cidade);
  o `GROUP BY` usa as mesmas expressões `COALESCE`/`NULLIF` das colunas.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `F.anomes BETWEEN 202501 AND 202603` | WHERE | **hardcoded** — competência |
| `F.NroServico IN (12 códigos TEA)` | WHERE | serviços: `50001213, 98100378, 98100386, 98100408, 98100416, 98100777, 98307550, 40318656, 98303961, 50000837, 50000845, 98410741` |
| `dtainibicao IS NULL OR dtainibicao > CURRENT_DATE` | joins CL81_1/CL81_2 | endereço vigente |

---

## 7. Regras de negócio

- **Fallback de endereço**: `NULLIF(CL81_1.uf,'')` → se vazio/NULL, usa `CL81_2`;
  idem para cidade. Beneficiário sem endereço vigente nos dois caminhos cai no
  grupo `(NULL, NULL)`.
- **Contagem**: `COUNT(DISTINCT F.idcliente)` — o mesmo beneficiário com vários
  eventos no período conta 1× por cidade.
- Sem `DISTINCT` prévio no `CL81_2` — um cliente com múltiplos endereços por
  inscrição pode gerar várias linhas (mitigado pelo `COUNT(DISTINCT idcliente)`).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `uf` | UF do endereço vigente do beneficiário (COALESCE CL81_1 → CL81_2) |
| `cidade` | Nome da cidade (via D044, mesmo fallback) |
| `Beneficiarios_TEA` | Contagem de beneficiários distintos com eventos TEA no período |

---

## 9. Cuidados e limitações

1. **TEA por serviço, não por CID** — a lista de 12 códigos define o corte; revisar
   se novos serviços de TEA foram cadastrados.
2. **Beneficiário sem endereço vigente aparece como `(NULL, NULL)`** — os joins são
   LEFT, mas o `NULLIF`/`COALESCE` não recupera nada se ambos os caminhos falharem.
3. **`CL81_2` sem `SeqCliente`** pode trazer endereço de outra seq do mesmo inscrito —
   fallback proposital, mas pode misturar titular/dependentes na mesma inscrição.
4. **Período hardcoded** (`anomes` 202501–202603) — atualizar na demanda; atenção:
   filtro por competência, não por data de atendimento.
5. **Multi-cidade**: beneficiário com eventos em mais de uma cidade (endereço mudou
   no período) é contado em cada linha — o total por UF pode não fechar com a soma
   das cidades.

---

## 10. Como usar numa demanda

1. Atualize `anomes BETWEEN ...` para o período solicitado.
2. Execute e exporte a tabela `uf × cidade × Beneficiarios_TEA` (planilha/geo).
3. Para detalhar: acrescente filtro por UF (`WHERE uf = 'SP'`) numa consulta externa,
   ou troque a contagem por lista de beneficiários (`idcliente`, `nroinscricao`, `seqcliente`).
4. Confira o grupo `(NULL, NULL)` — beneficiários sem endereço vigente — antes de fechar totais.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela de eventos
- `relações\cadastro.md` — junções de cadastro de clientes/endereços/cidades
- `prata\dim_geografica.md` — dimensão geográfica (UF/cidade) para cruzamentos
