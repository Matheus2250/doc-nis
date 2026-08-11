# Query: Staging GEPROM.GUIAS_ID (base de guias de internação domiciliar)

> Arquivo: `queries\Query's\Painel Atenção à Saúde\STG.GEPROM.GUIAS_ID.sql`
> Uso: staging que monta a base `GEPROM.GUIAS_ID` — guias quitadas
> (`GUIA_QUITADA`) e em faturamento (`FATURAMENTO_OK`) cruzadas com as
> autorizações de **internação em regime domiciliar** (regulação TISS), com
> hierarquia de autorizações mãe/filha/neta.

---

## 1. Objetivo

A staging consolida guias de dois bancos (quitadas + faturadas) e as cruza com
as **autorizações de internação domiciliar** da regulação (`RT001_SOLICITACAO
_AUTORIZACAO`, regime 3 / tipo internação), propagando para cada guia os
atributos da autorização: senha mãe, tipo de solicitação, regime, tipo de
internação, UA de origem e data de alta.

É a base que alimenta a fato `FATO_INTERNACAO_DOMICILIAR` do Painel Atenção à
Saúde (no Athena, o recorte equivalente é feito em
`faturamento_consolidado` com `nroregimeinternacao_reg = 3`).

O resultado permite responder, por exemplo:
- "Quais guias (GSPs), quitadas ou em faturamento, pertencem a internações
  domiciliares?"
- "A qual autorização mãe cada guia está vinculada (inclusive autorizações
  filhas/netas)?"
- "Qual a UA de origem da autorização e a data de alta de cada internação?"

---

## 2. Fluxo geral (CTEs)

Sem CTEs (T-SQL com subqueries e UNION ALL):

