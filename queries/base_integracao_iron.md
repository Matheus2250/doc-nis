# Query: Base de Integração IRON (Envio de Beneficiários)

> Arquivo: `queries\Query's\Base Integração IRON.txt`
> Uso: gerar a base de beneficiários a **enviar para a plataforma IRON** — inclusões
> (`ind_acao = 'A'`), inativações (`'I'`) e reativações/atualizações (`'A'`), com
> regras de empresa (GEAP = 91 vs demais) e de linha de cuidado.

---

## 1. Objetivo

A query compara `prata.envio_beneficiarios_iron` (fonte de cadastro) com
`prata.iron_pessoa` (espelho do que já está na plataforma) e `ouro.vw_base_beneficiario`
e produz o arquivo de integração com 5 blocos UNION ALL:

- **Bloco 1 — Inclusão GEAP**: beneficiário de `cod_empresa = 91` sem registro
  inativo na `iron_pessoa` → `'A'`, `usuario_ativo = 'false'`.
- **Bloco 2 — Excluído de outra empresa**: `dat_exclusao < hoje`, empresa ≠ 91,
  já com registro ativo na IRON e sem registro inativo → `'A'`, `usuario_ativo = 'false'`.
- **Bloco 3 — Inativação**: ativo hoje, empresa ≠ 91, **fora** das linhas de cuidado
  (2, 3, 5, 7) e sem nenhum registro em `iron_pessoa` → `'I'`, `usuario_ativo = 'true'`.
- **Bloco 4 — Reativação**: registro mais recente da `iron_pessoa` (maior
  `dat_para_envio`) com `usuario_ativo = 'false'` → `'A'`, `usuario_ativo = 'true'`.
- **Bloco 5 — Atualização cadastral**: `bi.usuario_ativo = 'true'` e ao menos um
  campo diverge do registro mais recente da `iron_pessoa` (nome, nascimento,
  documento, telefone, e-mail, dependente, plano, tipo pessoa, sexo, endereço,
  CEP, cidade, UF — via `IS DISTINCT FROM`) → `'A'`, `usuario_ativo = 'true'`.

Permite responder: "quais beneficiários precisam ser incluídos, inativados,
reativados ou atualizados na IRON hoje?" — o resultado é o payload da integração.

---

## 2. Fluxo geral

```
envio_beneficiarios_iron (bi) ── fonte de cadastro
        │
        ├─ EXISTS ouro.vw_base_beneficiario  (regras de empresa/datas)
        ├─ NOT EXISTS prata.iron_pessoa      (espelho IRON)
        ├─ NOT EXISTS bronze.v1_geap_linha_cuidado_pessoa (linhas 2,3,5,7)
        │
        ▼
5 blocos UNION ALL (mesma estrutura de colunas)
  1. Inclusão GEAP        → 'A'  + usuario_ativo 'false'
  2. Excluído outra emp.  → 'A'  + usuario_ativo 'false'
  3. Inativação           → 'I'  + usuario_ativo 'true'
  4. Reativação           → 'A'  + usuario_ativo 'true'
  5. Atualização          → 'A'  + usuario_ativo 'true'
        ▼
arquivo de integração: id_iron = NULL, dat_para_envio = CURRENT_DATE, dat_enviado = NULL
```

Não há CTEs — um único SELECT com 5 blocos UNION ALL.

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `envio_beneficiarios_iron` | prata | Fonte dos dados cadastrais (base da integração) | — |
| `vw_base_beneficiario` | ouro | Regras de empresa (`cod_empresa = 91` GEAP) e de vigência (`dat_exclusao`) | — |
| `iron_pessoa` | prata | Espelho IRON: `usuario_ativo`, `dat_para_envio` (registro mais recente) | — |
| `v1_geap_linha_cuidado_pessoa` | bronze | Linhas de cuidado (2, 3, 5, 7) — beneficiários em linha de cuidado ficam fora do bloco 3 | — |

> `ouro.vw_base_beneficiario` documentada em `queries\vw_base_beneficiario_ouro.md`;
> `bronze.v1_geap_linha_cuidado_pessoa` sem documentação própria no repositório.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Envio × base OURO | `x.cod_cliente = bi.cod_cliente` (varchar) |
| Envio × iron_pessoa | `CAST(ip.cod_cliente AS VARCHAR) = bi.cod_cliente` |
| iron_pessoa × linha cuidado | `CAST(z.cod_cliente AS VARCHAR) = x.cod_cliente` |
| Envio × iron_pessoa (reativação/atualização) | `bi.cod_cliente = CAST(p.cod_cliente AS VARCHAR)` com `p.dat_para_envio = MAX(dat_para_envio)` por cliente |

