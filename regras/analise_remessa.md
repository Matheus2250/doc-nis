# Regra: Análise de Remessa

> Demanda **recorrente**. Registrada em 2026-08-07. Os 3 arquivos-modelo já
> foram recebidos e analisados (query base, planilha real do prestador,
> planilha modelo) — ver §2 para os achados confirmados em cada um.

---

## 1. Contexto

Um prestador contesta uma remessa/protocolo de pagamento e envia uma planilha
com os números que ele próprio controla (protocolo, remessa, lote ou guia) e o
valor que ele entende devido. A demanda é reconciliar essa planilha do
prestador contra a base SIGEAP/TMS (Athena, `prd.predicta`) e devolver uma
planilha de análise mostrando, por protocolo/remessa/lote/guia do prestador, qual
é a situação, o valor aprovado, a glosa e o histórico de recurso do lado
GEAP — para dar resposta objetiva ao prestador.

## 2. Entradas (3 arquivos por execução) — confirmado com exemplo real

Exemplo usado para validar a regra: prestador **4040775 — Santa Casa de
Misericórdia da Bahia**.

### 2.1 Query base

`documentação\regras\sql\analise_remessa_query_base.sql` — reconciliação
TMS × SISGEAP (evolução de `queries\remessa_reconciliacao_tms_sisgeap.md`,
com `Recurso_Consolidado` fundindo recurso visto pelo SISGEAP e pelo TMS numa
única chave). **Parâmetro a trocar a cada execução, em 2 pontos**:
`c.cod_prestador IN ('4040775')` (CTE `TS`, string) e
`F.Nrocontratado IN (4040775)` (CTE `SISGEAP`, inteiro).

Validada via `EXPLAIN` e executada de ponta a ponta no Athena em 2026-08-07
para o prestador 4040775. **Custo**: mesmo filtrando por 1 contratado, a
query escaneia ~10-11 GB (as CTEs de apoio — `Recurso_TMS`, `Devolvidas`,
os `LEFT JOIN` de enriquecimento no SELECT final — não são filtradas por
contratado antes do join) — rodar fora de horário de pico se possível, ou
considerar filtrar essas CTEs por contratado também em execuções futuras.

Saída: 30 colunas — `Nrocontratado`, `nmecontratado`, `nroprotocolo`,
`Nrolote`, `nrolotecontratado`, `nrogspcontratado`, `NroGsp`, `Dtaentrada`,
`DtaQuitada`, `VlrInformado`, `VlrCalculado`, `Glosa`, `Situacao_Sisgeap`,
`SituacaoTMS`, `Tem_Recurso`, `Qtd_Recursos`, `Validacao`, `NroGspRecurso`,
`RemessaRecurso`, `NroProtocolo_Rec`, `Situacao_Rec_SISGEAP`,
`Situacao_Rec_TMS`, `dtaentrada_ReC`, `DtaQuitada_Rec`, `VlrInformado_Rec`,
`VlrCalculado_Rec`, `VlrGlosa_Rec`, `Fonte_Principal`, `dt_devolucao`,
`obs_devolucao`.

### 2.2 Planilha do prestador — estrutura real confirmada

Exemplo: `4040775 - Santa Casa de Misericordia da Bahia.xlsx`, **2 abas**:

| Aba | Linhas | Protocolos distintos | Observação |
|---|---|---|---|
| `Remessa Devolvida` | 1.938 | 108 | sem "recurso" no nome → tratar como **primeira apresentação** |
| `Recurso não enviado 2023 e 2024` | 2.837 | 427 (409 remessas) | nome explícito → **recurso** |

Colunas (iguais nas 2 abas, A-H):

| Col | Campo | Preenchida? |
|---|---|---|
| A | Número do Contratado | sim |
| B | Nome do Contratado | sim |
| C | Número do Protocolo | sim (100%) |
| D | Número da Remessa | quase sempre (97-100%) |
| E | Número da Guia GEAP | **vazia em 100% das linhas observadas** — não contar com ela |
| F | Valor Informado | sim |
| G | Primeira Apresentação (flag) | **vazia em 100% das linhas observadas** |
| H | Recurso/Revisão (flag) | **vazia em 100% das linhas observadas** |

**Achados importantes**:

