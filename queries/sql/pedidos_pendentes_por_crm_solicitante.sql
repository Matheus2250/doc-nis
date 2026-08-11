-- =============================================================================
-- PEDIDOS PENDENTES DE ANÁLISE — por CRM de médico solicitante
-- Lista pedidos de autorização (prata.ts_v1_autorizacao) ainda pendentes de
-- análise (ind_pendente_ped = 'S'), filtrados por uma lista de médicos
-- solicitantes (CRM + UF do CRM) — acompanhamento/tratativa de casos em aberto
-- por profissional.
-- Documentação: ..\pedidos_pendentes_por_crm_solicitante.md
--
-- NOVO — criado para demanda pontual (lista de 33 médicos, predominantemente
-- Ortopedia/Traumatologia, Neurocirurgia, Anestesiologia e Clínica Médica —
-- RJ/SE/AL/DF). Executado e validado no Athena (workgroup prd.predicta) em
-- 2026-08-07 — resultado real: 201 pedidos / 1.053 sequências pendentes.
--
-- PARÂMETRO: lista de médicos na CTE `medicos` (crm_solicitante, uf_crm_solicitante).
-- IMPORTANTE: crm_solicitante sozinho NÃO é chave confiável — o mesmo número de
-- CRM aparece associado a UFs/nomes completamente diferentes na base (erro de
-- digitação/reuso). Sempre casar crm_solicitante + uf_crm_solicitante juntos.
-- =============================================================================

WITH medicos (crm_solicitante, uf_crm_solicitante, nome_medico_lista, especialidade) AS (
    VALUES
        ('52631256','RJ','ALEXANDRE ANTONIO SAYÃO','ORTOPEDIA E TRAUMATOLOGIA'),
        ('52545086','RJ','ANTONIO HENRIQUE RAPOSO','NEUROCIRURGIA'),
        ('52835935','RJ','BERNARDO MICHEL MERCANTE','ORTOPEDIA E TRAUMATOLOGIA'),
        ('52663077','RJ','BRUNO FABRIZIO FERREIRA DA SILVA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('3637','SE','CARLOS CARVALHO EPITACIO PEREIRA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('830500','RJ','DELANO GONCALVES TEIXEIRA','MÉDICO CLÍNICO'),
        ('3834','SE','DIEGO BENONE SANTOS NETO','ORTOPEDIA E TRAUMATOLOGIA'),
        ('5201230280','RJ','FERNANDA DALLAGNOL','ORTOPEDIA E TRAUMATOLOGIA'),
        ('1110187','RJ','GEORGE FRANCISCO TAVARES NETO','NEUROCIRURGIA'),
        ('1024582','RJ','LUCAS ALMEIDA RIBEIRO','ORTOPEDIA E TRAUMATOLOGIA'),
        ('1080547','RJ','LUCAS BARRETO PAES OLIVEIRA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('540344','RJ','MARCELO NOGUEIRA KOKIS','ORTOPEDIA E TRAUMATOLOGIA'),
        ('1129295','RJ','MATHEUS DE SA TORRES','ORTOPEDIA E TRAUMATOLOGIA'),
        ('1094963','RJ','MATHEUS GUILHON MARTELOTTA PENEDA DOS SANTOS','ORTOPEDIA E TRAUMATOLOGIA'),
        ('52812064','RJ','MAURICIO TARRAGO VIANA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('1106279','RJ','RICARDO CASTRO DE OLIVEIRA FILHO','NEUROCIRURGIA'),
        ('521046993','RJ','RENAN HERBERT FERREIRA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('4254','AL','ROBERTA CAVALCANTE MONTEIRO','ANESTESIOLOGIA'),
        ('52988570','RJ','RODRIGO CARRIELLO MATOS','ORTOPEDIA E TRAUMATOLOGIA'),
        ('5201079271','RJ','THIAGO FERREIRA DA SILVA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('5201103022','RJ','WALTER FARCKS','ORTOPEDIA E TRAUMATOLOGIA'),
        ('6520','AL','VITOR HUGO HONORATO PEREIRA','NEUROCIRURGIA'),
        ('24485','DF','JORGE HENRIQUE CARLOS AIRES','ORTOPEDIA E TRAUMATOLOGIA'),
        ('27963','DF','MARCUS VINICIUS SANTANA SILVA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('22804','DF','JHEFFERSON BRANDAO BRETA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('22222','DF','PEDRO LEANDRO CAVALCANTE RIBEIRO','ORTOPEDIA E TRAUMATOLOGIA'),
        ('18843','DF','THIAGO ALVES CERQUEIRA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('33092','DF','EMILIO MACEDO ALVES','NEUROCIRURGIA'),
        ('26434','DF','LUAN DE GOIS LUCAS','ORTOPEDIA E TRAUMATOLOGIA'),
        ('33044','DF','FABIANO STUMPT LUTZ','ORTOPEDIA E TRAUMATOLOGIA'),
        ('31599','DF','RUDY ALVES COSTA','ORTOPEDIA E TRAUMATOLOGIA'),
        ('25338','DF','TALES GERVAZONI DEBOM','ORTOPEDIA E TRAUMATOLOGIA'),
        ('23899','DF','RODRIGO DO CARMO SILVA','ORTOPEDIA E TRAUMATOLOGIA')
)
-- =============================================================================
-- BLOCO 1 — 1 linha por PEDIDO (grão solicitado na demanda: uf, data entrada,
-- num_pedido, paciente, médico, CRM)
-- =============================================================================
SELECT
    V1.uf_crm_solicitante                  AS uf,
    MIN(date(V1.data_soliticao_seq))       AS data_entrada,
    V1.num_pedido,
    MAX(V1.nome_associado)                 AS nome_paciente,
    MAX(V1.nome_profissional_solicitante)  AS nome_medico,
    V1.crm_solicitante                     AS crm,
    MAX(M.nome_medico_lista)               AS nome_medico_lista,
    MAX(M.especialidade)                   AS especialidade,
    COUNT(*)                               AS qtd_sequencias_pendentes
FROM prata.ts_v1_autorizacao V1
INNER JOIN medicos M
    ON V1.crm_solicitante = M.crm_solicitante
   AND V1.uf_crm_solicitante = M.uf_crm_solicitante
WHERE V1.ind_pendente_ped = 'S'
GROUP BY V1.uf_crm_solicitante, V1.num_pedido, V1.crm_solicitante
ORDER BY uf, nome_medico_lista, data_entrada;

-- =============================================================================
-- BLOCO 2 — DETALHE por sequência (auditoria/drill-down, se necessário)
-- =============================================================================
-- SELECT
--     V1.uf_crm_solicitante AS uf, date(V1.data_soliticao_seq) AS data_entrada,
--     V1.num_pedido, V1.num_seq_pedido, V1.nome_associado AS nome_paciente,
--     V1.nome_profissional_solicitante AS nome_medico, V1.crm_solicitante AS crm,
--     V1.nom_situacao_pedido, V1.nom_situacao_seq
-- FROM prata.ts_v1_autorizacao V1
-- INNER JOIN medicos M
--     ON V1.crm_solicitante = M.crm_solicitante AND V1.uf_crm_solicitante = M.uf_crm_solicitante
-- WHERE V1.ind_pendente_ped = 'S'
-- ORDER BY uf, nome_medico, data_entrada;
