WITH APS_SIRIO AS (
  SELECT DISTINCT
    UserCpf AS usercpf,
    NroContratado,
    DtaInscricao AS DtaInscricaoSirio
  FROM bronze.geap_pr491_atencao_primaria_saude
  WHERE NroContratado IN (23029196, 21007853) -- DF e SP
),

APS_IRON AS (
  SELECT DISTINCT
    IRS2.usuario_cpf AS cpf_aps,
    IRS2.usuario_dt_captacao_aps AS DtaInscricaoIron,
    IE.enquadramento
  FROM bronze.iron_enquadramento IE
  JOIN bronze.iron_resumo_saude IRS2
    ON IE.usuario_cod = IRS2.usuario_cod
  WHERE IE.competencia = (
    SELECT MAX(competencia)
    FROM bronze.iron_enquadramento
  )
    AND IE.enquadramento IN ('A','B','C','D','E')
),

/* =========================================================
   INTERNACAO_MAP: 1 linha por NroAutorizacao (sem duplicar)
   - Domiciliar se existir qualquer item domiciliar
   - Hospitalar se for internação (códigos/condições) e não for domiciliar
   ========================================================= */
INTERNACAO_MAP AS (
  SELECT
    F.autorizacao,
    F.Idcliente,
    CASE
      WHEN MAX(
        CASE
          WHEN F.NroServico IN (
            98012053,98012010,98012029,98012169,98012126,98012134,98012118,98012142,98012150,98012002,
            50000543,50000551
          )
          THEN 1 ELSE 0
        END
      ) = 1 THEN 'Domiciliar'
      ELSE 'Hospitalar'
    END AS TpoInt
  FROM "Prata"."faturamento_consolidado" F
  WHERE (
      (
        F.NroServico IN (
          60000023,60000015,60000040,60034068,60000066,60000082,60000090,60000104,60000112,60000120,60000139,60000147,60000155,60000163,
          60000031,60000058,60034076,60000074,60000201,60000228,60000244,60000279,60000317,60000295,60000171,60000180,60000198,60000210,
          60000236,60000252,60000260,60000309,60000287,60000503,60000511,60000520,60000538,60000546,60000554,60000562,60000570,60000651,
          60000660,60000678,60000589,60000597,60000600,60000619,60000627,60000635,60000643,60000694,60000708,60000716,60000724,60000732,
          60000740,60000759,60000767,60000775,60000783,60000791,60000805,60000813,60000821,60000830,60000848,60000856,60000864,60000872,
          60000880,60000899,60000902,60000910,60000929,60000937,60000945,60000953,60000961,60000970,60000988,60000996,60001003,60001011,
          60001020,60001038,60001046,60001054,60001062,60001070,60001089,60034394,60034408,60034416,60034424,60001097,60001100,60001119,
          60001127,60001135,60001143,60001151,60000686,60034084,60034092,60001160,60001178,60001186,60001194,60001208,60001216,60001224,
          60001232,60001240,60001259,60001267,60001275,60001283,60001291,60001305,60001313,60001321,60001330,60001348,60001356,60001364,
          60001372,60001380,60034599,60034602,60034610,60034629,60034637,60034645,60034653,60034661,60034670,60034688,60034696,60034700,
          60034718,60034726,60034734,60034742,60034750,60034769,60000430,60036311,60036320,60036338,60036346,60036354,60036362,60036370,
          60036389,60036397,60036400,60036419,60036427,60036435,60036443,60036451,60036460,60036478,60036486,60036508,60036516,60036524,
          60036532,60036540,60036559,60036567,60036575,60036583,60036591,60036605,60036613,60036621,60036630,60036648,60036656,60036664,
          60036672,60036680,60036710,60036729,60036737,60036745,95980016,95980032,95980059,95980024,95982213,95990160,95990194,95990151,
          95990186,98010794,98307240,98305441,98307215,98305867,98307231,98307177,98980190,98980599,98980602,98980114,98980033,98980220,
          98980025,98980092,98980203,98980211,98980181,98980238,98980254,98980130,98980157,98980173,98980246,98012118,98012126,98012169,
          98012134,98012142,98012150,98101218,98010883,98301080,98302981,98302973,98304879,98307223,98304887,98305840,98305859,98307193,
          98307169,98307185,98307207,98980262,98012002,98012010,98012029,98012053,
          60000384,60000384,60000384,60021535,60021535,60033533,60033533,95980105,98010441,98010603,98010603,98010611,98010670,98010670,
          98010670,98305590,98980009,98980050,98980050,50000543,50000551
        )
        AND F.NroServico NOT IN (97950017)
      )
      OR F.NroTpoGsp = 11
      AND F.NroServico NOT IN (97950017))
  GROUP BY F.autorizacao, F.Idcliente
),

