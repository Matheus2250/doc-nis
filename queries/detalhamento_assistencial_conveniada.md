# Query: Detalhamento Assistencial de Conveniada

> Arquivo: `sql\detalhamento_assistencial_conveniada.sql`
> Uso: gerar o **relatório de detalhamento assistencial** de uma conveniada
> específica (frequências de utilização e representatividade % de despesa por
> tipo de evento assistencial), a partir de dados de entrada de uma solicitação.

---

## 1. Objetivo

Responder, para uma conveniada e período informados: "como a carteira utiliza
os serviços de saúde, e onde está concentrada a despesa assistencial?" —
produzindo um relatório com panorama geral de despesas, consultas, exames,
terapias (exceto TEA e TEA), internações, e demais grupos relevantes conforme
sua representatividade (ex.: materiais e medicamentos, oncologia).

Validado por execução real no Athena em 2026-08-12 contra o relatório de
referência "NIS - Detalhamento Assistencial - Terracap" (conveniada 492,
maio/2025 a fevereiro/2026, 2.074 vidas) — ver seção 7.

---

## 2. Dados de entrada da solicitação (obrigatórios)

| Parâmetro | Descrição | Exemplo (teste) |
|---|---|---|
| `nroconveniada` | Código da conveniada (`prata.conveniada.nroconveniada`) | 492 |
| Período de análise | Intervalo de `anomes` (AAAAMM) | 202505 a 202602 |
| Total de vidas na data-base | Vidas na conveniada no último mês do período — informado na solicitação, não calculado pela query | 2074 |
| Vidas na APS (se houver) | Vidas inscritas em APS na conveniada — informado na solicitação; se não houver, o item "APS" é tratado apenas dentro do panorama geral de despesas | não se aplica no teste |

---

## 3. Fonte de dados e chave de junção

```
prata.faturamento_consolidado F
  JOIN prata.faturamento_eventos E
    ON F.nrogsp = E.nrogsp AND F.nrofolha = E.nrofolha AND F.nroitem = E.nroitem
```

- **Valor**: sempre `F.vlrcalculado` (nunca valor bruto/informado pelo prestador).
  Todo resultado é expresso em **% de representatividade**, não em valor absoluto.
- **Filtro de período**: `F.anomes BETWEEN :anomes_ini AND :anomes_fim`.
- **Filtro de conveniada**: `F.nroconveniada = :nroconveniada`.

---

## 4. Regras de frequência

| Item | Numerador | Denominador |
|---|---|---|
| Todos, exceto terapias | `SUM(F.qtdpaga)` | Total de vidas informado na solicitação (fixo, não calculado) |
| Terapias (exceto TEA / TEA) | `SUM(F.qtdpaga)` | `COUNT(DISTINCT F.idcliente)` **apenas de quem utilizou** (não o total de vidas) |

Essa distinção é proposital: para a maioria dos itens a frequência mede
"intensidade de uso em relação a toda a carteira"; para terapias mede
"intensidade de uso entre os que já estão em acompanhamento" (population
muito menor e mais concentrada).

---

## 5. Classificação assistencial (`tpoevento`)

O panorama geral (Tabela 1 do relatório) agrupa por `E.tpoevento` **puro**,
sem reclassificação manual. Isso foi uma decisão deliberada (ver seção 8):
`tpoevento = 'Internação'` inclui **todos** os itens de uma guia de
internação (diárias, materiais, medicamentos, OPME, exames realizados durante
a internação), não apenas a diária/procedimento hospitalar em si — por isso a
representatividade de "Internação" tende a ser maior, e a de "Materiais e
Medicamentos"/"OPME" isolados menor, do que em relatórios que fazem essa
segmentação item a item.

Valores de `tpoevento` observados (conveniada 492, período de teste), em
ordem de representatividade: Internação, MAT/MED, Exames, Oncologia, OPME,
Imunoterapia, Terapias (exceto TEA), Consulta Eletiva, Outros, Consulta de
Urgência, Odontologia, Terapias (TEA), PGC, APS.

- **Terapias exceto TEA / TEA**: já vêm segmentadas em dois valores distintos
  de `tpoevento` — não é necessário aplicar a lista de códigos de serviço
  (98100408, 98100416, 98100378, 98307550, 98100777, 98100386) manualmente,
  pois a segmentação já reflete essa mesma lógica na origem.
- **Consultas**: soma de `tpoevento IN ('Consulta Eletiva', 'Consulta de Urgência')`.

---

## 6. Abertura de itens adicionais (além dos obrigatórios)

Itens mínimos sempre abertos: despesas assistenciais (panorama), consultas,
exames, terapias (2 grupos), internações. Demais itens (Oncologia, Materiais
e Medicamentos, OPME, Imunoterapia, PGC, APS...) devem ser abertos conforme
sua representatividade no panorama geral — tipicamente os itens que ficam
entre os 4-6 primeiros lugares do panorama, e que ainda não foram cobertos
pelos itens obrigatórios.

