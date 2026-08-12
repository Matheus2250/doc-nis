-- Query: Detalhamento Assistencial de Conveniada (template parametrizado)
-- Validado via execução real no Athena (workgroup prd.predicta) em 2026-08-12,
-- caso de teste: nroconveniada=492 (TERRACAP), anomes 202505-202602, 2074 vidas.
--
-- Parâmetros de entrada da solicitação (substituir antes de rodar):
--   :nroconveniada   -> ex. 492
--   :anomes_ini      -> ex. 202505 (AAAAMM)
--   :anomes_fim      -> ex. 202602 (AAAAMM)
--   :total_vidas     -> vidas na conveniada na data-base (último mês), ex. 2074
--                       (usado apenas nos cálculos de frequência feitos fora do SQL,
--                        não é filtro de query)
--
-- Fonte: prata.faturamento_consolidado (F) JOIN prata.faturamento_eventos (E)
--        ON F.nrogsp=E.nrogsp AND F.nrofolha=E.nrofolha AND F.nroitem=E.nroitem
-- Valor: sempre F.vlrcalculado (nunca vlrtotalinformadoprestador)
-- Frequência: SUM(F.qtdpaga) / denominador (total de vidas, exceto terapias
--             onde o denominador é COUNT(DISTINCT F.idcliente) só de quem usou)

-- =====================================================================
-- 1) DESPESAS ASSISTENCIAIS — panorama geral por tipo de evento
--    (base para a Tabela 1 do relatório; % = valor / total geral)
-- =====================================================================
SELECT e.tpoevento,
       SUM(f.vlrcalculado) AS valor,
       SUM(f.vlrcalculado) * 100.0 / SUM(SUM(f.vlrcalculado)) OVER () AS pct
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
GROUP BY e.tpoevento
ORDER BY valor DESC;

-- =====================================================================
-- 2) CONSULTAS — frequência por beneficiário (denominador = total de vidas)
--    tpoevento IN ('Consulta Eletiva','Consulta de Urgência')
-- =====================================================================
WITH per_benef AS (
  SELECT f.idcliente, SUM(f.qtdpaga) AS qtd
  FROM prata.faturamento_consolidado f
  JOIN prata.faturamento_eventos e
    ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
  WHERE f.nroconveniada = :nroconveniada
    AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
    AND e.tpoevento IN ('Consulta Eletiva', 'Consulta de Urgência')
  GROUP BY f.idcliente
)
SELECT COUNT(*) AS benef_com_consulta,
       SUM(qtd) AS total_consultas,
       CAST(SUM(qtd) AS DOUBLE) / :total_vidas AS media_por_vida
FROM per_benef;
-- Para o gráfico de distribuição, agrupar `qtd` em faixas (ex. 1, 2-3, 4-6, 7-10, 11+)
-- e somar uma faixa "0" = :total_vidas - benef_com_consulta.

-- =====================================================================
-- 3) EXAMES — frequência por beneficiário + composição por nmesubgrpsip
-- =====================================================================
WITH per_benef AS (
  SELECT f.idcliente, SUM(f.qtdpaga) AS qtd
  FROM prata.faturamento_consolidado f
  JOIN prata.faturamento_eventos e
    ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
  WHERE f.nroconveniada = :nroconveniada
    AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
    AND e.tpoevento = 'Exames'
  GROUP BY f.idcliente
)
SELECT COUNT(*) AS benef_com_exame,
       SUM(qtd) AS total_exames,
       CAST(SUM(qtd) AS DOUBLE) / :total_vidas AS media_por_vida
FROM per_benef;

SELECT f.nmesubgrpsip, SUM(f.qtdpaga) AS qtd, SUM(f.vlrcalculado) AS valor
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'Exames'
GROUP BY f.nmesubgrpsip
ORDER BY qtd DESC;

