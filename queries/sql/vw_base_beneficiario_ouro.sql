-- =============================================================================
-- BASE BENEFICIÁRIO "OURO" (ATIVOS + CANCELADOS, NOME ANONIMIZADO)
-- Base única de todos os beneficiários: ativos (geap_relacao_de_beneficiarios_raw)
-- + cancelados ainda não presentes na base ativa, com dados cadastrais completos
-- e nome em MD5 (anonimização LGPD). Camada "ouro/gold" de beneficiários.
-- Documentação: ..\vw_base_beneficiario_ouro.md
-- Arquivo original documentado: queries\Query's\Vw base beneficiário OURO.txt
--
-- NOTAS DE RECONSTRUÇÃO:
--   * 32 colunas — ordem alinhada à view ouro.vw_base_beneficiario (posições
--     documentadas no .md conferem: 9 nom_cidade, 16 nom_bairro, 27 bairro,
--     29 nmecidade / nome_cidade no ramo 2).
-- =============================================================================
-- RECONSTRUÍDO a partir da documentação .md — SQL original indisponível.
-- Validado via EXPLAIN (correções aplicadas) em 2026-08-08.
--
-- CORREÇÕES APLICADAS (schema real das tabelas raw):
--   * tipo_pessoa → tipobeneficiario; indsexo → sglsexo; txtemail → email;
--     estado_civil → nmeestcivil; sglestado → uf; nmebairro → bairro;
--     numdocumento → nrocpfcliente; numcarteira → nvcarteira;
--     dddtelefone → nroddd; numtelefone → nrotelefone; codplano → nroplano;
--     numero_cidade_ibge → nrocidadeibge.
--   * 32ª coluna (antes NULL TODO) = numero_cidade_ibge — a view ouro tem
--     exatamente 32 colunas e esta é a última, conferindo com o .md.

-- Ramo 1 — beneficiários ativos (32 colunas na ordem da view ouro)
SELECT
    a.codcliente AS cod_cliente,
    a.nmecliente AS nom_pessoa,
    a.tipobeneficiario AS tipo_pessoa,                  -- coluna real: tipobeneficiario
    a.nmemae AS nom_mae,
    date_format(a.dtanascimento, 'yyyy-MM-dd HH:mm:ss') AS dat_nascimento,
    a.sglsexo AS ind_sexo,                              -- coluna real: sglsexo
    a.email AS txt_email,                               -- coluna real: email
    a.nmeestcivil AS estado_civil,                      -- coluna real: nmeestcivil
    a.nmecidade AS nom_cidade,                          -- posição 9 (documentada)
    a.uf AS sgl_estado,                                 -- coluna real: uf
    date_format(a.dtainscricao, 'yyyy-MM-dd HH:mm:ss') AS dat_inclusao,
    date_format(a.dtacancelamento, 'yyyy-MM-dd HH:mm:ss') AS dat_exclusao,
    a.nroconveniada AS cod_empresa,
    a.nroconveniada AS cod_participante,
    a.nrocpfcliente AS num_documento,                   -- coluna real: nrocpfcliente
    a.bairro AS nom_bairro,                             -- posição 16 (documentada); coluna real: bairro
    a.nvcarteira AS num_carteira,                       -- coluna real: nvcarteira
    a.nroddd AS ddd_telefone,                           -- coluna real: nroddd
    a.nrotelefone AS num_telefone,                      -- coluna real: nrotelefone
    a.idcliente,
    a.nroinscricao,
    a.seqcliente,
    a.nroplano AS cod_plano,                            -- coluna real: nroplano
    md5(to_utf8(a.nmecliente)) AS nom_cliente_cripto,
    a.logradouro,
    a.complemento,
    a.bairro,                                           -- posição 27 (documentada)
    a.nrocep,
    a.nmecidade,                                        -- posição 29, ramo 1 (coluna nmecidade)
    a.uf,
    a.nomevinculo,
    a.nrocidadeibge AS numero_cidade_ibge               -- 32ª coluna; coluna real: nrocidadeibge
FROM "bronze"."geap_relacao_de_beneficiarios_raw" a

UNION

-- Ramo 2 — cancelados sem registro ativo (mesmas 32 colunas)
SELECT
    a.codcliente AS cod_cliente,
    a.nmecliente AS nom_pessoa,
    a.tipobeneficiario AS tipo_pessoa,
    a.nmemae AS nom_mae,
    date_format(a.dtanascimento, 'yyyy-MM-dd HH:mm:ss') AS dat_nascimento,
    a.sglsexo AS ind_sexo,
    a.email AS txt_email,
    a.nmeestcivil AS estado_civil,
    a.nmecidade AS nom_cidade,
    a.uf AS sgl_estado,
    date_format(a.dtainscricao, 'yyyy-MM-dd HH:mm:ss') AS dat_inclusao,
    date_format(a.dtacancelamento, 'yyyy-MM-dd HH:mm:ss') AS dat_exclusao,
    a.nroconveniada AS cod_empresa,
    a.nroconveniada AS cod_participante,
    a.nrocpfcliente AS num_documento,
    a.bairro AS nom_bairro,
    a.nvcarteira AS num_carteira,
    a.nroddd AS ddd_telefone,
    a.nrotelefone AS num_telefone,
    a.idcliente,
    a.nroinscricao,
    a.seqcliente,
    a.nroplano AS cod_plano,
    md5(to_utf8(a.nmecliente)) AS nom_cliente_cripto,
    a.logradouro,
    a.complemento,
    a.bairro,
    a.nrocep,
    a.nmecidade AS nome_cidade,                         -- posição 29, ramo 2 (alias divergente — documentado no .md)
    a.uf,
    a.nomevinculo,
    a.nrocidadeibge AS numero_cidade_ibge
FROM "bronze"."geap_relacao_de_beneficiarios_cancelados_raw" a
WHERE NOT EXISTS (
    SELECT 1
    FROM "bronze"."geap_relacao_de_beneficiarios_raw" x
    WHERE x.codcliente = a.codcliente
)
