# Query: Carteira Sírio — Série Mensal de Cadastrados na APS

> Arquivo: `queries\Query's\Carteira Sírio.txt`
> Uso: acompanhar a evolução mensal de beneficiários cadastrados na **APS Sírio**
> (contratados DF e SP) — CPFs distintos por mês de inscrição e soma acumulada dos
> CPFs do mês anterior.

---

## 1. Objetivo

A query produz uma série mensal com:

- `cpf_aps`: quantidade de CPFs distintos cadastrados na APS Sírio em cada
  competência (mês de `DtaInscricao`).
- `cpf_aps_mes_anterior`: a mesma contagem do mês imediatamente anterior.
- `soma_acumulada_mes_anterior`: somatório progressivo (janela
  `UNBOUNDED PRECEDING`) do valor do mês anterior.

Permite responder: "quantos beneficiários foram cadastrados na APS Sírio por mês?
Como evolui a série mensal de captação?" (a soma acumulada usa a coluna do mês
anterior — ver §9).

---

## 2. Fluxo geral (CTEs)

```
geap_pr491_atencao_primaria_saude (APS)
   LEFT JOIN geap_vw_beneficiario (CPF)
   WHERE StaSituacao = 0 AND VW.Situacao = 'Ativo'
     AND NroContratado IN (23029196, 21007853)
   ▼
dados (1 linha por AnoMes = yyyy-MM; COUNT DISTINCT UserCpf)
   │
   ▼
base (dados d1 LEFT JOIN dados d2 ON AnoMes = d2.AnoMes − 1 mês)
   │
   ▼
SELECT final (SUM OVER ORDER BY AnoMes — soma acumulada do mês anterior)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_pr491_atencao_primaria_saude` | bronze | Cadastrados na APS Sírio: CPF, data de inscrição, situação, contratado | — |
| `geap_vw_beneficiario` | bronze | Valida situação do beneficiário (`Situacao = 'Ativo'`) | — |

> Tabelas sem documentação própria em `bronze\` — colunas citadas são as usadas.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| APS × beneficiário | `APS.UserCpf = VW.NroCpfCliente` (comentário no SQL sugere cast se os tipos divergirem) |
| Mês anterior | `AnoMes = format(date_add('month', -1, ...), 'yyyy-MM')` (self-join em `dados`) |

---

## 5. Detalhamento (CTE a CTE)

### `dados`
- `geap_pr491` × `geap_vw_beneficiario` (LEFT JOIN pelo CPF).
- Filtros: `StaSituacao = 0`, `VW.Situacao = 'Ativo'`, `NroContratado IN
  (23029196, 21007853)` (Sírio DF e SP — **hardcoded**).
- Agrupa por `AnoMes = format_datetime(DtaInscricao, 'yyyy-MM')` e conta
  `COUNT(DISTINCT UserCpf)`.

### `base`
- `dados d1 LEFT JOIN dados d2` quando `d1.AnoMes` = mês de `d2` retrocedido 1 mês
  (`date_add('month', -1, from_iso8601_date(AnoMes || '-01'))`).
- Linhas sem mês anterior ficam com `cpf_aps_mes_anterior = NULL`.

### `SELECT` final
- `SUM(COALESCE(cpf_aps_mes_anterior, 0)) OVER (ORDER BY AnoMes ROWS BETWEEN
  UNBOUNDED PRECEDING AND CURRENT ROW)` — soma acumulada do valor do mês anterior.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `APS.StaSituacao = 0` | CTE `dados` | hardcoded — situação ativa na APS |
| `VW.Situacao = 'Ativo'` | CTE `dados` | hardcoded — beneficiário ativo (efetiva o LEFT JOIN em INNER) |
| `APS.NroContratado IN (23029196, 21007853)` | CTE `dados` | **hardcoded** — Sírio DF e SP |

---

## 7. Regras de negócio

- **Mês da série** = mês da `DtaInscricao` na APS (não é janela móvel; é a
  competência da inscrição).
- **Contagem** = `COUNT(DISTINCT UserCpf)` — CPF é a unidade; beneficiários com
  múltiplos registros no mês contam 1.
- **Mês anterior** via `date_add('month', -1)` sobre `yyyy-MM-01` — trata corretamente
  viradas de ano (ex.: 2024-01 → 2023-12).
- **Soma acumulada** soma `cpf_aps_mes_anterior` (com `COALESCE 0`), ou seja, é o
  acumulado do indicador "mês anterior", não o acumulado da carteira do mês.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `AnoMes` | Competência da série (`yyyy-MM`) |
| `cpf_aps` | CPFs distintos cadastrados na APS Sírio no mês |
| `cpf_aps_mes_anterior` | Mesma contagem do mês anterior |
| `soma_acumulada_mes_anterior` | Soma acumulada (janela progressiva) do valor do mês anterior |

---

## 9. Cuidados e limitações

1. **`soma_acumulada_mes_anterior` soma o valor do mês anterior, não o do mês
   corrente** — interpretar com atenção: para o acumulado de cadastros do próprio
   mês, seria necessário somar `cpf_aps`.
2. **`VW.Situacao = 'Ativo'` no WHERE** transforma o LEFT JOIN da `geap_vw_beneficiario`
   em INNER — cadastrados APS sem beneficiário ativo na view ficam de fora.
3. **Só Sírio**: os dois contratados são **hardcoded** — não cobre Iron nem outros
   programas.
4. **Sem filtro de data**: varre `geap_pr491` inteira (todos os meses de inscrição).
5. Tipos do CPF: se `UserCpf` e `NroCpfCliente` divergirem em tipo/precisão, usar o
   cast sugerido no comentário do SQL.

---

## 10. Como usar numa demanda

1. Execute e leia a série em `AnoMes` × `cpf_aps` (captação mensal).
2. Para acumulado de cadastros, some `cpf_aps` (ou ajuste o OVER para `cpf_aps`);
   a coluna atual mostra o acumulado do indicador de mês anterior.
3. Se a demanda incluir Iron/outros contratados, estenda o `IN` de contratados.

---

## 11. Referências relacionadas

- `prata\beneficiario.md` — cadastro de beneficiários (contexto da `geap_vw_beneficiario`)
