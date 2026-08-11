-- =============================================================================
-- ENVIO DE BENEFICIÁRIOS PARA A IRON (BASE DE ENVIO)
-- Gera a base de beneficiários de planos sem cobertura odontológica
-- (coberturaodonto = 'Não') enviada à plataforma Iron — provável query-fonte
-- de prata.envio_beneficiarios_iron.
-- Arquivo original documentado: queries\Query's\Prata envio beneficiário IRON..txt
-- Documentação: ..\prata_envio_beneficiario_iron.md
--
-- PARÂMETROS:
--   * Planos elegíveis (hardcoded: coberturaodonto = 'Não')
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- CORREÇÕES APLICADAS (schema real):
--   * v1_geap_pesquisa_plano_raw NÃO tem cod_plano/nom_plano → colunas reais:
--     nroplano/nmeplano (aliased como cod_plano/nom_plano no CTE).
--   * ouro.vw_base_beneficiario NÃO tem num_ddd → coluna real: ddd_telefone.

WITH ol_geap_plano AS (
    SELECT
        nroplano AS cod_plano, -- schema real: nroplano
        nmeplano AS nom_plano  -- schema real: nmeplano
    FROM "bronze"."v1_geap_pesquisa_plano_raw"
    WHERE coberturaodonto = 'Não'
)
SELECT
    be.cod_cliente,
    -- ? regra de dependência não documentada no .md (dependente × titular) — usada em
    --   cod_cliente_titular, e_dependente e tipo_pessoa. Dependência presumida por flag não documentado.
    CASE WHEN 1 = 0 THEN -- TODO: substituir pela condição real de dependência
        -- dependente: cod_cliente com os 3 últimos dígitos trocados por '000'
        CONCAT(SUBSTR(be.cod_cliente, 1, LENGTH(be.cod_cliente) - 3), '000')
    ELSE NULL -- titular
    END AS cod_cliente_titular,
    be.num_carteira,
    TRIM(be.nom_pessoa) AS nom_pessoa,
    DATE_FORMAT(CAST(be.dat_nascimento AS DATE), '%d/%m/%Y') AS dat_nascimento, -- ? formato dd/MM/yyyy (string)
    be.num_documento,
    CONCAT(CAST(be.ddd_telefone AS VARCHAR), CAST(be.num_telefone AS VARCHAR)) AS num_telefone, -- schema real: ddd_telefone + num_telefone
    be.txt_email,
    CASE WHEN 1 = 0 THEN 'true' ELSE 'false' END AS e_dependente, -- ? TODO: condição de dependência
    CASE WHEN 1 = 0 THEN 'D' ELSE 'T' END AS tipo_pessoa, -- ? TODO: condição de dependência
    gp2.nom_plano,
    be.dat_inclusao,
    be.dat_exclusao,
    CASE
        WHEN UPPER(be.ind_sexo) = 'F' THEN 'F'
        WHEN UPPER(be.ind_sexo) = 'M' THEN 'M'
        ELSE 'M' -- fallback masculino para qualquer outro valor
    END AS ind_sexo,
    CASE
        WHEN CAST(be.dat_exclusao AS DATE) > current_date OR be.dat_exclusao IS NULL THEN 'true'
        ELSE 'false'
    END AS usuario_ativo,
    be.logradouro,
    CASE
        WHEN TRIM(REGEXP_REPLACE(COALESCE(be.complemento, ''), '[^0-9]', '')) = '' THEN '0'
        ELSE TRIM(REGEXP_REPLACE(be.complemento, '[^0-9]', ''))
    END AS numero,
    be.nrocep,
    be.nmecidade,
    be.uf
FROM ouro.vw_base_beneficiario be
INNER JOIN ol_geap_plano gp2
    ON be.cod_plano = gp2.cod_plano -- be.cod_plano = NroPlano da tabela de planos