/* =========================================================
   BASE: sem agregações; apenas flags por linha
   ========================================================= */
BASE AS (
  SELECT
    F.Idcliente,
    vw.IdadeAtual,
    vw.SglSexo,
    vw.UFResidencia,
    vw.FaixaEtaria,
    CAST(F.DtaAtendimento AS DATE) AS DtAtend,
    format_datetime(CAST(F.DtaAtendimento AS TIMESTAMP), 'yyyy-MM') AS AnoMes,
    F.Qtdpaga,
    F.VlrCalculado,
    F.autorizacao,
    F.CodCid1,
    F.tpointernacao_fat AS TpoInt,
    APS.NroContratado,
    APS.DtaInscricaoSirio,
    IRON.DtaInscricaoIron,
    CASE
      WHEN APS.usercpf IS NOT NULL AND APS.NroContratado = 23029196 THEN 'Sírio DF'
      WHEN APS.usercpf IS NOT NULL AND APS.NroContratado = 21007853 THEN 'Sírio SP'
      WHEN IRON.cpf_aps IS NOT NULL THEN 'Iron'
      ELSE 'Não'
    END AS APS,
    CASE
      WHEN APS.usercpf IS NOT NULL AND IRON.cpf_aps IS NOT NULL THEN 'Conflito'
      ELSE 'Não'
    END AS APS_Conflito,
    /* ------------ Tipo Evento Base ------------ */
    CASE
      WHEN F.NroServico IN (10101039,10101705,98910043,98910051,98910060,98910078,98910086,98910094,95980202,98910027,10101659,85070106,95100059,98910000,98910035)
        THEN 'Consulta de Urgencia'
      WHEN F.NroServico IN (
        10101080,10101195,10101128,10101209,10101284,10101217,10101454,10101241,10101233,10101330,10101349,10101357,
        10101047,10101225,10101403,10101268,10101144,10101136,10101152,10101411,10101250,10101160,10101055,10101381,
        10101420,10101276,10101071,10101292,10101438,83311254,10101098,10101306,10101187,10101322,10101314,10101373,
        10101705,10101179,10101462,10101390,10101578,10101560,10101063,10102000,10101365,10101659,10101012,98910019,
        95500405,95100067
      )
        THEN 'Consulta Eletiva'
      WHEN F.NroServico IN (50001213,98100378,98100386,98100408,98100416,98100777,98307550,40318656,98303961,50000837,50000845,50000560,97850012,50000144,10106146,50000462,97960187,50000586,97960179,20101236,50001205,50000705,10103023,10103031,20101090,10101110,10101446,50000535,50000527,20101074,10101470,41401565,20101341,20101210,97930407,98307380,98307398,98307401,50000691,10106030,10014,20101023,50000578,10101101,20101082,10073,20101015,10106154)
        THEN 'TEA'
      WHEN F.NroSubGrpSip IN (3030,3035,8102,8103,8104)
        THEN 'Oncologia'
      WHEN F.NroGrpSIP = 30
        THEN 'Terapias Exceto TEA'
      WHEN F.NroServico IN (
        97890014,97890022,97870552,97870560,97880060,97890049,97860115,97860131,97890065,97890057,97890030,
        97950238,97950246,97950254,97950262,97930172,97910104,97910112,97910023,97960209,97910074,97910031,
        97930148,97950270,97890073,97870579,97870587,97910120,97960209,97910139,97950203,97950211,97950220,
        97960080,97910082
      )
        THEN 'PGC'
      WHEN (F.NroServico IN (32080050,40808033,40808041,40808173,83310355,83310800,97850306) OR (vw.IdadeAtual BETWEEN 50 AND 69 AND vw.SglSexo = 'F'))
        THEN 'Mamografia'
      WHEN (F.NroServico IN (83310231,97850314) OR (vw.IdadeAtual BETWEEN 25 AND 64 AND vw.SglSexo = 'F'))
        THEN 'Papanicolau'
      WHEN (F.NroServico IN (28061624,28062515,40316130,40316149,40318478,40712141,40712150) OR (vw.IdadeAtual >= 50 AND vw.SglSexo = 'M'))
        THEN 'PSA'
      WHEN (F.NroServico IN (98304003,98304011,98304372,98304380,98304399,98304402,98304410,98304429,98304437,98310127,98403486,98403494,98405896,98411098,98411101,98411110,98411128) OR vw.IdadeAtual >= 40)
        THEN 'Colonoscopia'
      WHEN F.NroServico IN (20102038,20102160,20010052,20010079,20010249,20102011,20102020,20102089,20102097,20102100,20102127,40301623)
        THEN 'Cardiovascular'
      WHEN F.NroGrpSIP = 20
        THEN 'Exames'
      WHEN F.NroGrpSIP = 85
        THEN 'Odontologia'
      WHEN F.NroGrpSIP IN (81,80,82) OR F.NroGrpSIP IS NULL
        THEN 'MAT/MED'
      WHEN F.NroGrpSIP = 96
        THEN 'OPME'
      ELSE 'Outros'
    END AS TpoEvento_Base,

    /* ------------ FLAGS (0/1) ------------ */
    CASE WHEN vw.SglSexo = 'F' AND vw.IdadeAtual BETWEEN 50 AND 69
           AND F.NroServico IN (32080050,40808033,40808041,40808173,83310355,83310800,97850306)
           AND CAST(F.DtaAtendimento AS DATE) >= date_add('month', -12, current_date)
         THEN 1 ELSE 0 END AS fl_mammo_12m,

    CASE WHEN vw.SglSexo = 'F' AND vw.IdadeAtual BETWEEN 50 AND 69
           AND F.NroServico IN (32080050,40808033,40808041,40808173,83310355,83310800,97850306)
           AND CAST(F.DtaAtendimento AS DATE) >= date_add('month', -24, current_date)
         THEN 1 ELSE 0 END AS fl_mammo_24m,

    CASE WHEN vw.SglSexo = 'F' AND vw.IdadeAtual BETWEEN 25 AND 64
           AND F.NroServico IN (83310231,97850314)
           AND CAST(F.DtaAtendimento AS DATE) >= date_add('month', -12, current_date)
         THEN 1 ELSE 0 END AS fl_papa_12m,

    CASE WHEN vw.SglSexo = 'F' AND vw.IdadeAtual BETWEEN 25 AND 64
           AND F.NroServico IN (83310231,97850314)
           AND CAST(F.DtaAtendimento AS DATE) >= date_add('month', -24, current_date)
         THEN 1 ELSE 0 END AS fl_papa_24m,

    CASE WHEN vw.SglSexo = 'M' AND vw.IdadeAtual >= 50
           AND F.NroServico IN (28061624,28062515,40316130,40316149,40318478,40712141,40712150)
           AND CAST(F.DtaAtendimento AS DATE) >= date_add('month', -12, current_date)
         THEN 1 ELSE 0 END AS fl_psa_12m,

    CASE WHEN vw.SglSexo = 'M' AND vw.IdadeAtual >= 50
           AND F.NroServico IN (28061624,28062515,40316130,40316149,40318478,40712141,40712150)
           AND CAST(F.DtaAtendimento AS DATE) >= date_add('month', -24, current_date)
         THEN 1 ELSE 0 END AS fl_psa_24m,

    CASE WHEN F.NroServico IN (20102038,20102160,20010052,20010079,20010249,20102011,20102020,20102089,20102097,20102100,20102127,40301623) or regexp_like (F.CodCid1,'^(I10|I11|I12|I13|I50|E10|E11|E12|E13|E14|E66|E78)')
         THEN 1 ELSE 0 END AS fl_cid_cardio,

    CASE WHEN F.NroServico IN (
           10101080,10101195,10101128,10101209,10101284,10101217,10101454,10101241,10101233,10101330,10101349,10101357,
           10101047,10101225,10101403,10101268,10101144,10101136,10101152,10101411,10101250,10101160,10101055,10101381,
           10101420,10101276,10101071,10101292,10101438,83311254,10101098,10101306,10101187,10101322,10101314,10101373,
           10101705,10101179,10101462,10101390,10101578,10101560,10101063,10102000,10101365,10101659,10101012,98910019,
           95500405,95100067
         )
         THEN 1 ELSE 0 END AS fl_eletiva,

    CASE WHEN F.NroServico IN (10101039,10101705,98910043,98910051,98910060,98910078,98910086,98910094,95980202,98910027,10101659,85070106,95100059,98910000,98910035)
         THEN 1 ELSE 0 END AS fl_urgencia

  FROM "Prata"."faturamento_consolidado" F
  JOIN "bronze"."geap_vw_beneficiario" VW ON F.NroInscricao = vw.NroInscricao AND F.SeqCliente  = vw.SeqCliente
  LEFT JOIN APS_SIRIO APS ON VW.NroCpfCliente = APS.usercpf
  LEFT JOIN APS_IRON IRON ON CAST(VW.NroCpfCliente AS VARCHAR) = IRON.cpf_aps
  WHERE F.DtaAtendimento >= DATE '2024-01-01'
),

