# Relações — Integração Iron

Relações entre as tabelas da integração com a plataforma Iron (enriquecimento
de dados de beneficiários) e o cadastro principal.

## Tabelas cobertas

`beneficiarios_iron`, `envio_beneficiarios_iron`, `integracao_envio_iron`,
`iron_pessoa`.

## Junções entre Iron

| De | Para | Chave | Observações |
|---|---|---|---|
| `beneficiarios_iron` | `envio_beneficiarios_iron` | `cod_cliente` (+ `num_carteira`) | cadastro na Iron vs. base enviada |
| `beneficiarios_iron` | `iron_pessoa` | `cod_cliente` / `num_carteira` | `iron_pessoa` traz datas de envio |
| `envio_beneficiarios_iron` | `integracao_envio_iron` | `cod_cliente` (+ `num_carteira`) | envio vs. log de resposta (`response_payload`, `ind_sucesso`) |
| `envio_beneficiarios_iron` | `iron_pessoa` | `cod_cliente` + `cod_cliente_titular` | mesma população com controle de envio |
| `iron_pessoa` | `integracao_envio_iron` | `cod_cliente` + `num_carteira` | |
| dependentes | titulares (mesma tabela) | `cod_cliente_titular` → `cod_cliente` | self-join para montar família |

## Junções com cadastro GEAP

| De | Para | Chave | Observação |
|---|---|---|---|
| `envio_beneficiarios_iron` | `beneficiario` | `cod_cliente` → `nroinscricao` (validar) | ou via `num_carteira` → `num_associado` |
| `envio_beneficiarios_iron` | `v1_geap_base_beneficiario` | `num_carteira` | carteira em string nas duas |
| `iron_pessoa` | `v1_geap_base_beneficiario` | `num_carteira` | |
| `envio_beneficiarios_iron` | `carteira_beneficiario` | `num_carteira` ↔ `num_associado` | validar máscara/DV |
| `beneficiarios_iron` | `dim_plano` | `nom_plano` (nome) | sem `nroplano` — validar |

## Exemplos

```sql
-- Famílias na Iron (titular + dependentes)
SELECT t.nom_pessoa AS titular, d.nom_pessoa AS dependente,
       d.nom_plano, d.uf
FROM prata.iron_pessoa d
LEFT JOIN prata.iron_pessoa t ON t.cod_cliente = d.cod_cliente_titular
WHERE d.e_dependente = true
LIMIT 20;

-- Envios com falha, com dados do beneficiário
SELECT e.cod_cliente, e.nom_pessoa, i.response_payload, i.data_ocorrencia
FROM prata.envio_beneficiarios_iron e
JOIN prata.integracao_envio_iron i ON i.cod_cliente = e.cod_cliente
WHERE i.ind_sucesso = false
ORDER BY i.data_ocorrencia DESC
LIMIT 20;
```
