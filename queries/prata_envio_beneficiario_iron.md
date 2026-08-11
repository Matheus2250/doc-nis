# Query: Envio de Beneficiários para a IRON (base de envio)

> Arquivo: `queries\Query's\Prata envio beneficiário IRON..txt`
> Uso: gerar a base de beneficiários enviada à plataforma Iron (integração
> externa) — provável query-fonte de `prata.envio_beneficiarios_iron`.

---

## 1. Objetivo

- Monta a base de beneficiários de **planos sem cobertura odontológica**
  (`coberturaodonto = 'Não'`) a partir de `ouro.vw_base_beneficiario`, com os
  campos e formatos exigidos pela integração Iron: flags de dependência e de
  ativo, telefone concatenado (DDD + número), sexo, endereço normalizado.
- Produz as 20 colunas na mesma ordem de `prata.envio_beneficiarios_iron` —
  permite reproduzir ou validar a carga da tabela.

## 2. Fluxo geral (CTEs)

```
ol_geap_plano (bronze.v1_geap_pesquisa_plano_raw)
    WHERE coberturaodonto = 'Não'
        │  (cod_plano, nom_plano)
ouro.vw_base_beneficiario (be)
        ▼
be JOIN ol_geap_plano gp2 ON be.cod_plano = gp2.cod_plano
        ▼
SELECT com transformações (CASEs, TRIM, CONCAT, regexp_replace)
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `vw_base_beneficiario` | ouro | Beneficiários (fonte principal) | — |
| `v1_geap_pesquisa_plano_raw` | bronze | Planos; filtro de cobertura odontológica restringe a base | — |

## 4. Chaves de junção

- `be.cod_plano` = `gp2.cod_plano` (que é `NroPlano` da tabela de planos)

## 5. Detalhamento

- CTE `ol_geap_plano`: planos elegíveis (`coberturaodonto = 'Não'`), com
  `cod_plano`/`nom_plano`.
- SELECT final: uma linha por beneficiário de plano elegível, com as
  transformações descritas em §7.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `coberturaodonto = 'Não'` | CTE `ol_geap_plano` | **hardcoded** — exclui planos com cobertura odontológica |

## 7. Regras de negócio

- `cod_cliente_titular`: dependente → `cod_cliente` com os **3 últimos dígitos
  trocados por '000'**; titular → NULL.
- `e_dependente` / `tipo_pessoa`: dependente → `'true'` / `'D'`; senão →
  `'false'` / `'T'`.
- `ind_sexo`: 'F' → F; 'M' → M; **qualquer outro valor → 'M'** (fallback
  masculino).
- `usuario_ativo`: `'true'` se `dat_exclusao > current_date` **ou** `dat_exclusao
  IS NULL`; senão `'false'`.
- `numero`: só os dígitos de `complemento` (`regexp_replace`); vazio → `'0'`.
- `nom_pessoa` com TRIM; `num_telefone` = DDD + telefone concatenados;
  `dat_nascimento` formatado dd/MM/yyyy.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `cod_cliente` | Código do cliente (beneficiário) |
| `cod_cliente_titular` | Código do titular (dependentes: prefixo + '000') |
| `num_carteira` | Número da carteira |
| `nom_pessoa` | Nome (trimado) |
| `dat_nascimento` | Nascimento em dd/MM/yyyy (string) |
| `num_documento` | Documento (CPF) |
| `num_telefone` | DDD + telefone |
| `txt_email` | E-mail |
| `e_dependente`, `tipo_pessoa` | Flags de dependência (true/false; D/T) |
| `nom_plano` | Nome do plano (sem cobertura odonto) |
| `dat_inclusao`, `dat_exclusao` | Datas de inclusão/exclusão |
| `ind_sexo` | Sexo (M/F, com fallback M) |
| `usuario_ativo` | Flag de ativo (true/false) |
| `logradouro`, `numero`, `nrocep`, `nmecidade`, `uf` | Endereço |

## 9. Cuidados e limitações

1. **Fallback de sexo para 'M'** pode mascarar dados ausentes ou inválidos no
   resultado.
2. `cod_cliente_titular` com sufixo '000' presume que o titular tem o mesmo
   prefixo — validar contra a regra oficial de matrícula antes de usar.
3. Sem filtro de situação cadastral: a base inclui ativos e inativos (a
   distinção é feita apenas pela flag `usuario_ativo` de saída).
4. `dat_nascimento` sai como string dd/MM/yyyy (formato da tabela prata) —
   converter para date se for agregar por idade.
5. O nome do arquivo tem dois pontos finais ("IRON..txt") — apenas estética.

## 10. Como usar numa demanda

1. Para revalidar a carga: rode a query e compare linha a linha com
   `prata.envio_beneficiarios_iron`.
2. Para outra integração: ajuste o filtro de plano (`coberturaodonto`) e os
   CASEs de saída conforme a especificação do destino.

## 11. Referências relacionadas

- `prata\envio_beneficiarios_iron.md` — tabela destino (mesmas colunas e ordem)
- `relações\integracao_iron.md` — contexto da integração Iron
- `prata\iron_pessoa.md` — outra base Iron (pessoas)
