---
name: detalhamento-assistencial-conveniada
description: Gera o estudo/relatório de "Detalhamento Assistencial" de uma conveniada (frequências de utilização e % de despesa por tipo de evento assistencial) a partir do Athena, publicado como artifact HTML no layout institucional GEAP. Use quando o usuário pedir um detalhamento assistencial, análise de sinistralidade por tipo de evento, ou um estudo NIS de uma conveniada específica.
---

# Detalhamento Assistencial de Conveniada

Processo validado em 2026-08-12 contra o relatório de referência "NIS - Detalhamento
Assistencial - Terracap" (conveniada 492, maio/2025 a fevereiro/2026, 2.074 vidas).
Gera um estudo do perfil de utilização e da distribuição de despesa assistencial de
uma conveniada, publicado como artifact HTML no layout institucional GEAP (mesmo
padrão de documento NIS: letterhead, Responsável/Gerente/Assunto/Objetivo, seções
com gráficos e tabelas, conclusão).

## 1. Dados de entrada obrigatórios (coletar da solicitação)

| Parâmetro | Descrição |
|---|---|
| `nroconveniada` | Código da conveniada (`prata.conveniada.nroconveniada`) |
| Período de análise | Intervalo de `anomes` (AAAAMM), ex. 202505 a 202602 |
| Total de vidas na data-base | Vidas na conveniada no último mês do período — **informado na solicitação, nunca calculado** |
| Vidas na APS (se houver) | Se não informado, tratar como "não possui" — não inventar |

Se qualquer um desses quatro faltar, perguntar ao usuário antes de rodar as queries
— não assumir valores.

## 2. Fonte de dados, join e regra de valor/frequência

```
prata.faturamento_consolidado F
  JOIN prata.faturamento_eventos E
    ON F.nrogsp = E.nrogsp AND F.nrofolha = E.nrofolha AND F.nroitem = E.nroitem
WHERE F.nroconveniada = :nroconveniada
  AND F.anomes BETWEEN :anomes_ini AND :anomes_fim
```

- **Valor**: sempre `F.vlrcalculado`, nunca valor bruto/informado. Todo resultado é
  **% de representatividade**, nunca valor absoluto em R$.
- **Frequência — regra geral** (todos os itens exceto terapias):
  `SUM(F.qtdpaga) / total_vidas_informado` (o total de vidas é o número fixo da
  solicitação, não uma contagem de beneficiários com evento).
- **Frequência — terapias**: `SUM(F.qtdpaga) / COUNT(DISTINCT F.idcliente)`, contando
  **apenas quem utilizou** (não o total de vidas). Mesma regra vale por subgrupo
  dentro de terapias (denominador = distintos daquele subgrupo).
- Campos-chave usados ao longo do estudo: `vlrcalculado`, `qtdpaga`, `idcliente`,
  `tpoevento` (de `faturamento_eventos`), `num_pedido` (de `faturamento_eventos`),
  `nmesubgrpsip`, `nmeservico`, `tpointernacao_fat`, `tpointernacao_reg`, `anomes`,
  `nroconveniada`.

O template SQL completo e comentado está em
`queries/sql/detalhamento_assistencial_conveniada.sql` — usar como base, ajustando
os três parâmetros (`nroconveniada`, janela de `anomes`, total de vidas). A
documentação completa da metodologia (com a comparação numérica contra o relatório
de referência) está em `queries/detalhamento_assistencial_conveniada.md` — ler antes
de rodar, principalmente a seção "Validação contra o relatório de referência", que
explica os dois pontos onde este método diverge deliberadamente de relatórios legados
(ver seção 4 abaixo).

## 3. Estrutura do relatório (itens mínimos, nesta ordem)

1. **Letterhead** — logo GEAP Saúde (asset em `assets/geap-saude-logo.png` deste
   skill, embutir como `data:image/png;base64,...`) + linha organizacional à
   direita ("NIS – Núcleo de Informações em Saúde", "Coordenação de Atenção
   Primária em Saúde – CAP", "Gerência de Atenção Integral à Saúde – GIS",
   "Diretoria Assistencial – DIRAS").