1. As colunas G/H (flag "Primeira Apresentação"/"Recurso/Revisão") **existem
   no layout mas não são preenchidas na prática** pelo prestador. **Não
   depender delas.**
   > ⚠️ **Correção (2026-08-10)**: também **não usar o nome da aba** como
   > parâmetro para classificar primeira apresentação × recurso — um
   > prestador pode nomear a aba de forma inconsistente ou ambígua, e o nome
   > não é um dado confiável. A classificação correta é **por busca, não por
   > aba**: ver §6 (busca em cascata — primeiro como primeira apresentação,
   > se não encontrado então como recurso). O nome da aba de origem pode
   > ainda aparecer em `OBSERVAÇÃO` como contexto, mas nunca como critério.
2. A planilha do prestador é enviada **no nível de item** (várias linhas por
   protocolo/remessa), não no nível de protocolo: no exemplo, 1.938 linhas
   para 108 protocolos (~18 linhas/protocolo) e 2.837 linhas para 427
   protocolos (~6,6 linhas/protocolo).
3. **`Valor Informado` (coluna F) é por item — usar `SUM(F)` por protocolo**:
   a hipótese inicial (de que o valor viria repetido/denormalizado por
   protocolo) **foi descartada** após checar mais exemplos — a maioria dos
   protocolos tem valores distintos por linha (itens diferentes), e o `SUM`
   por protocolo bateu exatamente com o valor do lado GEAP na validação real
   (ex.: protocolo 157968845 → `SUM(F)` = R$ 4.723,16 = `VALOR INFORMADO` da
   base GEAP para o mesmo protocolo). O caso isolado com 13 linhas idênticas
   (R$ 363,32 cada) era só um protocolo com 13 itens de mesmo valor unitário
   — coincidência, não regra. **Usar sempre `SUM(F)` por protocolo/remessa**
   para `VLRINFORMADO PELO PRESTADOR`; ainda assim, conferir o resultado
   contra `VALOR INFORMADO` (base GEAP) quando ambos existirem — divergência
   grande sinaliza chave de agregação errada.

### 2.3 Planilha modelo de análise — estrutura real confirmada

`PLANILHA MODELO - ANALISE REMESSAS_CONTAS DE PRESTADORES 2.xlsx`, **3 abas**:

| Aba | Papel |
|---|---|
| `BASE DADOS COMPLETA PRESTADOR` | Recebe o resultado bruto (colar) da query base — **layout de colunas não fixo** no arquivo modelo (a aba estava vazia na cópia analisada); usar os nomes de coluna que a própria query base retorna (§2.1) |
| `DINAMICA` | Tabela dinâmica — **não precisa ser preenchida/atualizada** |
| `ANALISE NIS-INADIMPLÊNCIA` | Aba de análise final — **25 colunas confirmadas, A a Y**, ver §3 |

## 3. Layout confirmado da aba "Análise" (25 colunas, A→Y)

| # | Col | Coluna |
|---|---|---|
| 1 | A | `NROCONTRATADO` |
| 2 | B | `NMECONTRATADO` |
| 3 | C | `NROPROTOCOLO/REMESSA/LOTE` |
| 4 | D | `VLRINFORMADO PELO PRESTADOR` |
| 5 | E | `OBSERVAÇÃO` |
| 6 | F | `DATA ENTRADA` |
| 7 | G | `SITUAÇÃO GEAP <dd/mm/aaaa>` — data da execução da análise no próprio nome da coluna |
| 8 | H | `SITUAÇÃO TMS <dd/mm/aaaa>` |
| 9 | I | `DTA_DEVOLUCAO` |
| 10 | J | `OBS_DEVOLUCAO` |
| 11 | K | `DTA_QUITADA` |
| 12 | L | `VALOR INFORMADO` |
| 13 | M | `VALOR APROVADO` |
| 14 | N | `VALOR GLOSA` |
| 15 | O | `% GLOSA` |
| 16 | P | `TEMRECURSO` |
| 17 | Q | `LOTE RECURSO` |
| 18 | R | `REC _ DTAENTRADA` |
| 19 | S | `REC _ SITUAÇÃO GEAP <dd/mm/aaaa>` |
| 20 | T | `REC _ SITUAÇÃO TMS <dd/mm/aaaa>` |
| 21 | U | `REC _ DTAQUITADA` |
| 22 | V | `REC _ VALOR INFORMADO` |
| 23 | W | `REC _ VALOR APROVADO` |
| 24 | X | `REC _ VALOR GLOSA` |
| 25 | Y | `REC _ % GLOSA` |