/* =========================================================
   AGG: agrega e calcula contagens por autorização/mês
   ========================================================= */
AGG AS (
  SELECT
    b.Idcliente,
    b.Autorizacao,
    b.AnoMes,
    MAX(b.IdadeAtual)    AS IdadeAtual,
    MAX(b.SglSexo)       AS SglSexo,
    MAX(b.UFResidencia)  AS UFResidencia,
    MAX(b.FaixaEtaria)   AS FaixaEtaria,
    MAX(b.CodCid1)       AS CodCid1,
    MAX(b.APS)           AS APS,
    MAX(b.APS_Conflito)  AS APS_Conflito,
    CAST(SUM(b.Qtdpaga) AS INTEGER)        AS QtdTotal,
    CAST(SUM(b.VlrCalculado) AS INTEGER)   AS ValorTotal,

    -- Contagens para score
    SUM(b.fl_mammo_12m) AS cnt_mammo_12m,
    SUM(b.fl_mammo_24m) AS cnt_mammo_24m,
    SUM(b.fl_papa_12m)  AS cnt_papa_12m,
    SUM(b.fl_papa_24m)  AS cnt_papa_24m,
    SUM(b.fl_psa_12m)   AS cnt_psa_12m,
    SUM(b.fl_psa_24m)   AS cnt_psa_24m,

    SUM(b.fl_cid_cardio) AS cnt_cid_cardio,
    SUM(b.fl_eletiva)    AS cnt_eletiva,
    SUM(b.fl_urgencia)   AS cnt_urgencia,

    -- Tipo evento final e tipo de internação mapeado
    COALESCE(arbitrary(im.TpoInt), MAX(b.TpoEvento_Base)) AS TpoEvento,
    arbitrary(im.TpoInt) AS TpoInt

  FROM BASE b
  LEFT JOIN INTERNACAO_MAP im
    ON b.autorizacao = im.autorizacao
  GROUP BY b.Idcliente, b.autorizacao, b.AnoMes
),

