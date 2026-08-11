# Query: Fato Internação Domiciliar (Painel Atenção à Saúde)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\FATO_INTERNACAO_DOMICILIAR.sql`
> Uso: montar a **fato de internação domiciliar** do Painel Atenção à Saúde a partir da
> base `GEPROM.GUIAS_ID` (staging), enriquecida com nível de complexidade, posse de
> pacote, UF (dimensão localização) e descrição do serviço.

---

## 1. Objetivo

A query lê a tabela staging `GEPROM.GUIAS_ID` (que já restringe as guias às
autorizações de **internação em regime domiciliar** — ver
`painel_atencao_a_saude_stg_geprom_guias_id.md`) e produz o fato analítico do
painel, agregando atributos de contexto:

- **Complexidade** do atendimento (`ALTA`/`MÉDIA`/`BAIXA`), derivada da tabela
  `GEPROM.NIVEL_COMPLEXIDADE` pelo par senha de autorização mãe + ano-mês.
- **Posse de pacote** (`SIM`/`NÃO`) a partir do flag `PACOTE` da mesma tabela.
- **UF** da Unidade de Atendimento de origem da autorização (`DIM_LOCALIZACAO`).
- Dados da guia: GSP, autorização, contratado, carteira, inscrição, valores,
  quantidades e datas de base de cálculo, quitação e atendimento.

O resultado permite responder, por exemplo:
- "Quantas internações domiciliares tiveram alta por UF e por complexidade?"
- "Qual o valor calculado/participação das internações domiciliares por regime
  e tipo de internação?"
- "Quais guias de internação domiciliar possuem pacote?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (T-SQL simples, 1 SELECT com joins):

