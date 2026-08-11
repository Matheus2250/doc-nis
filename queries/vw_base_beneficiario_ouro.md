# Query: Base Beneficiário "OURO" (ativos + cancelados, nome anonimizado)

> Arquivo: `queries\Query's\Vw base beneficiário OURO.txt`
> Uso: montar a base única de **todos os beneficiários** — ativos
> (`geap_relacao_de_beneficiarios_raw`) + cancelados ainda não presentes na base
> ativa (`geap_relacao_de_beneficiarios_cancelados_raw`) — com dados cadastrais
> completos e o **nome em MD5** (anonimização), para servir de camada "ouro/gold"
> de beneficiários em análises.

---

## 1. Objetivo

A query responde "quem são todos os beneficiários já existentes na GEAP (ativos e
cancelados), com seus dados cadastrais e sem expor o nome em claro?". É o padrão de
base de beneficiários para consultas que precisam de: cadastro (nome, sexo, nascimento,
CPF, e-mail, endereço), vínculo (carteira, empresa/participante, plano, inscrição/seq)
e histórico (data de inclusão/exclusão) — tudo num único formato de colunas.

O `UNION` entre as duas tabelas garante a cobertura completa, e o `md5(nmecliente)`
permite identificar o mesmo beneficiário entre bases sem violar a LGPD.

---

## 2. Fluxo geral

Sem CTEs — dois ramos de `SELECT` idênticos combinados por `UNION`:

```
geap_relacao_de_beneficiarios_raw (ativos)
        │  SELECT (32 colunas, md5 do nome)
        ▼
UNION
        ▲
geap_relacao_de_beneficiarios_cancelados_raw (cancelados)
        │  WHERE NOT EXISTS (codcliente na base ativa)   ← só cancelados "puros"
        │  SELECT (mesmas 32 colunas)
        ▼
Base beneficiário OURO (ativos ∪ cancelados, sem duplicados)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `geap_relacao_de_beneficiarios_raw` | bronze | Beneficiários ativos (1º ramo do UNION; base de referência do NOT EXISTS) | — |
| `geap_relacao_de_beneficiarios_cancelados_raw` | bronze | Beneficiários cancelados (2º ramo) | — |

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Cancelado × ativo (deduplicação) | `codcliente` — cancelado entra **só se não existir** `codcliente` na base ativa |
| Identidade do beneficiário (saída) | `idcliente`, `nroinscricao` + `seqcliente` |

---

## 5. Detalhamento

### Ramo 1 — ativos
- `geap_relacao_de_beneficiarios_raw a`, sem filtros: todos os ativos.
- 32 colunas com aliases normalizados (`cod_cliente`, `nom_pessoa`, `dat_nascimento`,
  `ind_sexo`, `num_documento` (CPF), `num_carteira`, ...).

### Ramo 2 — cancelados não ativos
- `geap_relacao_de_beneficiarios_cancelados_raw a`, mesmas 32 colunas, com
  `WHERE NOT EXISTS (SELECT 1 FROM geap_relacao_de_beneficiarios_raw x
  WHERE x.codcliente = a.codcliente)` — exclui cancelados que possuem registro ativo.

### `UNION` (não `UNION ALL`)
- Deduplica linhas idênticas entre os ramos.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `NOT EXISTS (... x.codcliente = a.codcliente)` | Ramo 2 | cancelado só entra se não houver ativo com o mesmo `codcliente` |
| Sem filtro de data/período | — | a base é um snapshot completo das duas tabelas raw |

---

## 7. Regras de negócio

- **Anonimização**: `md5(a.nmecliente) AS nom_cliente_cripto` — hash determinístico
  do nome (identificação de joins sem expor o nome; não é criptografia reversível).
- **Datas normalizadas**: `date_format(dtanascimento / dtainscricao / dtacancelamento,
  'yyyy-MM-dd HH:mm:ss')`.
- **Empresa e participante**: `nroconveniada` aparece 2× (`cod_empresa` e
  `cod_participante`).
- **Inconsistência de alias no ramo 2**: na posição 29, o ramo 1 usa
  `a.nmecidade` (coluna `nmecidade`) e o ramo 2 usa `a.nmecidade AS nome_cidade` —
  o `UNION` herda o nome da **1ª** consulta (`nmecidade`); há ainda `nom_cidade`
  (posição 9) duplicando o mesmo conteúdo.
- **Endereço repetido**: `bairro` aparece 2× (`nom_bairro` posição 16 e `bairro`
  posição 27).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `cod_cliente`, `nom_pessoa`, `tipo_pessoa`, `nom_mae`, `dat_nascimento`, `ind_sexo` | Identificação e perfil do beneficiário |
| `txt_email`, `estado_civil` | Contato e estado civil |
| `nom_cidade`, `sgl_estado`, `logradouro`, `complemento`, `bairro`, `nrocep` | Endereço |
| `dat_inclusao`, `dat_exclusao` | Datas de inscrição/cancelamento |
| `cod_empresa`, `cod_participante` | Conveniada (empresa e participante) |
| `num_documento` | CPF |
| `num_carteira`, `ddd_telefone`, `num_telefone` | Carteira e telefone |
| `idcliente`, `nroinscricao`, `seqcliente` | Chaves de junção com faturamento/beneficiário |
| `cod_plano`, `nomevinculo` | Plano e tipo de vínculo |
| `nom_cliente_cripto` | `md5(nome)` — identificador anonimizado |
| `numero_cidade_ibge` | Código IBGE da cidade |

---

## 9. Cuidados e limitações

1. **Alias divergente na posição 29** (`nmecidade` vs `nome_cidade`) — confuso para
   quem consome a view; unificar o alias.
2. **MD5 não é anonimização forte** — é ofuscação determinística (colisões e
   rainbow tables); suficiente para joins internos, não para divulgação.
3. **`NOT EXISTS` por `codcliente` apenas** — um cancelado com o mesmo `codcliente`
   de um ativo é sempre descartado, mesmo que seja pessoa/registro diferente.
4. **`UNION` (não `UNION ALL`)** — custo extra de deduplicação em tabelas grandes;
   se as duas origens forem disjuntas, `UNION ALL` seria mais barato.
5. **Sem filtro de data** — varre as duas tabelas raw inteiras (histórico completo);
   considerar filtrar por período da demanda.
6. **`date_format` retorna NULL** se a data for NULL (nascimento/cancelamento
   ausentes) — tratar na leitura.

---

## 10. Como usar numa demanda

1. Use a base como fonte de cadastro de beneficiários (a visão já traz ativos +
   cancelados).
2. Junte por `idcliente` ou `nroinscricao`+`seqcliente` com faturamento/autorizações.
3. Para achar um beneficiário sem expor nome: compare `nom_cliente_cripto` =
   `md5('<nome>')`.
4. Para análises de carteira ativa, filtre `dat_exclusao IS NULL`; para históricas,
   use as duas origens sem filtro.

---

## 11. Referências relacionadas

- `prata\v1_geap_base_beneficiario.md` — base prata equivalente (v1)
- `prata\beneficiario.md` — cadastro prata de beneficiários (junções comuns)
- `relações\cadastro.md` — modelo cadastral e chaves de beneficiário
