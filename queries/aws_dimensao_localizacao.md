# Query: Dimensão Localização (prova de conceito)

> Arquivo: `queries\Query's\AWS - Dimensão Localização.txt`
> Uso: explorar o dicionário de cidades (`geap_d044_cidade`) — amostra de 10 registros
> para reconhecer a estrutura da tabela antes de montar a dimensão de localização.

---

## 1. Objetivo

Consulta **trivial de reconhecimento** (não é a extração final de uma dimensão): devolve
até 10 linhas de `geap_d044_cidade` com código/nome da cidade, estado, CEP e código IBGE.
Permite responder "quais colunas e formatos essa tabela tem?" e validar os códigos que
alimentam dimensões de localização.

---

## 2. Fluxo geral (estágios)

```
bronze.geap_d044_cidade
   → SELECT DISTINCT (nrocidade, nmecidade, sglestado, cep, nrocidadeibge)
   → LIMIT 10
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_d044_cidade` | bronze | Dicionário de cidades (driver) | — |

---

## 4. Chaves de junção

Não há joins. A chave natural da tabela é `nrocidade` (referenciada por
`geap_d024_contratado.nrocidade` e `faturamento_consolidado.nrocidadeprestador`,
entre outras).

---

## 5. Detalhamento (estágios)

- **SELECT DISTINCT**: 5 colunas (código, nome, UF, CEP, código IBGE).
- **`LIMIT 10`**: amostra — não existe filtro de UF nem de cidade.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `LIMIT 10` | final | hardcoded — apenas amostra |

---

## 7. Regras de negócio

— (nenhuma lógica de negócio; apenas leitura do dicionário)

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `nrocidade` | Código da cidade (chave) |
| `nmecidade` | Nome da cidade |
| `sglestado` | UF |
| `cep` | CEP (formato a validar na amostra) |
| `nrocidadeibge` | Código IBGE da cidade |

---

## 9. Cuidados e limitações

1. **`LIMIT 10` não documenta a dimensão**: sem filtros e sem `ORDER BY`, a amostra não
   garante cobertura (ex.: UFs podem nem aparecer).
2. **`cep`** pode vir com máscara/string — conferir o formato na amostra antes de usar em
   joins.
3. **Sem joins com contratados/prestadores**: para a dimensão de localização efetiva,
   combinar com `geap_d024_contratado.nrocidade` (e com a dimensão equivalente na prata).

---

## 10. Como usar numa demanda

1. Rode como está para ver o formato dos dados.
2. Para a dimensão real: remova o `LIMIT`, adicione filtro de UF se necessário e
   enriqueça com contratados (via `nrocidade`) ou IBGE (`nrocidadeibge`).

---

## 11. Referências relacionadas

- `prata\dim_geografica.md` — dimensão geográfica da prata (equivalente)
- `bronze\README.md` — domínio `geap_*` (367 tabelas, ainda não documentado)
- `queries\aws_dimensao_contratado.md` — uso de `geap_d044_cidade` em dimensão de contratado
