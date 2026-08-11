-- =============================================================================
-- BASE DE INTEGRAÇÃO IRON (ENVIO DE BENEFICIÁRIOS)
-- Gera a base de beneficiários a enviar para a plataforma IRON: inclusões
-- ('A'), inativações ('I') e reativações/atualizações ('A'), com regras de
-- empresa (GEAP = 91 vs demais) e de linha de cuidado.
-- Documentação: ..\base_integracao_iron.md
-- Arquivo original documentado: queries\Query's\Base Integração IRON.txt
-- Uso: produzir o payload da integração IRON (5 blocos UNION ALL).
--
-- PARÂMETROS:
--   * x.cod_empresa = 91 (GEAP) / <> 91 (demais) — hardcoded
--   * cod_linha_cuidado IN (2, 3, 5, 7) — hardcoded
--   * dat_para_envio = CURRENT_DATE (base regenerada integralmente)
--
-- NOTA: RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validar antes de executar.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
-- =============================================================================

SELECT
    NULL AS id_iron,
    CAST(bi.cod_cliente AS INTEGER) AS cod_cliente,
    CAST(bi.num_carteira AS VARCHAR(255)) AS num_carteira,
    CAST(bi.nom_pessoa AS VARCHAR(255)) AS nom_pessoa,
    CAST(bi.dat_nascimento AS DATE) AS dat_nascimento,
    CAST(bi.num_documento AS VARCHAR(255)) AS num_documento,
    CAST(bi.num_telefone AS VARCHAR(255)) AS num_telefone,
    CAST(bi.txt_email AS VARCHAR(255)) AS txt_email,
    CAST(bi.e_dependente AS VARCHAR(255)) AS e_dependente,
    CAST(bi.nom_plano AS VARCHAR(255)) AS nom_plano,
    CAST(bi.dat_inclusao AS DATE) AS data_inclusao,
    CAST(bi.dat_exclusao AS DATE) AS data_exclusao,
    CAST(bi.tipo_pessoa AS VARCHAR(255)) AS tipo_pessoa,
    CAST(bi.ind_sexo AS VARCHAR(255)) AS ind_sexo,
    CAST(bi.logradouro AS VARCHAR(255)) AS logradouro,
    CAST(bi.numero AS VARCHAR(255)) AS numero,
    CAST(bi.nrocep AS VARCHAR(255)) AS nrocep,
    CAST(bi.nmecidade AS VARCHAR(255)) AS nmecidade,
    CAST(bi.uf AS VARCHAR(255)) AS uf,
    'false' AS usuario_ativo,
    CURRENT_DATE AS dat_para_envio,
    NULL AS dat_enviado,
    'A' AS ind_acao,
    CAST(bi.cod_cliente_titular AS INTEGER) AS cod_cliente_titular,
    NULL AS num_carteira_titular
FROM prata.envio_beneficiarios_iron bi
WHERE EXISTS (
    SELECT 1
    FROM ouro.vw_base_beneficiario x
    WHERE x.cod_cliente = bi.cod_cliente
      AND x.cod_empresa = 91
)
  AND NOT EXISTS (
    SELECT 1
    FROM prata.iron_pessoa ip
    WHERE CAST(ip.cod_cliente AS VARCHAR) = bi.cod_cliente
      AND ip.usuario_ativo = 'false'
)

UNION ALL

