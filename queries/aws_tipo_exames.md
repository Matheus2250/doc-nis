# Query: Classificação de Tipo de Exame (fragmento CASE)

> Arquivo: `queries\Query's\AWS - Tipo Exames.txt`
> Uso: fragmento de expressão `CASE` para rotular cada linha como
> `Analises Clinicas`, `Imagem`, `Outros` ou `Patologia`, com base no
> grupo SIP do serviço (`PS49.NroGrpSIP`) e no subgrupo (`F.nmesubgrpsip`).

---

## 1. Objetivo

O arquivo contém **apenas o trecho de SELECT** (a expressão `CASE ... END TpoExame`),
sem `FROM`/`WHERE` — é um snippet a ser colado em uma query maior de exames.

Ele resolve a pergunta: "este evento/linha de faturamento é de qual tipo de exame?",
agrupando subgrupos SIP em 4 categorias analíticas (mais vazio/`''` para tudo que
não se enquadra). O resultado permite segmentar análises de exames (volumes,
valores, glosas) por grande categoria, independentemente da granularidade do
subgrupo SIP.

Pela convenção de aliases das queries do mesmo acervo (`AWS - Laboratórios.txt`,
`Tipo Exames`), presume-se que `F` seja o fato (tipicamente
`prata.faturamento_consolidado`) e `PS49` o dicionário `bronze.geap_ps49_grupo_sip`
— mas o `FROM` **não consta no arquivo**.

---

## 2. Fluxo geral (CTEs)

Sem CTEs: é uma expressão `CASE` única, avaliada em **ordem de prioridade**
(a 1ª condição verdadeira vence).

```
CASE
  ├─ NroGrpSIP = 20 AND subgrupo ∈ lista A → 'Analises Clinicas'
  ├─ NroGrpSIP = 20 AND subgrupo ∈ lista B → 'Imagem'
  ├─ NroGrpSIP = 20 AND subgrupo ∈ lista C → 'Outros'
  ├─ NroGrpSIP = 20 AND subgrupo ∈ lista D → 'Patologia'
  └─ senão → ''
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `F` (alias de fato de faturamento) | — | Origem de `nmesubgrpsip` (subgrupo SIP do serviço) | — |
| `PS49` (alias de grupo SIP) | — | Origem de `NroGrpSIP` (grupo SIP) | — |

> O arquivo não traz o `FROM`; tabelas concretas não confirmadas no snippet.

---

## 4. Chaves de junção

Não se aplica ao fragmento (as junções que ligam `F` a `PS49` estão na query-mãe).

---

## 5. Detalhamento (estágios)

Único estágio — a expressão `CASE` com 4 condições:

| # | Condição | Resultado |
|---|---|---|
| 1 | `NroGrpSIP = 20` e subgrupo ∈ {Alergologia, Dermatologia, Eletrocardiograma, Fisiatria, Fonoaudiologia, Hemodinâmica, Holter, Oftalmologia, Otorrinolaringologia, Teste ergométrico, Tisiopneumologia, Urologia, Pacotes_Hemodinâmica, Pacotes_Oftalmologia, Pacotes_Urologia} | `Analises Clinicas` |
| 2 | `NroGrpSIP = 20` e subgrupo ∈ {Angiografia, Densitometria Óssea, Ecocardiografia, Eletrencefalografia, Endoscopia das vias digestivas (e variantes), Medicina nuclear, Pacotes_Endoscopia, Radiodiagnóstico, Ressonância magnética, Tomografia computadorizada, Ultrassonografia, Angiologia, Cardiologia, Cardiotografia, Mamografia, Pacotes_Ressonância, Pacotes_Tomografia, TRAUMATO-ORTOPEDIA} | `Imagem` |
| 3 | `NroGrpSIP = 20` e subgrupo ∈ {Diversos, Nutrição parenteral e enteral} | `Outros` |
| 4 | `NroGrpSIP = 20` e subgrupo ∈ {Anatomopatologia e citopatologia, Genética, Ginecologia e obstetrícia, Pacotes_Patologia clínica, Patologia Clínica, Patologia Clínica - COVID, Aparelho digestivo, Hemoterapia, Ocupacionais, Pacotes_Cirurgia ginecológica e obstétrica, PACOTES-PROCEDIMENTOS DIAGNOSTICOS} | `Patologia` |
| 5 | resto | `''` |

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `PS49.NroGrpSIP = 20` | condição de todas as 4 regras | hardcoded — grupo SIP "exames/diagnóstico" |
| Listas de `F.nmesubgrpsip IN (...)` | 4 listas | hardcoded — 14, 20, 2 e 11 valores respectivamente |

---

## 7. Regras de negócio

- A classificação **só existe para `NroGrpSIP = 20`**; qualquer outro grupo retorna `''` (string vazia).
- Subgrupos "Pacotes_*" são direcionados para a categoria do exame correspondente (ex.: `Pacotes_Tomografia` → Imagem).
- `TRAUMATO-ORTOPEDIA` (com acento e hífen) é tratado como Imagem.
- Ordem das condições é relevante: um subgrupo listado em mais de uma condição seria classificado pela 1ª que aparecer.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `TpoExame` | Categoria do exame: `Analises Clinicas`, `Imagem`, `Outros`, `Patologia` ou `''` |

---

## 9. Cuidados e limitações

1. **É um fragmento**: sem `FROM`/`WHERE` — só roda dentro da query-mãe com os aliases `F` e `PS49` definidos.
2. **Matching exato por acento**: os valores de `nmesubgrpsip` são literais com acentos (ex.: `'Anatomopatologia e citopatologia'`, `'Radiodiagnóstico'`); qualquer diferença de acentuação/case no dado quebra a classificação.
3. **Caractere suspeito**: `'Pacotes_Patologia clí­nica'` contém um hífen macio (U+00AD) no meio de "clínica" — se o dado não tiver o mesmo caractere, o item cai no `ELSE ''`.
4. **Fora do grupo 20 → `''`**: em agregações, filtrar `TpoExame <> ''` para não incluir linhas não classificadas.
5. Sem `TRANSLATE`/normalização: se a query-mãe usar dados sem acento, as listas precisarão ser ajustadas.

---

## 10. Como usar numa demanda

1. Cole o fragmento no `SELECT` da query-mãe (base de exames/faturamento) onde `F` = fato de faturamento e `PS49` = `geap_ps49_grupo_sip` (via subgrupo).
2. Ajuste as listas se o domínio de subgrupos mudar (novos subgrupos caem em `''`).
3. Use `TpoExame` em `GROUP BY` ou filtros externos (`WHERE TpoExame = 'Imagem'`).
4. Se necessário, adicione `TRANSLATE(...)` nas listas para casar dados sem acento.

---

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — origem usual da alias `F` (campos de serviço SIP no fato)
- `queries\aws_laboratorios.md` — query do mesmo acervo que usa `PS49`/`PS50` e faturamento (mesmo padrão de aliases)