**Atenção**: as colunas G, H, S, T levam a **data em que a análise foi
feita** no próprio cabeçalho (ex.: `SITUAÇÃO GEAP 04/08/2026` no exemplo
real). Atualizar essa data a cada execução.

## 4. Processo

1. Rodar a **query base** (§2.1) trocando `Nrocontratado`/`cod_prestador`
   nas 2 ocorrências → colar o resultado bruto na aba **BASE DADOS COMPLETA
   PRESTADOR** (sem tratamento — grão pedido/protocolo já vem agregado pela
   própria query, uma linha por combinação de GSP/lote/situação/recurso).
2. Para **cada aba** da planilha do prestador:
   a. Detectar qual coluna da planilha do prestador corresponde a qual campo
      de identificação da Base Geral (ver §5) — protocolo, remessa/lote
      **ou guia** (`NroGsp`/`nrogspcontratado`) — a análise pode ocorrer por
      qualquer um desses, não só protocolo/remessa.
   b. Agrupar a planilha do prestador pela chave identificada: `SUM` de
      `Valor Informado` — ver §2.2 achado 3 — para chegar em 1 linha por
      protocolo/remessa/lote/guia (colunas 1-4 da Análise).
   c. Para cada linha agregada, buscar na Base Geral **em cascata** (§6,
      sem olhar o nome da aba): primeiro como primeira apresentação; se não
      encontrado, então como recurso; se não encontrado em nenhum dos dois,
      marcar como não localizado. Preencher as colunas 5+ conforme o
      resultado da busca.
3. Qualquer ambiguidade, protocolo sem correspondência na Base Geral, ou
   decisão tomada na hora **vai para a coluna `OBSERVAÇÃO`** — a entrega não
   deve travar por exceção.

## 5. Detecção do campo de correspondência (prestador × base)

Testar a coluna numérica do prestador (protocolo, remessa/lote **ou guia** —
a análise pode ocorrer por qualquer um desses) contra os campos candidatos
da Base Geral, na ordem:

| Campo candidato na Base Geral (query base) | Sinônimos comuns na planilha do prestador |
|---|---|
| `Nrolote` | Lote, Nº Lote, Número da Remessa |
| `nroprotocolo` | Protocolo, Nº Protocolo, Número do Protocolo |
| `nrolotecontratado` | Lote do Prestador, Nosso Lote |
| `nrogspcontratado` | GSP do Prestador, Guia do Prestador |
| `NroGsp` | GSP, Nº GSP, Número da Guia GEAP, Guia |

Usar o campo com maior taxa de correspondência como chave; registrar em
`OBSERVAÇÃO` se mais de um campo bater plausivelmente ou se a taxa de match
for baixa (planilha do prestador pode ter protocolos de outro contratado por
engano, ou não localizados na base — ainda listar a linha, com observação).
Quando o prestador informa **guia** diretamente (`NroGsp`), essa é a chave
mais precisa (1:1) — preferir sobre protocolo/lote quando disponível.

## 6. Busca em cascata: primeira apresentação → recurso (não usar nome da aba)

> ⚠️ **Correção de regra (2026-08-10)**: a versão anterior classificava a
> linha como "primeira apresentação" ou "recurso" **pelo nome da aba** do
> prestador. Isso foi abandonado — o nome da aba não é confiável (ambíguo,
> inconsistente entre prestadores) e a análise deve funcionar igual
> independentemente de como o prestador nomeou a aba, ou mesmo se protocolos
> de primeira apresentação e de recurso vierem misturados na mesma aba.
>
> A classificação agora é feita **por busca, em cascata, para cada linha**
> (protocolo/remessa/lote/guia), nesta ordem.