SELECT
    NULL AS id_iron,
    CAST(bi.cod_cliente AS INTEGER) AS cod_cliente,
    CAST(bi.num_carteira AS VARCHAR(255)) AS num_carteira,
    CAST(bi.nom_pessoa AS VARCHAR(255)) AS nom_pessoa,
    CAST(bi.dat_nascimento AS DATE) AS dat_nascimento,
    CAST(bi.num_documento AS VARCHAR(255)) AS num_documento,
    CAST(bi.num_telefone AS VARCHAR(255)) AS num_telefone,
    CAST(bi.txt_email AS VARCHAR(255)) AS txt_email,
    CAST(bi.e_dependente AS VARCHAR(255)) AS e_dependente,
    CAST(bi.nom_plano AS VARCHAR(255)) AS nom_plano,
    CAST(bi.dat_inclusao AS DATE) AS data_inclusao,
    CAST(bi.dat_exclusao AS DATE) AS data_exclusao,
    CAST(bi.tipo_pessoa AS VARCHAR(255)) AS tipo_pessoa,
    CAST(bi.ind_sexo AS VARCHAR(255)) AS ind_sexo,
    CAST(bi.logradouro AS VARCHAR(255)) AS logradouro,
    CAST(bi.numero AS VARCHAR(255)) AS numero,
    CAST(bi.nrocep AS VARCHAR(255)) AS nrocep,
    CAST(bi.nmecidade AS VARCHAR(255)) AS nmecidade,
    CAST(bi.uf AS VARCHAR(255)) AS uf,
    'false' AS usuario_ativo,
    CURRENT_DATE AS dat_para_envio,
    NULL AS dat_enviado,
    'A' AS ind_acao,
    CAST(bi.cod_cliente_titular AS INTEGER) AS cod_cliente_titular,
    NULL AS num_carteira_titular
FROM prata.envio_beneficiarios_iron bi
WHERE EXISTS (
    SELECT 1
    FROM ouro.vw_base_beneficiario x
    WHERE x.cod_cliente = bi.cod_cliente
      AND x.dat_exclusao IS NOT NULL
      AND CAST(x.dat_exclusao AS DATE) < CURRENT_DATE
      AND x.cod_empresa <> 91
)
  AND EXISTS (
    SELECT 1
    FROM prata.iron_pessoa ip
    WHERE CAST(ip.cod_cliente AS VARCHAR) = bi.cod_cliente
      AND ip.usuario_ativo = 'true'
)
  AND NOT EXISTS (
    SELECT 1
    FROM prata.iron_pessoa ip
    WHERE CAST(ip.cod_cliente AS VARCHAR) = bi.cod_cliente
      AND ip.usuario_ativo = 'false'
)

UNION ALL

SELECT
    NULL AS id_iron,
    CAST(bi.cod_cliente AS INTEGER) AS cod_cliente,
    CAST(bi.num_carteira AS VARCHAR(255)) AS num_carteira,
    CAST(bi.nom_pessoa AS VARCHAR(255)) AS nom_pessoa,
    CAST(bi.dat_nascimento AS DATE) AS dat_nascimento,
    CAST(bi.num_documento AS VARCHAR(255)) AS num_documento,
    CAST(bi.num_telefone AS VARCHAR(255)) AS num_telefone,
    CAST(bi.txt_email AS VARCHAR(255)) AS txt_email,
    CAST(bi.e_dependente AS VARCHAR(255)) AS e_dependente,
    CAST(bi.nom_plano AS VARCHAR(255)) AS nom_plano,
    CAST(bi.dat_inclusao AS DATE) AS data_inclusao,
    CAST(bi.dat_exclusao AS DATE) AS data_exclusao,
    CAST(bi.tipo_pessoa AS VARCHAR(255)) AS tipo_pessoa,
    CAST(bi.ind_sexo AS VARCHAR(255)) AS ind_sexo,
    CAST(bi.logradouro AS VARCHAR(255)) AS logradouro,
    CAST(bi.numero AS VARCHAR(255)) AS numero,
    CAST(bi.nrocep AS VARCHAR(255)) AS nrocep,
    CAST(bi.nmecidade AS VARCHAR(255)) AS nmecidade,
    CAST(bi.uf AS VARCHAR(255)) AS uf,
    'true' AS usuario_ativo,
    CURRENT_DATE AS dat_para_envio,
    NULL AS dat_enviado,
    'I' AS ind_acao,
    CAST(bi.cod_cliente_titular AS INTEGER) AS cod_cliente_titular,
    NULL AS num_carteira_titular