-- =====================================================================
-- 4) TERAPIAS — exceto TEA e TEA (tpoevento já vem segmentado)
--    Denominador de frequência = COUNT(DISTINCT idcliente) SÓ de quem usou
-- =====================================================================
WITH per_benef AS (
  SELECT f.idcliente, SUM(f.qtdpaga) AS qtd
  FROM prata.faturamento_consolidado f
  JOIN prata.faturamento_eventos e
    ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
  WHERE f.nroconveniada = :nroconveniada
    AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
    AND e.tpoevento = 'Terapias (exceto TEA)'   -- trocar por 'Terapias (TEA)' para o segundo grupo
  GROUP BY f.idcliente
)
SELECT COUNT(*) AS benef_acompanhados,
       SUM(qtd) AS total_sessoes,
       CAST(SUM(qtd) AS DOUBLE) / COUNT(*) AS media_por_acompanhado
FROM per_benef;

SELECT f.nmesubgrpsip,
       COUNT(DISTINCT f.idcliente) AS benef,
       SUM(f.qtdpaga) AS qtd,
       SUM(f.vlrcalculado) AS valor
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'Terapias (exceto TEA)'      -- trocar para o grupo TEA conforme necessário
GROUP BY f.nmesubgrpsip
ORDER BY valor DESC;

-- =====================================================================
-- 5) INTERNAÇÕES — cada num_pedido distinto = 1 internação
--    Tipo: tpointrnacao_fat, com fallback em tpointernacao_reg quando vazio
-- =====================================================================
SELECT COUNT(DISTINCT e.num_pedido) AS qtd_internacoes
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'Internação';
-- Taxa de internação = qtd_internacoes / :total_vidas * 100

SELECT COALESCE(NULLIF(f.tpointernacao_fat, ''), f.tpointernacao_reg) AS tipo,
       COUNT(DISTINCT e.num_pedido) AS qtd
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'Internação'
GROUP BY 1
ORDER BY qtd DESC;

-- =====================================================================
-- 6) MATERIAIS E MEDICAMENTOS — top itens (nmeservico), % do subtotal do grupo
--    (excluir nmeservico NULL do ranking nomeado; reportar à parte se relevante)
-- =====================================================================
SELECT f.nmeservico, SUM(f.vlrcalculado) AS valor
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'MAT/MED'
  AND f.nmeservico IS NOT NULL
GROUP BY f.nmeservico
ORDER BY valor DESC
LIMIT 5;
-- % de cada item = valor / SUM(valor) do grupo MAT/MED completo (com NULLs incluídos no total)

-- =====================================================================
-- 7) ONCOLOGIA — abertura por nmesubgrpsip (macro) + detalhamento de
--    medicamentos (subconjunto de nmesubgrpsip que são medicamento/protocolo)
-- =====================================================================
SELECT f.nmesubgrpsip, SUM(f.vlrcalculado) AS valor, COUNT(DISTINCT f.idcliente) AS benef
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'Oncologia'
GROUP BY f.nmesubgrpsip
ORDER BY valor DESC;

SELECT COUNT(DISTINCT f.idcliente) AS benef_total_oncologia
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim
  AND e.tpoevento = 'Oncologia';
-- Tabela "Detalhamento de Medicamentos Oncológicos": restringir nmesubgrpsip a
-- ('MEDICAMENTO ANTINEOPLÁSICO INTRAVENOSO','MEDICAMENTO ANTINEOPLÁSICO ORAL',
--  'MEDICAMENTO COADJUVANTE EM ONCOLOGIA','Quimioterapia','Radioterapia')
-- e recalcular % sobre a soma desse subconjunto (não sobre o total de Oncologia,
-- que também inclui Material, OPME, Taxas, itens odontológicos etc.).

-- =====================================================================
-- 8) TOTAL GERAL (denominador da Tabela 1)
-- =====================================================================
SELECT SUM(f.vlrcalculado) AS valor
FROM prata.faturamento_consolidado f
JOIN prata.faturamento_eventos e
  ON f.nrogsp = e.nrogsp AND f.nrofolha = e.nrofolha AND f.nroitem = e.nroitem
WHERE f.nroconveniada = :nroconveniada
  AND f.anomes BETWEEN :anomes_ini AND :anomes_fim;
