# Query: Pedidos Pendentes de Análise — por CRM de Médico Solicitante

> Arquivo: `queries\sql\pedidos_pendentes_por_crm_solicitante.sql`
> Uso: extrair a listagem de pedidos de autorização **pendentes de análise**
> vinculados a uma lista específica de médicos solicitantes (CRM + UF),
> para acompanhamento e tratativa dos casos em aberto por profissional.
> Status: **NOVO** — criado para demanda pontual (lista de 33 médicos).
> Executado e validado no Athena (`prd.predicta`) em 2026-08-07 — resultado
> real: **201 pedidos / 1.053 sequências pendentes**. Extração completa em
> `..\..\extracts\pedidos_pendentes_analise_33_medicos_2026-08-07.csv`.

---

## 1. Objetivo

- Responder "quais pedidos estão pendentes de análise para o médico X (CRM
  Y/UF)?" para um conjunto de médicos dado (nome, CRM, UF, especialidade).
- Saída no grão **pedido** (não sequência), com os campos pedidos na demanda:
  UF, data de entrada, número do pedido, nome do paciente, nome do médico e
  CRM — suficiente para acompanhamento/tratativa.
- Fonte única: `prata.ts_v1_autorizacao`.

## 2. Fluxo geral

```
CTE medicos (VALUES: crm_solicitante, uf_crm_solicitante, nome, especialidade)
        ↓
prata.ts_v1_autorizacao V1
  INNER JOIN medicos M
     ON V1.crm_solicitante = M.crm_solicitante
    AND V1.uf_crm_solicitante = M.uf_crm_solicitante
WHERE V1.ind_pendente_ped = 'S'
        ↓
GROUP BY uf, num_pedido, crm  (1 linha por pedido; MIN(data) e COUNT(*) = sequências pendentes)
```

## 3. Tabela envolvida

| Tabela | Schema | Papel |
|---|---|---|
| `ts_v1_autorizacao` | prata | Fonte única — pedido/sequência, `ind_pendente_ped`, dados do solicitante |

Ver `prata\ts_v1_autorizacao.md` para a estrutura completa.

## 4. Chave de filtro — CRM do solicitante

- `crm_solicitante` (varchar, só o número — sem `/UF`) e `uf_crm_solicitante`
  (varchar, sigla) são colunas **separadas** na tabela; a lista de entrada
  vem no formato `52631256/RJ` — é preciso separar número e UF antes de
  montar a lista de parâmetros (feito na CTE `medicos`).
- **`crm_solicitante` sozinho não é confiável como chave**: o mesmo número de
  CRM aparece com UFs (e até nomes de empresa) completamente diferentes na
  base — ex.: CRM `3637` aparece com UF `SE` (o médico correto, Dr. Carlos
  Carvalho) mas também com `BA`, `AM`, `TO`, `RO`, `AL`, e nomes que nada têm
  a ver ("Decos Day Hospital Ltda", "HELOISA MOURAO DIEDERICHS") — reuso/erro
  de digitação de CRM em outras UFs. **Sempre casar CRM + UF do CRM juntos.**
- Um caso da lista de entrada veio sem UF no CRM ("Vitor Hugo Honorato
  Pereira — 6520", AL) — assumido `6520/AL` (único médico desse nome/CRM na
  lista); confirmar com quem passou a relação se a UF estiver incorreta.

## 5. Situação "pendente de análise"

Confirmado por amostragem real (`GROUP BY nom_situacao_pedido, ind_pendente_ped,
situacao_analise_grupo`, 180 dias) que `ind_pendente_ped = 'S'` é o flag correto
— agrupa os pedidos com `nom_situacao_pedido` em:

| `nom_situacao_pedido` (com `ind_pendente_ped = 'S'`) |
|---|
| Em análise |
| Pedido para análise |
| Prorrog/intercor em análise |
| Prorrog/intercor p/ análise |

Demais situações (`Autorizado`, `Negado`, `Cancelado` com `ind_pendente_ped = 'N'`)
já tiveram desfecho e **não** entram no filtro.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| Lista `(crm_solicitante, uf_crm_solicitante)` | CTE `medicos` | **parâmetro da demanda** — trocar pela lista de médicos de cada nova solicitação |
| `V1.ind_pendente_ped = 'S'` | WHERE | fixo — define "pendente de análise" |

Sem filtro de data: pedidos pendentes antigos também importam (indicam
represamento/esquecimento), então a janela não é limitada por padrão. Se o
volume crescer muito, adicionar `data_soliticao_seq >= ...` por performance.