FROM prata.envio_beneficiarios_iron bi
WHERE EXISTS (
    SELECT 1
    FROM ouro.vw_base_beneficiario x
    WHERE x.cod_cliente = bi.cod_cliente
      AND (CAST(x.dat_exclusao AS DATE) IS NULL OR CAST(x.dat_exclusao AS DATE) > CURRENT_DATE)
      AND x.cod_empresa <> 91
)
  AND NOT EXISTS (
    SELECT 1
    FROM bronze.v1_geap_linha_cuidado_pessoa z
    WHERE CAST(z.cod_cliente AS VARCHAR) = bi.cod_cliente
      AND z.cod_linha_cuidado IN (2, 3, 5, 7)
)
  AND NOT EXISTS (
    SELECT 1
    FROM prata.iron_pessoa ip
    WHERE CAST(ip.cod_cliente AS VARCHAR) = bi.cod_cliente
)

UNION ALL

SELECT
    NULL AS id_iron,
    CAST(bi.cod_cliente AS INTEGER) AS cod_cliente,
    CAST(bi.num_carteira AS VARCHAR(255)) AS num_carteira,
    CAST(bi.nom_pessoa AS VARCHAR(255)) AS nom_pessoa,
    CAST(bi.dat_nascimento AS DATE) AS dat_nascimento,
    CAST(bi.num_documento AS VARCHAR(255)) AS num_documento,
    CAST(bi.num_telefone AS VARCHAR(255)) AS num_telefone,
    CAST(bi.txt_email AS VARCHAR(255)) AS txt_email,
    CAST(bi.e_dependente AS VARCHAR(255)) AS e_dependente,
    CAST(bi.nom_plano AS VARCHAR(255)) AS nom_plano,
    CAST(bi.dat_inclusao AS DATE) AS data_inclusao,
    CAST(bi.dat_exclusao AS DATE) AS data_exclusao,
    CAST(bi.tipo_pessoa AS VARCHAR(255)) AS tipo_pessoa,
    CAST(bi.ind_sexo AS VARCHAR(255)) AS ind_sexo,
    CAST(bi.logradouro AS VARCHAR(255)) AS logradouro,
    CAST(bi.numero AS VARCHAR(255)) AS numero,
    CAST(bi.nrocep AS VARCHAR(255)) AS nrocep,
    CAST(bi.nmecidade AS VARCHAR(255)) AS nmecidade,
    CAST(bi.uf AS VARCHAR(255)) AS uf,
    'true' AS usuario_ativo,
    CURRENT_DATE AS dat_para_envio,
    NULL AS dat_enviado,
    'A' AS ind_acao,
    CAST(bi.cod_cliente_titular AS INTEGER) AS cod_cliente_titular,
    NULL AS num_carteira_titular
FROM prata.envio_beneficiarios_iron bi
INNER JOIN (
    SELECT
        cod_cliente,
        MAX(dat_para_envio) AS max_dat_para_envio
    FROM prata.iron_pessoa
    GROUP BY cod_cliente
) recent ON bi.cod_cliente = CAST(recent.cod_cliente AS VARCHAR)
INNER JOIN prata.iron_pessoa p
    ON bi.cod_cliente = CAST(p.cod_cliente AS VARCHAR)
   AND p.dat_para_envio = recent.max_dat_para_envio
WHERE p.usuario_ativo = 'false'
  AND EXISTS (
    SELECT 1
    FROM ouro.vw_base_beneficiario x
    WHERE x.cod_cliente = bi.cod_cliente
      AND (CAST(x.dat_exclusao AS DATE) IS NULL OR CAST(x.dat_exclusao AS DATE) > CURRENT_DATE)
      AND x.cod_empresa <> 91
)
  AND NOT EXISTS (
    SELECT 1
    FROM bronze.v1_geap_linha_cuidado_pessoa z
    WHERE CAST(z.cod_cliente AS VARCHAR) = bi.cod_cliente
      AND z.cod_linha_cuidado IN (2, 3, 5, 7)
)

UNION ALL