---

## 5. Detalhamento (bloco a bloco)

Todos os blocos selecionam a mesma estrutura (27 colunas, todas com CAST explícito
para `varchar(255)`/`date`/`integer`):

- Identificação: `id_iron` (NULL), `cod_cliente` (INT), `num_carteira`,
  `nom_pessoa`, `dat_nascimento`, `num_documento`, `num_telefone`, `txt_email`,
  `e_dependente`, `nom_plano`, `data_inclusao`/`data_exclusao` (DATE),
  `tipo_pessoa`, `ind_sexo`, endereço (`logradouro`, `numero`, `nrocep`,
  `nmecidade`, `uf`), `cod_cliente_titular` (INT), `num_carteira_titular` (NULL).
- Controle de integração: `usuario_ativo` ('false'/'true'), `dat_para_envio`
  (`CURRENT_DATE`), `dat_enviado` (NULL), `ind_acao` ('A'/'I').

### Bloco 1 — Inclusão (GEAP)
- `EXISTS vw_base_beneficiario` com `cod_empresa = 91` **e** `NOT EXISTS iron_pessoa`
  com `usuario_ativo = 'false'`.
- Gera `ind_acao = 'A'`, `usuario_ativo = 'false'`.

### Bloco 2 — Excluído de outra empresa (migração)
- `EXISTS vw_base_beneficiario` com `dat_exclusao IS NOT NULL AND dat_exclusao <
  CURRENT_DATE`, `cod_empresa <> 91` **e** `EXISTS iron_pessoa` ativa **e**
  `NOT EXISTS iron_pessoa` inativa.
- Gera `ind_acao = 'A'`, `usuario_ativo = 'false'`.

### Bloco 3 — Inativação
- `EXISTS vw_base_beneficiario` ativo hoje (`dat_exclusao IS NULL OR dat_exclusao >
  CURRENT_DATE`), `cod_empresa <> 91`, **sem** linha de cuidado
  (`NOT EXISTS v1_geap_linha_cuidado_pessoa` com `cod_linha_cuidado IN (2,3,5,7)`)
  **e** `NOT EXISTS iron_pessoa` (nenhum registro).
- Gera `ind_acao = 'I'`, `usuario_ativo = 'true'`.

### Bloco 4 — Reativação
- `INNER JOIN` com o registro mais recente de `iron_pessoa` por cliente (subquery
  `recent` com `MAX(dat_para_envio)`), filtrando `p.usuario_ativo = 'false'`, e
  `EXISTS vw_base_beneficiario` ativo hoje, empresa ≠ 91, sem linha de cuidado.
- Gera `ind_acao = 'A'`, `usuario_ativo = 'true'`.

### Bloco 5 — Atualização
- `INNER JOIN` com o registro mais recente de `iron_pessoa` (mesma subquery) e
  `bi.usuario_ativo = 'true'`; compara 14 campos com `IS DISTINCT FROM`
  (`nom_pessoa`, `dat_nascimento`, `num_documento`, `num_telefone`, `txt_email`,
  `e_dependente`, `nom_plano`, `tipo_pessoa`, `ind_sexo`, `logradouro`, `numero`,
  `nrocep`, `nmecidade`, `uf`).
- `EXISTS vw_base_beneficiario` ativo hoje, empresa ≠ 91, sem linha de cuidado.
- Gera `ind_acao = 'A'`, `usuario_ativo = 'true'`.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `x.cod_empresa = 91` | Bloco 1 | **hardcoded** — empresa GEAP |
| `x.cod_empresa <> 91` | Blocos 2–5 | **hardcoded** — demais empresas |
| `cod_linha_cuidado IN (2, 3, 5, 7)` | Blocos 3–5 | **hardcoded** — linhas de cuidado que protegem da inativação |
| `dat_exclusao < / IS NULL / > CURRENT_DATE` | Blocos 2–5 | vigência dinâmica (hoje) |
| `bi.usuario_ativo = 'true'` | Bloco 5 | filtro do próprio envio |
| `p.usuario_ativo = 'false'` | Bloco 4 | reativação de inativos |
| Sem filtro de data de execução | — | `dat_para_envio = CURRENT_DATE` — a base é regenerada integralmente a cada execução |