```
DECLARE @DTAATENDIMENTO INT = 201901        -- marco inicial (hardcoded)

GUIA_QUITADA.FT001_GUIA + FT003_ITEM (BASE='QUITADA')  ─┐
   filtros: CODCONDICAOC<>'6', CODUSOX NOT IN ('G','4'),
            ano-mês >= @DTAATENDIMENTO                   │ UNION ALL
FATURAMENTO_OK.FT001_GUIA + FT003_ITEM (BASE='FATURAMENTO_OK') ─┘
   filtros idênticos
        │ ASP01 (guias + itens, com NROAUTORIZACAO)
        ▼
RT001_SOLICITACAO_AUTORIZACAO (REGULACAO_TISS)
   ├─ principais: NROSENHAAUTORIZACAOMAE IS NULL, tipo=1 (internação), regime=3 (domiciliar)
   ├─ filhas: join RT001A on NROSENHAAUTORIZACAO = NROSENHAAUTORIZACAOMAE
   └─ netas: join RT001B em 2 níveis (herda senha mãe original)
        │ RT001 (autorizações domiciliares em 3 níveis)
        ▼
SELECT final = ASP01 INNER JOIN RT001 ON ASP01.NROAUTORIZACAO = RT001.NROSENHAAUTORIZACAO
   + ANOMESATENDIMENTO = YEAR(DTAATENDIMENTO)*100+MONTH(DTAATENDIMENTO)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `FT001_GUIA` | GUIA_QUITADA / FATURAMENTO_OK | Cabeçalho da guia (GSP, autorização, contratado, UA, carteira, datas) | — |
| `FT003_ITEM` | GUIA_QUITADA / FATURAMENTO_OK | Itens da guia (serviço, quantidade, valores, data de atendimento) | — |
| `RT001_SOLICITACAO_AUTORIZACAO` | REGULACAO_TISS | Autorizações de internação (hierarquia mãe → filha → neta via `NROSENHAAUTORIZACAOMAE`) | — |

> Nota: a origem é o SQL Server legado (`[DE-SRV-BD11]`, hints `NOLOCK`); no
> Athena, os dados equivalentes estão em `prata.faturamento_consolidado` (colunas
> `nroregimeinternacao_reg`/`nrotpointernacao_reg`).

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Item × guia | `FT001.NROGSP = FT003.NROGSP` (nos dois bancos) |
| Guia × autorização | `ASP01.NROAUTORIZACAO = RT001.NROSENHAAUTORIZACAO` (INNER) |
| Autorização filha | `RT001.NROSENHAAUTORIZACAO = RT001A.NROSENHAAUTORIZACAOMAE` |
| Autorização neta | `RT001A.NROSENHAAUTORIZACAO = RT001B.NROSENHAAUTORIZACAOMAE` (herdando a senha mãe de RT001) |

---

## 5. Detalhamento

### Passo 1 — guias quitadas (`BASE = 'QUITADA'`)
- `GUIA_QUITADA.FT001_GUIA INNER JOIN GUIA_QUITADA.FT003_ITEM` por `NROGSP`.
- Filtros: `CODCONDICAOC IS NULL OR <> '6'` (exclui condição de cobrança 6);
  `CODUSOX IS NULL OR NOT IN ('G','4')` (exclui usos especiais);
  `YEAR(DTAATENDIMENTO)*100+MONTH(DTAATENDIMENTO) >= @DTAATENDIMENTO`.
- Coluna `BASE` fixa `'QUITADA'`.

### Passo 2 — guias em faturamento (`BASE = 'FATURAMENTO_OK'`)
- Mesma estrutura e filtros sobre `FATURAMENTO_OK.FT001_GUIA`/`FT003_ITEM`.
- `UNION ALL` com o passo 1 (uma guia pode existir nos dois bancos com estados
  diferentes ao longo do tempo).

### Passo 3 — autorizações de internação domiciliar (RT001)
- **Principais**: `NROSENHAAUTORIZACAOMAE IS NULL` (raiz da cadeia),
  `NROTPOSOLICITACAO = 1` (internação) e `NROREGIMEINTERNACAO = 3`
  (regime domiciliar).
- **Filhas**: autorizações cujo `NROSENHAAUTORIZACAOMAE` aponta para uma
  principal (herdam tipo/regime/UA/data de alta da principal).
- **Netas**: segundo nível de filiação (RT001A → RT001B), sempre herdando a
  senha mãe original.
- Sem filtro de data neste bloco — o recorte temporal fica nas guias.

### Passo 4 — SELECT final
- `INNER JOIN` de guias × autorizações por `NROAUTORIZACAO`: **só entram guias
  cuja autorização é de internação domiciliar** (o INNER é o filtro de domínio).
- Deriva `ANOMESATENDIMENTO = YEAR(DTAATENDIMENTO)*100+MONTH(DTAATENDIMENTO)`.
- Expõe `NROUAINT` = UA da **autorização** (RT001.NROUA) e `NROUA` = UA da
  **guia** (ASP01.NROUA) — usadas na fato.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `@DTAATENDIMENTO INT = 201901` | DECLARE | **hardcoded** — marco inicial (AAAAMM) das guias; alterar para recarregar históricos maiores |
| `CODCONDICAOC IS NULL OR CODCONDICAOC <> '6'` | passos 1 e 2 | exclui guias com condição de cobrança '6' |
| `CODUSOX IS NULL OR CODUSOX NOT IN ('G','4')` | passos 1 e 2 | exclui itens com código de uso 'G'/'4' |
| `NROTPOSOLICITACAO = 1` | passo 3 | **hardcoded** — internação |
| `NROREGIMEINTERNACAO = 3` | passo 3 | **hardcoded** — regime domiciliar |

---

## 7. Regras de negócio

- **Domínio da base = internação domiciliar**: definido na autorização
  (tipo 1 + regime 3), propagado às filhas/netas. Guia sem autorização
  domiciliar válida **não entra** (INNER JOIN).
- **Hierarquia de autorização**: guias podem referenciar a autorização
  principal, a filha ou a neta — todas são trazidas com a mesma `NROSENHAAUTORIZACAOMAE`
  (raiz), permitindo agregar "por internação mãe".
- **Estado da guia**: `BASE` distingue `QUITADA` × `FATURAMENTO_OK`; a mesma
  GSP pode aparecer nos dois (ciclo de vida do faturamento).
- **Exclusões de negócio**: `CODCONDICAOC = '6'` (condição de cobrança) e
  `CODUSOX IN ('G','4')` (uso) ficam de fora da base.
- **Data**: o corte é pelo **atendimento** (`DTAATENDIMENTO`), convertido para
  AAAAMM inteiro.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `ANOMESATENDIMENTO` | Ano-mês do atendimento (`YEAR*100+MONTH`) |
| `NROGSP`, `NROAUTORIZACAO` | GSP e autorização da guia |
| `NROCONTRATADO` | Prestador contratado |
| `NROUA` | UA da **guia** (ASP01) |
| `NROTPOGSP` | Tipo da GSP |
| `NROCARTAO`, `NROINSCRICAO`, `SEQCLIENTE` | Identificação do beneficiário |
| `DTABASECALCULO`, `DTAQUITADA`, `DTAATENDIMENTO` | Datas da guia/item |
| `NROSERVICO`, `QTDSERVICO` | Procedimento e quantidade |
| `VLRCALCULADO`, `VLRPARTICIPACAO` | Valores |
| `BASE` | `QUITADA` ou `FATURAMENTO_OK` |
| `NROSENHAAUTORIZACAOMAE` | Senha da autorização mãe (raiz da cadeia) |
| `NROTPOSOLICITACAO`, `NROREGIMEINTERNACAO`, `NROTPOINTERNACAO` | Atributos da autorização (internação domiciliar) |
| `NROUAINT` | UA da **autorização** (RT001.NROUA) |
| `DTAALTA` | Data de alta da internação |

---

## 9. Cuidados e limitações

1. **T-SQL/SQL Server**: query legada com `NOLOCK` e servidor remoto
   (`[DE-SRV-BD11]`) — não roda no Athena; o equivalente prata é
   `GUIAS ID.txt` (via `nroregimeinternacao_reg = 3`).
2. **Parâmetro de data hardcoded** (`201901`): recargas só trazem guias com
   atendimento ≥ jan/2019 — reduzir o valor para históricos maiores.
3. **INNER JOIN por autorização**: guia sem autorização domiciliar cadastrada
   (ou com autorização fora do regime) é descartada — validar cobertura antes de
   usar como denominador.
4. **UNION ALL sem deduplicação**: a mesma GSP pode existir em
   `GUIA_QUITADA` e `FATURAMENTO_OK` (estados do ciclo de vida) — contar guias
   exige `DISTINCT` ou o corte por `BASE`.
5. **Sem filtro no bloco de autorizações**: o subselect RT001 lê todas as
   autorizações de internação domiciliar (sem data) — custo alto no servidor
   de regulação.
6. **Códigos de uso/condição fixos**: `CODCONDICAOC = '6'` e `CODUSOX IN
   ('G','4')` são regras de negócio embutidas — alterar com cuidado para não
   mudar a série histórica da base.

---

## 10. Como usar numa demanda

1. Ajuste `@DTAATENDIMENTO` conforme a janela desejada e execute a staging
   (ambiente SQL Server legado) para (re)construir `GEPROM.GUIAS_ID`.
2. A partir da base, rode `FATO_INTERNACAO_DOMICILIAR` (que consome
   `GEPROM.GUIAS_ID`) para o fato com complexidade/pacote/UF.
3. No Athena, use `GUIAS ID.txt` (prata) para o mesmo recorte sem depender da
   staging legada.
4. Leia o resultado:
   - `BASE = 'FATURAMENTO_OK'` → guias ainda não quitadas (em processamento).
   - Agregue por `NROSENHAAUTORIZACAOMAE` para agrupar guias de uma mesma
     internação.
   - Use `NROUAINT` (UA da autorização) para localização do atendimento.

---

## 11. Referências relacionadas

- `queries\painel_atencao_a_saude_fato_internacao_domiciliar.md` — fato que consome `GEPROM.GUIAS_ID` (complexidade, pacote, UF)
- `queries\painel_atencao_a_saude_guias_id.md` — equivalente prata/Athena (recorte por `nroregimeinternacao_reg = 3`)
- `prata\faturamento_consolidado.md` — fonte dos dados de guia na camada prata
- `prata\dim_geografica.md` — dimensão de UA/UF (corresponde a `DIM_LOCALIZACAO` usada na fato)