SELECT
    NULL AS id_iron,
    CAST(bi.cod_cliente AS INTEGER) AS cod_cliente,
    CAST(bi.num_carteira AS VARCHAR(255)) AS num_carteira,
    CAST(bi.nom_pessoa AS VARCHAR(255)) AS nom_pessoa,
    CAST(bi.dat_nascimento AS DATE) AS dat_nascimento,
    CAST(bi.num_documento AS VARCHAR(255)) AS num_documento,
    CAST(bi.num_telefone AS VARCHAR(255)) AS num_telefone,
    CAST(bi.txt_email AS VARCHAR(255)) AS txt_email,
    CAST(bi.e_dependente AS VARCHAR(255)) AS e_dependente,
    CAST(bi.nom_plano AS VARCHAR(255)) AS nom_plano,
    CAST(bi.dat_inclusao AS DATE) AS data_inclusao,
    CAST(bi.dat_exclusao AS DATE) AS data_exclusao,
    CAST(bi.tipo_pessoa AS VARCHAR(255)) AS tipo_pessoa,
    CAST(bi.ind_sexo AS VARCHAR(255)) AS ind_sexo,
    CAST(bi.logradouro AS VARCHAR(255)) AS logradouro,
    CAST(bi.numero AS VARCHAR(255)) AS numero,
    CAST(bi.nrocep AS VARCHAR(255)) AS nrocep,
    CAST(bi.nmecidade AS VARCHAR(255)) AS nmecidade,
    CAST(bi.uf AS VARCHAR(255)) AS uf,
    'true' AS usuario_ativo,
    CURRENT_DATE AS dat_para_envio,
    NULL AS dat_enviado,
    'A' AS ind_acao,
    CAST(bi.cod_cliente_titular AS INTEGER) AS cod_cliente_titular,
    NULL AS num_carteira_titular
FROM prata.envio_beneficiarios_iron bi
INNER JOIN (
    SELECT
        cod_cliente,
        MAX(dat_para_envio) AS max_dat_para_envio
    FROM prata.iron_pessoa
    GROUP BY cod_cliente
) recent ON bi.cod_cliente = CAST(recent.cod_cliente AS VARCHAR)
INNER JOIN prata.iron_pessoa p
    ON bi.cod_cliente = CAST(p.cod_cliente AS VARCHAR)
   AND p.dat_para_envio = recent.max_dat_para_envio
WHERE bi.usuario_ativo = 'true'
  AND (
        bi.nom_pessoa IS DISTINCT FROM p.nom_pessoa
     OR bi.dat_nascimento IS DISTINCT FROM p.dat_nascimento
     OR CAST(bi.num_documento AS VARCHAR) IS DISTINCT FROM p.num_documento
     OR bi.num_telefone IS DISTINCT FROM p.num_telefone
     OR bi.txt_email IS DISTINCT FROM p.txt_email
     OR bi.e_dependente IS DISTINCT FROM p.e_dependente
     OR bi.nom_plano IS DISTINCT FROM p.nom_plano
     OR bi.tipo_pessoa IS DISTINCT FROM p.tipo_pessoa
     OR bi.ind_sexo IS DISTINCT FROM p.ind_sexo
     OR bi.logradouro IS DISTINCT FROM p.logradouro
     OR bi.numero IS DISTINCT FROM p.numero
     OR bi.nrocep IS DISTINCT FROM p.nrocep
     OR bi.nmecidade IS DISTINCT FROM p.nmecidade
     OR bi.uf IS DISTINCT FROM p.uf
  )
  AND EXISTS (
    SELECT 1
    FROM ouro.vw_base_beneficiario x
    WHERE x.cod_cliente = bi.cod_cliente
      AND (CAST(x.dat_exclusao AS DATE) IS NULL OR CAST(x.dat_exclusao AS DATE) > CURRENT_DATE)
      AND x.cod_empresa <> 91
)
  AND NOT EXISTS (
    SELECT 1
    FROM bronze.v1_geap_linha_cuidado_pessoa z
    WHERE CAST(z.cod_cliente AS VARCHAR) = bi.cod_cliente
      AND z.cod_linha_cuidado IN (2, 3, 5, 7)
)
-- Validado via EXPLAIN: data_inclusao -> dat_inclusao / data_exclusao -> dat_exclusao
-- (envio_beneficiarios_iron); dat_exclusao de ouro.vw_base_beneficiario é varchar
-- (CAST AS DATE antes de comparar com CURRENT_DATE).