> ⚠️ **Correção adicional (2026-08-10)**: quando a planilha do prestador traz
> **mais de uma coluna de identificação** (ex.: `Número do Protocolo` **e**
> `Número da Remessa` na mesma linha — caso real da Santa Casa de
> Misericórdia da Bahia), **não misturar/unir os valores das colunas numa
> busca só**. Isso pode puxar linhas da Base Geral que não têm relação real
> com o protocolo em questão (um valor de remessa pode coincidir por acaso
> com o de outro protocolo/guia) e **inflar `SUM`/duplicar valor** no
> resultado. A regra correta é uma **cascata de campos**, executada nesta
> ordem — **um campo por vez, cascata completa (passo 1 + passo 2) antes de
> passar ao próximo**:
>
> 1. **Buscar primeiro pela 1ª coluna de identificação** que a planilha do
>    prestador trouxer (ordem de prioridade: Protocolo → Remessa/Lote →
>    Guia — mesma ordem do §5). Rodar os passos 1 e 2 abaixo **só com o
>    valor dessa coluna**.
> 2. **Se não encontrar nada com essa coluna** (nem como primeira
>    apresentação, nem como recurso), **então** repetir os mesmos passos 1 e
>    2 com a **próxima coluna de identificação** disponível na planilha do
>    prestador (ex.: Remessa, se a busca por Protocolo não achou nada).
> 3. Continuar para as colunas seguintes (ex.: Guia) até achar um match ou
>    esgotar as colunas disponíveis.
> 4. **O primeiro campo que encontrar algo "vence" e para a busca** — nunca
>    combinar o resultado de dois campos diferentes na mesma linha da
>    Análise. Registrar em `OBSERVAÇÃO` qual campo foi usado (ex.:
>    "Localizado como primeira apresentação (busca por Remessa)"), para dar
>    rastreabilidade de qual coluna resolveu cada linha.

Dentro da busca por **um único campo** (§5), os passos são:

1. **Buscar primeiro como primeira apresentação**: procurar o(s) valor(es)
   do campo diretamente em `nroprotocolo`, `Nrolote`, `nrolotecontratado`,
   `nrogspcontratado` ou `NroGsp` da Base Geral.
   - **Encontrado** → linha é primeira apresentação. Preencher todas as 25
     colunas a partir do match; se `TEMRECURSO = S`, o bloco `REC _*`
     também vem preenchido (a Base Geral já traz isso na mesma linha,
     vinda da query base). Parar aqui — não precisa buscar como recurso
     nem testar as próximas colunas de identificação.
2. **Se não encontrado no passo 1 (para este campo), buscar como recurso**:
   procurar o(s) mesmo(s) valor(es) dentro dos campos concatenados
   `NroProtocolo_Rec`, `RemessaRecurso` e `NroGspRecurso` da Base Geral
   (cada um pode ter múltiplos valores separados por `' | '` — testar
   pertencimento em cada valor da lista, não igualdade direta da string
   inteira).
   - **Encontrado** → linha é um recurso vinculado a outra guia. Preencher
     apenas colunas 1-5 (referência/observação) + 18-25 (`REC _*`) a partir
     da linha da Base Geral onde o match ocorreu; colunas 6-17 ficam em
     branco. `OBSERVAÇÃO`: "Localizado como recurso (busca por
     <campo> — vinculado à guia original, ver REC_*)".
3. **Se não encontrado em nenhum passo, para nenhum dos campos
   disponíveis** → preencher apenas colunas 1-4 (referência do prestador);
   `OBSERVAÇÃO`: "Não localizado na base geral (testado: <lista de campos>;
   nem como primeira apresentação, nem como recurso, em nenhum campo)".