/* =========================================================
   YEARLY: 1 linha por beneficiário por ano
   - soma valores/contagens
   - conta autorizações de internação (DISTINCT)
   ========================================================= */
YEARLY AS (
  SELECT
    a.Idcliente,
    CAST(substr(a.AnoMes, 1, 4) AS INTEGER) AS Ano,

    -- Demografia (mantém a lógica do AGG)
    MAX(a.IdadeAtual)    AS IdadeAtual,
    MAX(a.SglSexo)       AS SglSexo,
    MAX(a.UFResidencia)  AS UFResidencia,
    MAX(a.FaixaEtaria)   AS FaixaEtaria,
    MAX(a.CodCid1)       AS CodCid1,
    MAX(a.APS)           AS APS,
    MAX(a.APS_Conflito)  AS APS_Conflito,

    -- Totais
    SUM(a.QtdTotal)      AS QtdTotal,
    SUM(a.ValorTotal)    AS ValorTotal,

    -- Somas anuais das flags (para cálculo dos scores)
    SUM(a.cnt_mammo_12m) AS cnt_mammo_12m,
    SUM(a.cnt_mammo_24m) AS cnt_mammo_24m,
    SUM(a.cnt_papa_12m)  AS cnt_papa_12m,
    SUM(a.cnt_papa_24m)  AS cnt_papa_24m,
    SUM(a.cnt_psa_12m)   AS cnt_psa_12m,
    SUM(a.cnt_psa_24m)   AS cnt_psa_24m,

    SUM(a.cnt_cid_cardio) AS cnt_cid_cardio,
    SUM(a.cnt_eletiva)    AS cnt_eletiva,
    SUM(a.cnt_urgencia)   AS cnt_urgencia,

    -- >>> Contagem de autorizações de internação (DISTINCT por ano)
    COUNT(DISTINCT CASE WHEN a.TpoInt IN ('Hospitalar','Domiciliar') THEN a.Autorizacao END) AS AutInt_QtdAutorizacoes,
    COUNT(DISTINCT CASE WHEN a.TpoInt = 'Hospitalar' THEN a.Autorizacao END) AS AutInt_Hospitalar,
    COUNT(DISTINCT CASE WHEN a.TpoInt = 'Domiciliar'  THEN a.Autorizacao END) AS AutInt_Domiciliar

  FROM AGG a
  GROUP BY a.Idcliente, CAST(substr(a.AnoMes, 1, 4) AS INTEGER)
)