2. **Cabeçalho do documento** — título com conveniada, campos
   `Responsável Técnico:`, `Gerente:`, `Assunto:` (formato: "Análise das despesas
   assistenciais do contrato da <CONVENIADA> (<período por extenso>)"), e um
   cartão com Conveniada / Período / Vidas na data-base / Vidas na APS.
   Perguntar ao usuário quem é o responsável técnico e o gerente se não houver
   um valor já estabelecido para o time — não inventar nomes.
3. **Objetivo** — parágrafo curto: "Atendendo à solicitação [...], o presente
   relatório tem como objetivo apresentar o detalhamento das despesas
   assistenciais relacionadas ao contrato da <CONVENIADA>, no período de
   <período>, permitindo a análise do perfil de utilização dos serviços de
   saúde."
4. **Despesas Assistenciais** (panorama geral) — tabela + gráfico de barras
   horizontais com `tpoevento` × % de `vlrcalculado`, ordenado decrescente,
   linha de Total Geral. Parágrafo citando os 3-4 principais grupos e seu
   percentual somado.
5. **Consultas** — abrir em Consulta Eletiva / Consulta de Urgência / Consulta
   Total (frequência = média por vida), gráfico de 3 colunas verticais.
6. **Exames** — abrir por subgrupo macro **Patologia / Imagem / Análises
   Clínicas / Outros** (não usar `nmesubgrpsip` fino demais — ver regra de
   classificação na seção 4) + Total, gráfico de colunas verticais (5 barras,
   cabe bem em vertical). Nunca exibir quantidade paga bruta — só frequência.
7. **Terapias** — dois grupos: **Terapias exceto TEA** e **Terapias – TEA**.
   Cada grupo: parágrafo com frequência média por beneficiário acompanhado +
   representatividade, gráfico por `nmesubgrpsip` (frequência = sessões do
   subgrupo / beneficiários distintos do subgrupo) + barra de Total ao final.
   Nunca exibir contagem bruta de sessões — só frequência. Incluir a lista de
   códigos de serviço específicos de TEA e a nota de possível subnotificação
   (ela é conteúdo do estudo, não uma "nota metodológica" sobre a query — pode
   ficar).
8. **Internações** — usar **sempre `num_pedido`** (nunca "autorização" — o
   termo correto no texto e nos títulos de gráfico é "pedido(s)"). Cada
   `num_pedido` distinto dentro de `tpoevento = 'Internação'` é uma internação.
   Taxa de internação = internações / total de vidas × 100. Gráfico por tipo
   (`tpointernacao_fat`, com fallback em `tpointernacao_reg`) + Total.
9. **Itens adicionais conforme representatividade** — abrir outros grupos do
   panorama geral que tenham posição de destaque (tipicamente entre os 4-6
   primeiros) e ainda não cobertos pelos itens acima. No caso validado:
   **Materiais e Medicamentos** (top 5 itens nomeados por `nmeservico`, %
   sobre o total do próprio grupo, excluindo da lista nomeada os itens sem
   `nmeservico` preenchido) e **Oncologia** (tabela por `nmesubgrpsip`
   macro do grupo Oncologia completo, mais uma segunda tabela restrita aos
   subgrupos de medicamento — ver regra na seção 4). Adaptar a escolha dos
   itens adicionais à conveniada em análise.
10. **Conclusão** — síntese com os números-chave (não repetir tudo, resumir
    os 3-4 grupos principais, internação, exames, terapias, item adicional
    de maior peso). **Nunca** incluir instruções de próximos passos.
11. **Rodapé** — uma linha de fonte/metodologia (tabelas usadas, regra de
    valor e frequência) — isso é citação de fonte, não uma "nota
    metodológica" de ressalva, então pode ficar.

**Não incluir "notas metodológicas"** (caixas de ressalva explicando
divergências, limitações de dados etc.) dentro do corpo do relatório — isso
já foi pedido explicitamente pelo usuário. Se uma divergência de metodologia
precisar ser registrada, ela vai no `.md` de documentação da query
(`queries/detalhamento_assistencial_conveniada.md`), não no relatório.

## 4. Regras de classificação validadas (não reinventar)

- **Painel geral usa `tpoevento` puro** — decisão confirmada com o usuário.
  `tpoevento = 'Internação'` inclui todos os itens da guia de internação
  (diárias, materiais, medicamentos, OPME, exames feitos durante a estadia),
  então a representatividade de Internação fica maior, e a de Materiais e
  Medicamentos/OPME isolados menor, do que em relatórios legados que
  reclassificam item a item. **Não** tentar "corrigir" isso sem confirmar
  com o usuário de novo.
- **Exames — macro-categorias**: usar a regra `CASE` de
  `queries/aws_tipo_exames.md` (baseada em `nmesubgrpsip`) para classificar
  cada linha como `Patologia`, `Imagem`, `Analises Clinicas` ou `Outros`.
  Validado: reproduz a ordem e a magnitude do gráfico de referência
  (Patologia ≈ 36-38, Imagem ≈ 3-4, Análises Clínicas ≈ 3, Outros ≈ 1, por
  vida). Não usar os ~40 subgrupos finos direto no gráfico — fica ilegível
  e não é o padrão do relatório GEAP.
- **Terapias — TEA vs exceto TEA**: `tpoevento` já vem segmentado nesses dois
  valores; não é necessário aplicar a lista de ~6 códigos de serviço na
  query (ela já reflete essa classificação na origem). A lista de códigos
  é citada no relatório apenas como informação de apoio/rastreabilidade.
- **Internações — tipo**: `COALESCE(NULLIF(tpointernacao_fat,''), tpointernacao_reg)`.
  Uma fração pode ficar "Não informado" — mostrar como categoria normal do
  gráfico, sem nota explicativa.
- **Materiais e Medicamentos**: ranking por `nmeservico`, excluindo da lista
  nomeada os itens com `nmeservico` nulo (mas o valor desses itens continua
  no total do grupo).
- **Oncologia — medicamentos**: a tabela "Detalhamento de Medicamentos
  Oncológicos" usa **só** os `nmesubgrpsip` de medicamento/protocolo
  (`MEDICAMENTO ANTINEOPLÁSICO INTRAVENOSO`, `MEDICAMENTO ANTINEOPLÁSICO
  ORAL`, `MEDICAMENTO COADJUVANTE EM ONCOLOGIA`, `Quimioterapia`,
  `Radioterapia`), com % recalculado sobre a soma **desse subconjunto** —
  não sobre o total de Oncologia (que também tem Material/OPME/Taxas). Essa
  é a regra que bateu quase exatamente com o relatório de referência
  (diferenças < 0,3 p.p.).

## 5. Forma do gráfico — regra de decisão

Aplicar a qualquer item do relatório, não só aos already-known:

- **Barras horizontais** (`.hbar-row`, rótulo à esquerda, barra, valor à
  direita) quando a categoria tem **mais de ~6-7 itens** e/ou **rótulos
  longos** (ex.: "Terapia renal substitutiva", "Radiologia
  intervencionista", "Não informado"). É o formato usado no panorama geral
  de Despesas Assistenciais e deve ser reaproveitado sempre que uma lista
  ficar grande — vertical com muitas colunas colide rótulo e fica ilegível,
  inclusive quando exportado/impresso em formato Word.
- **Colunas verticais** (`.vbars`) apenas quando há poucas categorias (até
  ~5-6) e rótulos curtos — ex.: Consultas (3), Exames macro (5), Terapias
  TEA (5).
- Em qualquer um dos dois formatos, a barra de "Total" fica **por último**
  na lista/sequência (não ordenada por valor) e usa uma cor neutra
  (`is-total`, cinza/muted) para se distinguir das categorias.

## 6. Publicação

Gerar o relatório como artifact HTML (skill `dataviz` + `artifact-design` para
o styling, tema claro/escuro, paleta) e publicar com `Artifact`. Reaproveitar o
arquivo/URL do artifact já publicado quando o pedido for para **atualizar** um
estudo existente na mesma conversa ou apontado pelo usuário; criar um novo
apenas para uma conveniada/estudo diferente.

## 7. Assets

- `assets/geap-saude-logo.png` — logo GEAP Saúde extraído do documento de
  referência, para o letterhead. Embutir como base64 inline no HTML do
  artifact (`data:image/png;base64,...`).