## 7. Colunas de saída (Bloco 1 — 1 linha por pedido)

| Coluna | Significado |
|---|---|
| `uf` | UF do CRM do médico solicitante |
| `data_entrada` | Data de solicitação do pedido (`MIN` entre as sequências) |
| `num_pedido` | Número do pedido |
| `nome_paciente` | Nome do associado/paciente |
| `nome_medico` | Nome do profissional solicitante como gravado na base (pode ter variação de grafia) |
| `crm` | CRM do solicitante |
| `nome_medico_lista`, `especialidade` | Nome padronizado e especialidade vindos da lista de entrada (parâmetro) |
| `qtd_sequencias_pendentes` | Quantas sequências desse pedido estão pendentes (grão original da tabela) |

## 8. Resultado da execução (2026-08-07)

- **201 pedidos** distintos pendentes de análise / **1.053 sequências**
  pendentes no total, para os 33 médicos da lista.
- **24 dos 33 médicos** têm pelo menos 1 pedido pendente; **9 não têm nenhum
  pedido pendente no momento** (sem represamento atual): Bruno Fabrizio
  Ferreira da Silva, Fernanda Dallagnol, Matheus de Sá Torres, Matheus
  Guilhon Martelotta Peneda dos Santos, Mauricio Tarrago Viana, Renan Herbert
  Ferreira, Roberta Cavalcante Monteiro, Thiago Ferreira da Silva, Walter
  Farcks.
- Maiores volumes: **Jorge Henrique Carlos Aires (DF, 46 pedidos)**, **Diego
  Benone Santos Neto (SE, 20)**, **Jhefferson Brandão Breta (DF, 20)**,
  **Marcus Vinicius Santana Silva (DF, 18)**, **Pedro Leandro Cavalcante
  Ribeiro (DF, 14)**, **Thiago Alves Cerqueira (DF, 14)**.
- Extração completa (201 linhas) salva em
  `extracts\pedidos_pendentes_analise_33_medicos_2026-08-07.csv`.

## 9. Cuidados e limitações

1. **Reuso de CRM entre UFs**: ver §4 — nunca filtrar só por `crm_solicitante`.
2. **`nome_profissional_solicitante` tem variação de grafia/maiúsculas** (ex.:
   "Emilio Macedo Alves" vs "EMILIO MACEDO ALVES" vs "Fabiano Stumpf Lutz" vs
   "FABIANO STUMPT LUTZ" — note a troca F/T no sobrenome em alguns registros)
   e às vezes vem em branco (`NULL`) em sequências específicas do mesmo
   pedido — por isso o Bloco 1 usa `MAX(nome_profissional_solicitante)` para
   preencher com o valor não nulo mais "alto" alfabeticamente; para exibição
   ao usuário final, prefira `nome_medico_lista` (nome padronizado da lista
   de entrada).
3. **Grão pedido vs. sequência**: um pedido pendente pode ter várias
   sequências pendentes (`qtd_sequencias_pendentes` > 1); o Bloco 1 já
   consolida isso em 1 linha. Se a tratativa precisar do nível de sequência
   (ex.: saber qual item específico está parado), usar o Bloco 2 (comentado
   no `.sql`).
4. **Sem filtro de data**: pedidos muito antigos pendentes aparecem também —
   isso é intencional (evidencia represamento), mas pode surpreender quem
   espera só pedidos recentes.

## 10. Como usar numa demanda

1. Trocar a lista de `(crm_solicitante, uf_crm_solicitante, nome, especialidade)`
   na CTE `medicos` pela relação de médicos da nova demanda (sempre separando
   número do CRM e UF antes de montar a lista).
2. Rodar o Bloco 1 para a lista consolidada por pedido (uso direto na
   tratativa); descomentar o Bloco 2 se precisar do detalhe por sequência.
3. Cruzar `num_pedido` com `bronze.ts_autorizacao_item`/`ts_autorizacao_sequencia`
   se for necessário saber qual item/procedimento está represado.

## 11. Referências relacionadas

- `prata\ts_v1_autorizacao.md` — estrutura completa da tabela-fonte
- `queries\autorizacao_por_cbo_solicitante.md` — outro recorte por especialidade do solicitante (CBO, não CRM)
- `queries\pedidos_regulados_por_usuario.md` — auditoria por usuário regulador (ótica do analista, não do solicitante)