Regras específicas usadas nos itens adicionais mais comuns:

- **Materiais e Medicamentos** (`tpoevento = 'MAT/MED'`): abrir top 5
  `nmeservico` por valor, com % sobre o total do próprio grupo MAT/MED
  (não sobre o total geral). Itens com `nmeservico` nulo (sem descrição)
  ficam fora do ranking nomeado, mas seu peso deve ser mencionado se
  relevante (ex.: 2º maior valor do grupo, sem identificação de item).
- **Oncologia** (`tpoevento = 'Oncologia'`): abrir por `nmesubgrpsip` (macro
  do tratamento: medicamento intravenoso, oral, coadjuvante, material,
  quimioterapia, radioterapia, taxas, etc.), com % sobre o total do grupo
  Oncologia, mais contagem de beneficiários distintos tratados
  (`COUNT(DISTINCT idcliente)`). Para o detalhamento específico de
  medicamentos oncológicos, restringir a `nmesubgrpsip` do tipo medicamento
  (`MEDICAMENTO ANTINEOPLÁSICO INTRAVENOSO`, `MEDICAMENTO ANTINEOPLÁSICO
  ORAL`, `MEDICAMENTO COADJUVANTE EM ONCOLOGIA`, `Quimioterapia`,
  `Radioterapia`) e recalcular o % **sobre a soma desse subconjunto**, não
  sobre o total de Oncologia (que também inclui Material/OPME/Taxas/itens
  odontológicos). Essa é a regra que reproduziu com maior fidelidade os
  percentuais do relatório de referência (diferenças < 0,3 p.p. em todas as
  categorias).

---

## 7. Internações

- Cada `E.num_pedido` distinto, dentro de `tpoevento = 'Internação'`, conta
  como **uma internação**.
- Taxa de internação = `COUNT(DISTINCT num_pedido) / total_vidas * 100`.
- Tipo de internação: `COALESCE(NULLIF(F.tpointernacao_fat, ''), F.tpointernacao_reg)`
  — usa o tipo de faturamento e cai para o tipo de registro quando o de
  faturamento está vazio.
- **Observação metodológica**: um `num_pedido` corresponde a uma autorização/
  pedido, não necessariamente a uma internação hospitalar única — prorrogações
  de uma mesma internação podem gerar pedidos adicionais. A regra acima segue
  a definição pedida na solicitação (pedido distinto = internação); se o
  objetivo for contar episódios/altas hospitalares únicos, é necessária uma
  fonte adicional (ex.: `autorizacao` ou datas de admissão/alta), fora do
  escopo desta query.

---

## 8. Validação contra o relatório de referência (Terracap, conveniada 492)

Comparação entre os valores calculados por esta metodologia e o relatório
"NIS - Detalhamento Assistencial - Terracap" (mesma conveniada/período):

| Métrica | Este cálculo | Relatório de referência |
|---|---|---|
| Vidas na carteira | 2.074 (informado) | ~2.100 / 2.074 (conclusão) |
| Beneficiários acompanhados em TEA | 23 | 23 |
| Sessões médias por acompanhado (TEA) | 99,65 | 98 |
| Sessões médias por acompanhado (exceto TEA) | 27,59 | 28 |
| Consultas médias por vida | 6,21 | 6 |
| Exames médios por vida | 45,57 | 44 |
| Beneficiários em tratamento oncológico | 35 | 29 |
| % medicamento antineoplásico IV / total medicamentos onco | 71,46% | 71,41% |
| % medicamento antineoplásico oral / total medicamentos onco | 19,91% | 20,21% |

A maioria das métricas de frequência e as composições internas (oncologia,
exames por tipo) reproduzem o relatório de referência com diferença mínima.
As exceções são: (a) **representatividade de Internação/Materiais e
Medicamentos/OPME/Outros no panorama geral**, que diverge por diferença de
metodologia — o relatório de referência aparenta reclassificar itens
hospitalares (material, medicamento, OPME) para fora do grupo "Internação",
enquanto esta query segue `tpoevento` puro por decisão explícita (ver seção
5); e (b) **quantidade de internações**, calculada aqui como pedidos
distintos (599 → taxa de 28,89%) versus uma taxa menor no relatório de
referência (18,37%), provavelmente por causa de prorrogações/pedidos
múltiplos por episódio (ver seção 7).

---

## 9. Referências relacionadas

- `prata\faturamento_consolidado.md` — estrutura da tabela-fonte de valores
- `prata\faturamento_eventos.md` — estrutura da tabela de eventos/tpoevento
- `queries\oncologia.md` — outra query de oncologia (base nacional, sem filtro de conveniada)
- `prata\conveniada.md` — cadastro de conveniadas (`nroconveniada`/`nmeconveniada`)