---

## 7. Regras de negócio

- **`ind_acao`**: `'A'` = incluir/atualizar/reativar; `'I'` = inativar.
- **`usuario_ativo`** no payload indica o estado esperado na IRON: inclusões e
  exclusões vão com `'false'` (será ativado pela própria integração), inativação e
  reativação com o estado destino.
- **Regra das linhas de cuidado**: beneficiário com linha de cuidado (2, 3, 5, 7)
  **não** é inativado nem reativado/atualizado via bloco 3–5 (proteção de
  programa assistencial).
- **Reativação/atualização** usam o `iron_pessoa` mais recente por `cod_cliente`
  (`MAX(dat_para_envio)`).
- Bloco 2 é o caso "saiu de outra empresa, já foi excluído, mas precisa entrar na
  GEAP" — marcado como inclusão com `usuario_ativo = 'false'`.

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `id_iron` | Sempre NULL (gerado pela plataforma) |
| `cod_cliente`, `num_carteira`, `nom_pessoa`, `dat_nascimento`, `num_documento` | Identificação do beneficiário |
| `num_telefone`, `txt_email`, `e_dependente`, `nom_plano` | Contato e plano |
| `data_inclusao`, `data_exclusao`, `tipo_pessoa`, `ind_sexo` | Datas e tipo (titular/dependente) |
| `usuario_ativo` | `'true'`/`'false'` — estado destino na IRON |
| `logradouro`, `numero`, `nrocep`, `nmecidade`, `uf` | Endereço |
| `dat_para_envio` | `CURRENT_DATE` (data de geração) |
| `dat_enviado` | NULL (preenchido pela integração) |
| `ind_acao` | `'A'` (inclusão/atualização/reativação) ou `'I'` (inativação) |
| `cod_cliente_titular`, `num_carteira_titular` | Vínculo com o titular (carteira sempre NULL) |

---

## 9. Cuidados e limitações

1. **Base regenerada por inteiro a cada execução**: `dat_para_envio = CURRENT_DATE`
   e sem filtro de data — o resultado é o diff completo, não só o que mudou desde
   a última execução.
2. **Bloco 1 não verifica registro ativo existente**: envia inclusão se não houver
   registro **inativo** — beneficiários já ativos na IRON podem voltar no payload
   (o consumo da integração precisa ser idempotente).
3. **Bloco 2 usa `usuario_ativo = 'false'` com `ind_acao = 'A'`**: combinação
   intencional do arquivo (inclusão que ainda será ativada), mas pode parecer
   contraditória para quem lê o payload.
4. **CASTs explícitos**: todos os campos vão como `varchar(255)` (ou `date`/`int`)
   para casar com o layout da IRON; `dat_nascimento` e datas de inclusão/exclusão
   são convertidos para `date`.
5. **Custo**: 5 varreduras de `envio_beneficiarios_iron` + subqueries em
   `vw_base_beneficiario`/`iron_pessoa`/`linha_cuidado_pessoa` por bloco.
6. Regras de empresa (91) e linhas de cuidado (2, 3, 5, 7) **hardcoded** — revisar
   se as definições de negócio mudarem.

---

## 10. Como usar numa demanda

1. Execute e exporte o resultado como o arquivo de envio para a IRON (o job de
   integração consome as colunas na ordem do SELECT).
2. Para conferir o que será enviado: filtre por `ind_acao` ('A'/'I') e
   `usuario_ativo`; cada bloco tem uma regra — use os EXISTS/NOT EXISTS do SQL para
   explicar por que um beneficiário entrou.
3. Não altere `id_iron`/`dat_enviado` (NULL) — são preenchidos pela plataforma.

---

## 11. Referências relacionadas

- `prata\envio_beneficiarios_iron.md` — fonte do payload (estrutura e campos)
- `prata\iron_pessoa.md` — espelho IRON em prata (regras de reativação/atualização)
- `relações\integracao_iron.md` — visão da integração GEAP × IRON
- `queries\vw_base_beneficiario_ouro.md` — base de beneficiários OURO (regras de empresa/vigência)
