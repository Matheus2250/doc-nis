# cep_municipio

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |

## Descrição

Tabela de referência de municípios (DNE/Correios): UF, nome do município, código
DNE, código IBGE, regional, alíquota de ISS e coordenadas geográficas. Usada para
converter códigos internos ↔ IBGE e enriquecer endereços.

## Estrutura (colunas)

| # | Coluna | Tipo | Descrição |
|---|---|---|---|
| 1 | cod_municipio | bigint | Código interno do município (coluna 1, não retornada pelo DESCRIBE) |
| 2 | sgl_uf | string | Sigla da UF |
| 3 | nom_municipio | string | Nome oficial do município |
| 4 | nom_municipio_abrev | string | Nome abreviado |
| 5 | ind_tipo_mun | string | Indicador do tipo de município |
| 6 | cod_regional | string | Código da regional |
| 7 | pct_aliquota_iss | string | Percentual da alíquota de ISS |
| 8 | cod_municipio_dne | bigint | Código do município no DNE |
| 9 | cod_municipio_ibge | bigint | Código IBGE do município |
| 10 | coordenada_x | string | Coordenada X (longitude) |
| 11 | coordenada_y | string | Coordenada Y (latitude) |
| 12 | nom_municipio_pesquisa | string | Nome para pesquisa (caixa alta) |
| 13 | cod_usuario_atu | string | Usuário responsável pela atualização |
| 14 | dt_atu | string | Data de atualização (DD/MM/AAAA) |
| 15 | sgl_pais | string | Sigla do país (BR) |

## Amostra de dados (2 linhas)

| cod_municipio | sgl_uf | nom_municipio | cod_municipio_dne | cod_municipio_ibge | nom_municipio_pesquisa |
|---|---|---|---|---|---|
| 1763 | CE | Umirim | 1763 | 2313757 | UMIRIM |
| 1764 | CE | Uruburetama | 1764 | 2313807 | URUBURETAMA |

## Observações

- Colunas sem comentários no metadata (tabela de referência dos Correios/DNE).
- `cod_municipio` (código interno) é a chave; `cod_municipio_ibge` é o código
  oficial IBGE (usado em outras tabelas da base, ex.: `nromunicipio`).
- `dt_atu` é string DD/MM/AAAA.

## Consultas de referência

```sql
-- Código interno -> IBGE
SELECT cod_municipio, cod_municipio_ibge, nom_municipio, sgl_uf
FROM prata.cep_municipio
WHERE cod_municipio_ibge = 2313757;

-- Municípios por UF
SELECT sgl_uf, COUNT(*) AS qtd
FROM prata.cep_municipio
GROUP BY sgl_uf
ORDER BY qtd DESC;
```