```
GEPROM.GUIAS_ID (A) ─ guias domiciliares já stageadas (STG.GEPROM.GUIAS_ID)
   │
   ├─ LEFT JOIN GEPROM.NIVEL_COMPLEXIDADE (B)
   │     ON senha mãe + ano-mês  → PACOTE, ALTAMEDIA/BAIXACOMPLEXIDADE
   │
   ├─ INNER JOIN CONFORMADAS.DIM_LOCALIZACAO (L)
   │     ON A.NROUAINT = L.NROUA  → ABRUA (UF da autorização)
   │
   └─ LEFT JOIN CONFORMADAS.DIM_SERVICO (PS01)
         ON A.NROSERVICO = PS01.NROSERVICO  → join morto (nenhuma coluna usada)

SELECT final: colunas da guia + CASEs de POSSUIPACOTE/COMPLEXIDADE + datas
formatadas dd/MM/yyyy (CONVERT(...,103))
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `GUIAS_ID` | GEPROM | Base de guias de internação domiciliar (produzida pelo staging `STG.GEPROM.GUIAS_ID`) | — |
| `NIVEL_COMPLEXIDADE` | GEPROM | Nível de complexidade e flag de pacote por senha de autorização mãe + ano-mês | — |
| `DIM_LOCALIZACAO` | CONFORMADAS | Dimensão de localização: `ABRUA` (UF) por `NROUA` | — |
| `DIM_SERVICO` | CONFORMADAS | Dimensão de serviços — **join morto** (colunas não usadas no SELECT) | — |

> Joins comentados (código morto): `PLANO_SAUDE.DBO.D038_ORGAO_LOCAL` (via
> `A.NROUAINT`) e `PLANO_SAUDE.DBO.PS01_SERVICO` (substituídos pelos
> `CONFORMADAS.DIM_*`).

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Guia × nível de complexidade | `A.NROSENHAAUTORIZACAOMAE = B.NROSENHAAUTORIZACAOMAE` **e** `A.ANOMESATENDIMENTO = B.ANOMESATENDIMENTO` |
| Guia × localização | `A.NROUAINT = L.NROUA` (UA da **autorização**, não a da guia) |
| Guia × serviço | `A.NROSERVICO = PS01.NROSERVICO` (morto) |

---

## 5. Detalhamento

### SELECT final (única etapa)
- Origem: `GEPROM.GUIAS_ID` com **nenhum WHERE** — o filtro de domínio
  (internação domiciliar) já foi aplicado na construção da staging.
- `LEFT JOIN NIVEL_COMPLEXIDADE`: traz `PACOTE`, `ALTACOMPLEXIDADE`,
  `MEDIACOMPLEXIDADE`, `BAIXACOMPLEXIDADE`. Como é LEFT JOIN, guia sem registro
  de complexidade no mês fica com os campos NULL (o CASE trata isso).
- `INNER JOIN DIM_LOCALIZACAO`: exige que a UA da autorização exista na dimensão
  (guia sem UA válida **sai do resultado**).
- `LEFT JOIN DIM_SERVICO`: não seleciona nenhuma coluna — **join morto**.
- Datas convertidas para `VARCHAR(10)` formato `dd/MM/yyyy` (style 103):
  `DTAALTA`, `DTABASECALCULO`, `DTAQUITADA`, `DTAATENDIMENTO`.
- `QTDSERVICO` convertida para `INT`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| (nenhum) | — | A query **não tem WHERE**; o recorte por tipo/regime de internação foi feito na staging `STG.GEPROM.GUIAS_ID` (`@DTAATENDIMENTO = 201901`) |
| `INNER JOIN D038_ORGAO_LOCAL` | comentado | Órgão local (UA) — descomentar se o painel exigir a dimensão de órgão |
| `LEFT JOIN PS01_SERVICO` (PLANO_SAUDE) | comentado | Descrição do serviço legado — descomentar se a `CONFORMADAS.DIM_SERVICO` não bastar |

---

## 7. Regras de negócio

- **`POSSUIPACOTE`**: `'SIM'` quando `B.PACOTE = 1`; caso contrário `'NÃO'`
  (inclusive quando o registro de complexidade não existe — NULL → `'NÃO'`).
  No arquivo original os literais aparecem com acento corrompido
  (`'N�O'`, `'M�DIA'`) — corrigir a acentuação ao executar.
- **`COMPLEXIDADE`**: comparação de três campos (ALTAMEDIA/BAIXACOMPLEXIDADE) em
  cadeia, vencendo o maior. Quando os três são NULL, retorna `'BAIXA'` (default
  por ausência de dado).
- **Datas**: todas normalizadas para `dd/MM/yyyy` (texto).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `SGLESTADO` | UF da Unidade de Atendimento da autorização (`L.ABRUA`) |
| `ANOMESATENDIMENTO` | Ano-mês do atendimento (AAAAMM) |
| `NROSENHAAUTORIZACAOMAE` | Senha da autorização mãe (hierarquia de autorização) |
| `NROTPOSOLICITACAO`, `NROREGIMEINTERNACAO`, `NROTPOINTERNACAO` | Tipo de solicitação, regime e tipo de internação |
| `DTAALTA` | Data de alta (dd/MM/yyyy) |
| `POSSUIPACOTE` | `SIM`/`NÃO` — flag de pacote da autorização mãe |
| `COMPLEXIDADE` | `ALTA`/`MÉDIA`/`BAIXA` (default BAIXA quando sem registro) |
| `NROGSP`, `NROAUTORIZACAO` | Guia de solicitação de pagamento e autorização |
| `NROCONTRATADO` | Prestador contratado |
| `NROUA` | UA da guia (`L.NROUA`) |
| `NROTPOGSP` | Tipo da GSP |
| `NROCARTAO`, `NROINSCRICAO`, `SEQCLIENTE` | Identificação do beneficiário |
| `DTABASECALCULO`, `DTAQUITADA`, `DTAATENDIMENTO` | Datas (dd/MM/yyyy) |
| `NROSERVICO`, `QTDSERVICO` | Procedimento e quantidade (INT) |
| `VLRCALCULADO`, `VLRPARTICIPACAO` | Valor calculado/pago e participação |
| `BASE` | Origem da guia (`QUITADA`/`FATURAMENTO_OK`) herdada da staging |

---

## 9. Cuidados e limitações

1. **Sem WHERE próprio**: a query varre a `GEPROM.GUIAS_ID` inteira — o recorte
   de data é herdado do staging (≥ 201901). Para janelas menores, filtrar
   `ANOMESATENDIMENTO`/`DTAATENDIMENTO` externamente.
2. **Joins mortos**: `DIM_SERVICO` (PS01) e o LEFT JOIN não trazem nenhuma
   coluna — não alteram o resultado, mas indicam evolução prevista.
3. **Joins comentados**: `D038_ORGAO_LOCAL` e `PS01_SERVICO` (PLANO_SAUDE) — se
   descomentados, o INNER JOIN com D038 pode excluir guias sem órgão local.
4. **`INNER JOIN DIM_LOCALIZACAO`**: guias cuja UA de autorização não existe na
   dimensão são **excluídas** do fato (o oposto da complexidade, que é LEFT).
5. **Acentos corrompidos** no arquivo original (`N�O`, `M�DIA`) — normalizar
   antes de comparar/agrupar por esses literais.
6. **CASE de complexidade por default**: ausência total de registro →
   `'BAIXA'`; isso pode "esconder" faltas de dados na tabela
   `NIVEL_COMPLEXIDADE` (conferir com `POSSUIPACOTE`/NULLs).
7. **Formato de data**: saída é texto `dd/MM/yyyy` — não ordena
   lexicograficamente; ordenar pelo campo original se necessário.

---

## 10. Como usar numa demanda

1. Garanta que a staging `GEPROM.GUIAS_ID` foi (re)carregada com
   `STG.GEPROM.GUIAS_ID.sql` (parâmetro `@DTAATENDIMENTO` define o marco inicial).
2. Para filtrar janela específica, adicione `WHERE ANOMESATENDIMENTO BETWEEN ...`
   (ou filtre fora da query).
3. Leia o resultado:
   - Agrupe por `SGLESTADO` × `COMPLEXIDADE` para o mapa de internação domiciliar.
   - `POSSUIPACOTE = 'SIM'` marca atendimento por pacote — conferir valores.
   - Linhas com `COMPLEXIDADE = 'BAIXA'` podem ser falta de registro na
     `NIVEL_COMPLEXIDADE` — validar antes de concluir.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_stg_geprom_guias_id.md` — staging que alimenta `GEPROM.GUIAS_ID` (filtra internação domiciliar e monta `ANOMESATENDIMENTO`)
- `queries\painel_atencao_a_saude_guias_id.md` — versão Athena/prata do mesmo recorte (internação domiciliar via `nroregimeinternacao_reg = 3`)
- `prata\faturamento_consolidado.md` — fonte dos dados de guia na camada prata
- `prata\dim_geografica.md` — dimensão de UA/UF (correspondente a `DIM_LOCALIZACAO`)
- `prata\dim_servico.md` — dimensão de serviços (correspondente a `DIM_SERVICO`)