SELECT
  y.Idcliente,
  y.IdadeAtual,
  y.SglSexo,
  y.UFResidencia,
  y.FaixaEtaria,
  y.CodCid1,
  y.Ano,
  y.APS,
  y.APS_Conflito,

  -- Scores individuais no nível anual (mesma lógica do original, usando as somas anuais)
  CASE
    WHEN (y.SglSexo='F' AND y.IdadeAtual BETWEEN 50 AND 69) THEN
      CASE WHEN y.cnt_mammo_12m > 0 THEN 0
           WHEN y.cnt_mammo_24m > 0 THEN 1
           ELSE 2 END
    WHEN (y.SglSexo='F' AND y.IdadeAtual BETWEEN 25 AND 64) THEN
      CASE WHEN y.cnt_papa_12m  > 0 THEN 0
           WHEN y.cnt_papa_24m  > 0 THEN 1
           ELSE 2 END
    WHEN (y.SglSexo='M' AND y.IdadeAtual >= 50) THEN
      CASE WHEN y.cnt_psa_12m   > 0 THEN 0
           WHEN y.cnt_psa_24m   > 0 THEN 1
           ELSE 2 END
    ELSE NULL
  END AS Score_Preventivos,

  CASE
    WHEN y.cnt_cid_cardio = 0 THEN 0
    WHEN y.cnt_cid_cardio = 1 THEN 1
    WHEN y.cnt_cid_cardio = 2 THEN 2
    WHEN y.cnt_cid_cardio > 2 THEN 3
    ELSE NULL
  END AS Score_Cardiovascular,

    cnt_eletiva AS Consultas_Eletivas,
    cnt_urgencia AS Consultas_Urgencia,
  
   -- >>> Novas métricas: autorizações de internação (por beneficiário/ano)
  y.AutInt_QtdAutorizacoes,
  y.AutInt_Hospitalar,
  y.AutInt_Domiciliar,

  (
    COALESCE(
      CASE
        WHEN (y.SglSexo='F' AND y.IdadeAtual BETWEEN 50 AND 69) THEN
          CASE WHEN y.cnt_mammo_12m > 0 THEN 0
               WHEN y.cnt_mammo_24m > 0 THEN 1
               ELSE 2 END
        WHEN (y.SglSexo='F' AND y.IdadeAtual BETWEEN 25 AND 64) THEN
          CASE WHEN y.cnt_papa_12m > 0 THEN 0
               WHEN y.cnt_papa_24m > 0 THEN 1
               ELSE 2 END
        WHEN (y.SglSexo='M' AND y.IdadeAtual >= 50) THEN
          CASE WHEN y.cnt_psa_12m > 0 THEN 0
               WHEN y.cnt_psa_24m > 0 THEN 1
               ELSE 2 END
        ELSE NULL
      END, 0
    )
    + COALESCE(
      CASE
        WHEN y.cnt_cid_cardio = 0 THEN 0
        WHEN y.cnt_cid_cardio = 1 THEN 1
        WHEN y.cnt_cid_cardio = 2 THEN 2
        WHEN y.cnt_cid_cardio > 2 THEN 3
        ELSE NULL
      END, 0
    )
    + COALESCE(
      CASE
        WHEN y.cnt_eletiva <= 3 THEN 0
        WHEN y.cnt_eletiva > 3 AND y.cnt_eletiva <= 5 THEN 1
        WHEN y.cnt_eletiva > 5 THEN 2
        ELSE NULL
      END, 0
    )
    + COALESCE(
      CASE
        WHEN y.cnt_urgencia = 0 THEN 0
        WHEN y.cnt_urgencia = 2 THEN 1
        WHEN y.cnt_urgencia > 2 THEN 2
        ELSE NULL
      END, 0
    )
  ) AS Score_Risco,

  -- Totais anuais
  y.QtdTotal,
  y.ValorTotal


FROM YEARLY y
ORDER BY y.Idcliente, y.Ano;