**Nota sobre o caso real já validado** (Santa Casa de Misericórdia da Bahia,
prestador 4040775, 2026-08-07): a antiga "aba de recurso" ("Recurso não
enviado 2023 e 2024") listava, na prática, protocolos de guias **originais**
— o passo 1 (primeira apresentação) já os encontrava diretamente via
`nroprotocolo`/`Nrolote` (292 de ~427 linhas bateram assim), e o passo 2
(busca em `REC _*`) não teve nenhum match para essa aba. Isso é esperado e
consistente com a busca em cascata: quando o passo 1 encontra, o resultado é
o mesmo independente de como a aba foi nomeada. O passo 2 (busca como
recurso) existe para os casos em que o prestador informa **o número do
próprio recurso** (não da guia original) — situação ainda não observada em
dados reais, mas prevista pela regra.

## 7. Saída esperada

- 1 planilha por execução (prestador), a partir do template (§2.3).
- Abas: **BASE DADOS COMPLETA PRESTADOR** (extração bruta) + 1 aba de
  Análise **por aba** da planilha do prestador — no exemplo real, 2 abas de
  entrada → 2 abas de análise (ex.: `ANALISE - Remessa Devolvida` e
  `ANALISE - Recurso 2023 2024`, mantendo o layout de 25 colunas do §3).
- **DINAMICA** não precisa ser preenchida.

## 8. Cuidados e limitações (herdados da query de reconciliação)

1. **Sempre trocar `Nrocontratado`/`cod_prestador`** nas 2 ocorrências da
   query — esquecer uma mistura prestadores diferentes na Base Geral.
2. **Custo alto sem filtro de data** (~10-11 GB por execução, mesmo por 1
   contratado) — avaliar rodar fora de horário de pico.
3. Uma GSP pode ter **mais de um recurso** — os campos `REC _*`/`NroGspRecurso`
   já vêm concatenados/agregados pela query (`' | '` como separador); não
   recalcular manualmente.
4. `Nrocontratado` diverge de tipo entre TMS (string) e SISGEAP (inteiro) —
   a query já trata isso; não é preciso ajustar.
5. **`VLRINFORMADO PELO PRESTADOR` = `SUM` por protocolo/remessa** (§2.2,
   achado 3) — validado contra o valor GEAP no caso real; ainda assim,
   conferir a soma contra `VALOR INFORMADO` quando disponível.
6. **Flags G/H da planilha do prestador não confiáveis** (vazias na prática)
   e **nome da aba não é critério de classificação** (§6) — a busca em
   cascata (primeira apresentação → recurso) decide isso por linha,
   independente de aba ou nome de aba.
7. **Chave de busca pode ser protocolo, remessa/lote ou guia** (§5) — testar
   `nroprotocolo`/`Nrolote`/`nrolotecontratado`/`nrogspcontratado`/`NroGsp`
   no passo 1 antes de tentar os campos `REC _*` no passo 2 (§6).
8. **Quando a planilha do prestador tem mais de uma coluna de identificação**
   (protocolo e remessa, por exemplo), **nunca unir os valores numa busca
   só** — rodar a cascata completa por coluna, uma de cada vez, na ordem de
   prioridade, e parar no primeiro campo que encontrar algo (§6). Unir os
   valores pode puxar linhas de outra guia por coincidência numérica e
   inflar `SUM`/duplicar valor no resultado.

## 8.1 Correções críticas de implementação (2026-08-10, 2ª rodada)

> Ao comparar a Aba 2 (427 protocolos) com um modelo de referência produzido
> manualmente pela equipe, a execução de 2026-08-10 (§9) só havia localizado
> 49/427 — muito abaixo dos 419/427 do modelo de referência. Investigação
> encontrou **três bugs de implementação** (não de regra de negócio) que
> juntos explicam 100% da diferença. Documentados aqui porque vão se repetir
> em qualquer reimplementação (SQL ou script) desta análise.

1. **Filtro WHERE assimétrico na query filtrada quebra o cruzamento de
   colunas.** Quando se filtra a Base Geral por uma lista de valores (para
   evitar puxar os ~27.730 GSPs inteiros do contratado — ver §8 item 2),
   **os valores de Protocolo e de Remessa do prestador não têm
   correspondência 1:1 fixa com `nroprotocolo`/`Nrolote` do lado GEAP** —
   em vários casos reais eles vêm **trocados** (ex.: prestador informa
   Protocolo=9880127/Remessa=10479022, mas na Base Geral esse mesmo GSP tem
   `nroprotocolo='10479022'` e `Nrolote='9880127'` — invertido). Um filtro
   `WHERE nroprotocolo IN (lista_de_protocolos) OR Nrolote IN
   (lista_de_remessas)` constrói as duas listas separadas (só protocolos de
   um lado, só remessas do outro) e por isso **descarta silenciosamente**
   qualquer linha onde os valores vieram trocados — foi o que causou a queda
   de 419 para 49 matches. **Correção**: construir **uma única lista
   combinada** com todos os valores (protocolo + remessa + guia, de todas as
   linhas/abas do prestador) e testar essa mesma lista combinada, de forma
   **simétrica**, contra **todos** os campos candidatos da Base Geral
   (`nroprotocolo`, `Nrolote`, `nrolotecontratado`, `nrogspcontratado`,
   `NroGsp`, e os campos de recurso `NroProtocolo_Rec`/`RemessaRecurso` via
   `any_match`/`split`) — nunca listas separadas por campo de origem.
2. **PowerShell: função que retorna uma lista com exatamente 1 item "some".**
   Se uma função PowerShell termina com `return $lista` (onde `$lista` é um
   `System.Collections.Generic.List[object]`), o pipeline do PowerShell
   **desembrulha automaticamente coleções de 1 elemento** — o chamador
   recebe o objeto único em vez da lista, e coleções vazias viram `$null`.
   Isso silenciosamente quebrava a contagem de matches sempre que um
   protocolo tinha exatamente 1 linha correspondente na Base Geral (caso
   comum). **Correção**: usar o operador vírgula — `return ,$lista` — para
   forçar o PowerShell a preservar o tipo array/lista na saída da função.
3. **`[double]::TryParse` sem cultura explícita corrompe valores decimais em
   ambiente pt-BR.** O Windows deste ambiente usa `pt-BR` como cultura atual
   do PowerShell, onde `.` é separador de milhar (não decimal). Chamar
   `[double]::TryParse($valor, [ref]$d)` sem especificar
   `[System.Globalization.CultureInfo]::InvariantCulture` faz o parser
   interpretar `"395.02000000000004"` como `39502000000000004` (ignorando o
   ponto como separador de milhar) — um erro de magnitude, não de
   arredondamento. **Correção**: sempre parsear valores numéricos vindos de
   CSV/planilha com
   `[double]::TryParse($v, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$d)`.

### Achados adicionais de formatação (por comparação com o modelo de referência)

4. **`OBSERVAÇÃO` deve ser um rótulo curto do campo GEAP que resolveu o
   match**, não uma frase — o modelo de referência usa só `"Protocolo"` ou
   `"Lote"` (o nome do campo da Base Geral que bateu: `nroprotocolo` →
   `"Protocolo"`, `Nrolote` → `"Lote"`, etc.), com `" (Recurso)"` anexado
   quando o match veio do passo 2 (busca em `REC _*`). Evitar frases longas
   tipo "Localizado como primeira apresentação (busca por Protocolo)" —
   confirmado incorreto por divergir do padrão real usado pela equipe.
5. **Datas no formato `DD.MM.AAAA`** (ex.: `01.07.2025`), não ISO
   (`2025-07-01`) — a query base retorna ISO; converter na saída final.
6. **Valor ausente na base = célula em branco, nunca `0`.** Quando
   `VALOR APROVADO`/`VALOR GLOSA`/`% GLOSA` não têm dado algum na Base Geral
   para aquele match (ex.: remessa devolvida antes de ser processada), a
   célula correta é **vazia**, não `0` — `0` implica "aprovado zero", que é
   uma afirmação diferente de "sem dado ainda". Ao somar/agregar múltiplas
   linhas da Base Geral por protocolo, se **nenhuma** linha tiver valor no
   campo, o resultado agregado deve ficar vazio (não `SUM` de zeros).

**Resultado após as 3 correções técnicas**: Aba 1 108/108 (igual), Aba 2
**427/427** (100% — inclusive os 8 casos onde o modelo de referência manual
não tinha encontrado, provavelmente pelo mesmo motivo do bug #1 acima, já
que o modelo é produzido manualmente). Reconciliação por conjunto de chaves
(protocolo ∪ remessa) contra o modelo de referência: **0 chaves do modelo
ausentes no resultado novo** — cobertura total confirmada.

## 9. Execução real completa (prova de conceito)

Executada em 2026-08-07 de ponta a ponta para o prestador 4040775 (Santa
Casa de Misericórdia da Bahia), validando toda a regra. **Nota**: nessa
execução a classificação primeira apresentação × recurso ainda usou o nome
da aba (regra vigente na época); a lógica de busca em cascata (§6) foi
introduzida em 2026-08-10 e não altera os resultados numéricos abaixo — o
passo 1 (primeira apresentação) já encontrava essas mesmas linhas
diretamente, então re-processar este caso pela regra nova chegaria ao mesmo
resultado.

**Reexecução em 2026-08-10** com a regra corrigida (busca em cascata por
linha, sem nome de aba; depois cascata por coluna — Protocolo antes de
Remessa — sem unir valores): mesmo prestador, arquivo reenviado com as duas
abas anonimizadas (`Aba 1`/`Aba 2`, mesmos dados) e com colunas Protocolo e
Remessa preenchidas nas duas abas. Resultado idêntico ao de 2026-08-07 —
**108/108 da Aba 1 e 49/427 da Aba 2 localizados, todos resolvidos já pela
coluna Protocolo** (a coluna Remessa nunca precisou ser usada nesse caso,
porque protocolo e remessa estavam sempre correlacionados 1:1 nos dados
reais). Confirma que a nova regra é uma generalização segura — não muda o
resultado quando uma coluna já basta, e evita inflar valores quando duas
colunas discordam.

- Query base filtrada pelos 535 protocolos/remessas das 2 abas do prestador
  (evita puxar a Base Geral inteira — 27.730 GSPs distintos só para esse
  contratado; ver §8.2) → 2.229 linhas. **Esse número estava incompleto —
  ver §8.1 item 1**: o filtro assimétrico descartava linhas com
  protocolo/remessa trocados.
- Aba "Remessa Devolvida" (108 protocolos, primeira apresentação): 100% dos
  protocolos localizados na Base Geral; `SUM` do valor do prestador bateu
  com o valor GEAP nos casos conferidos.
- Aba "Recurso não enviado 2023 e 2024" (427 protocolos): número original
  reportado (378 sem correspondência) **estava errado por causa do bug do
  filtro assimétrico (§8.1 item 1)** — corrigido em 2026-08-10 (2ª rodada,
  ver abaixo).
- Entrega original salva em
  `extracts\Analise_Remessa_4040775_Santa_Casa_Misericordia_Bahia_2026-08-07.xlsx`
  (4 abas: Base Geral filtrada, Dinâmica intocada, 2 abas de Análise).
- Workbook montado via Excel COM (PowerShell) a partir do template — usar
  `SaveCopyAs` em vez de `SaveAs` (este último falhou de forma consistente
  neste ambiente, possivelmente por metadados de sincronização OneDrive/
  SharePoint no arquivo modelo original).

### Reexecução corrigida (2026-08-10, 2ª rodada) — resultado final validado

Após identificar e corrigir os 3 bugs técnicos do §8.1 (filtro WHERE
assimétrico, PowerShell desembrulhando lista de 1 item, parse decimal sem
cultura invariante):

- Query base refeita com **lista única combinada** (942 valores distintos de
  Protocolo+Remessa+Guia das 2 abas) testada simetricamente contra os 5
  campos diretos + 2 campos de recurso → **2.998 linhas** na Base Geral
  filtrada (vs. 2.229 antes — confirma que o filtro antigo descartava ~770
  linhas válidas).
- **Aba 1: 108/108 localizados** (sem mudança).
- **Aba 2: 427/427 localizados** (100% — antes: 49/427 com o bug; modelo de
  referência manual da equipe tinha 419/427). Reconciliação por conjunto de
  chaves confirmou **0 chaves do modelo ausentes** no resultado novo.
- Valores validados linha a linha contra o modelo de referência em 2 casos
  (protocolo 51263633 — match por `Lote`, situação `Devolvida`, valores
  aprovado/glosa em branco; protocolo 10202527 — match por `Protocolo`,
  situação `Remessa quitada (Pago)`, valores 3.400,84/3.352,60/48,24) —
  **coincidência exata** em todos os campos, incluindo o tratamento de
  branco vs. zero (§8.1 item 6).
- Entrega final salva em
  `extracts\Analise_Remessa_4040775_Santa_Casa_Misericordia_Bahia_2026-08-10_v2.xlsx`.

## 10. Referências relacionadas

- `documentação\regras\sql\analise_remessa_query_base.sql` — query base oficial (validada)
- `queries\remessa_reconciliacao_tms_sisgeap.md` — versão anterior/mais simples da mesma reconciliação (sem `Recurso_Consolidado`)
- `queries\remessas_gerais.md` — alternativa agregada por GSP
- `queries\calabreso.md` — outra reconciliação de remessa com recurso consolidado
- `prata\faturamento_consolidado.md` — fonte SISGEAP da query base
- `bronze\ts_ctm_nr_contas.md` / `bronze\ts_ctm_nr.md` (se existirem) — fonte TMS da query base
