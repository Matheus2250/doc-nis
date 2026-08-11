# dim_plano

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Dimensão de planos de saúde: cadastro mestre de planos com códigos internos,
nome/sigla, flags de benefício (PASEP/PGR, imóvel, agregado), vigência,
registro ANS, segmentação, abrangência, acomodação e características de
cobertura (co-participação, cobertura parcial temporária, etc.).
Referência para joins por `nroplano`.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | skplano | int | Surrogate key da dimensão |
| 2 | nroplano | int | Código do plano |
| 3 | stainsdesvinculo | int | Flag: inscrição sem vínculo |
| 4 | stapgc | int | Flag: PASEP (PASEP-GC) |
| 5 | stappgr | int | Flag: PGR |
| 6 | stautimovel | int | Flag: utilização de imóvel |
| 7 | staagregado | int | Flag: plano agregado |
| 8 | nmeplano | string | Nome do plano |
| 9 | sglplano | string | Sigla do plano |
| 10 | desplano | string | Descrição do plano |
| 11 | dtainivalidade | timestamp | Data de início de validade |
| 12 | dtafimvalidade | timestamp | Data de fim de validade |
| 13 | dtaatualizacao | timestamp | Data da última atualização |
| 14 | qtddiamaxregularizacao | int | Quantidade máxima de dias para regularização |
| 15 | qtdmaxreingresso | int | Quantidade máxima de reingressos |
| 16 | nroregistroans | string | Número de registro na ANS |
| 17 | dtaregistroans | timestamp | Data do registro na ANS |
| 18 | tpoleiplano | string | Tipo de plano pela lei (antes/depois 9656/98) |
| 19 | classificacaoplano | varchar | Classificação do plano |
| 20 | descricaoorigemcarencia | string | Origem da carência |
| 21 | tposegmentacaoans | string | Segmentação ANS (ex.: Ambulatorial + Hospitalar c/ Obstetrícia) |
| 22 | tpoabrangenciaans | string | Abrangência ANS (Municipal, Estadual, Grupo de Municípios) |
| 23 | tpoacomodacaoans | string | Acomodação ANS (ENFERMARIA, etc.) |
| 24 | fatormoderadorans | string | Fator moderador ANS (Co-Participação, Copagamento) |
| 25 | tpoparticipacaofinanceiraans | string | Tipo de participação financeira (Com Patrocínio) |
| 26 | tpoexclusivolivreescolhaans | string | Exclusivo/livre escolha (Sim/Não) |
| 27 | tpoplanoans | string | Tipo de plano ANS (ex.: Plano Registrado - RPS) |
| 28 | situacaoans | string | Situação na ANS (Ativo) |
| 29 | dtasituacaoans | timestamp | Data da situação na ANS |
| 30 | tpoindexistcoberturaparcialans | string | Ind: cobertura parcial temporária |
| 31 | tpoindexistcoparticipacaoans | string | Ind: co-participação do beneficiário |
| 32 | tpoindprocexcluidoscoberturaans | string | Ind: procedimentos excluídos da cobertura |
| 33 | dtacargasilver | timestamp | Data da carga na camada prata |

## Amostra de dados (3 linhas)

| nroplano | nmeplano | sglplano | nroregistroans | tposegmentacaoans | tpoabrangenciaans | fatormoderadorans |
|---|---|---|---|---|---|---|
| 135 | VITAL I COPART. ARARAS | VICA | 506830254 | Ambulatorial + Hospitalar c/ Obstetrícia | Municipal | Co-Participação |
| 104 | GEAP BASIC II RS AGREGADO | GBIIRSA | 496187231 | Ambulatorial + Hospitalar c/ Obstetrícia + Odontológico | Grupo de Municípios | Co-Participação |
| 34 | GEAP Para Você PA AGREGADO | GEAPPAA | 481243183 | Ambulatorial + Hospitalar c/ Obstetrícia | Estadual | Co-Participação |

## Observações

- Estrutura obtida via `SELECT * LIMIT 3` (DESCRIBE não executado).
- `situacaoans`/`dtasituacaoans` podem vir nulas (plano 135 sem esses campos).
- `classificacaoplano` varia (1, 4...) — validar significado.
- `nmeplano` inclui UF no nome (ex.: "GEAP BASIC II RS AGREGADO") — atenção em
  agrupamentos.

## Consultas de referência

```sql
-- Planos ativos com registro ANS
SELECT nroplano, nmeplano, sglplano, nroregistroans, tposegmentacaoans
FROM prata.dim_plano
WHERE dtafimvalidade IS NULL
ORDER BY nmeplano;

-- Planos por segmentação ANS
SELECT tposegmentacaoans, COUNT(*) AS qtd
FROM prata.dim_plano
GROUP BY tposegmentacaoans
ORDER BY qtd DESC;
```
