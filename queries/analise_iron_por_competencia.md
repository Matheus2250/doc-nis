# Query: Análise IRON por Competência (perfil demográfico e utilização 12M)

> Arquivo: `queries\Query's\Análise IRON por competência.txt`
> Uso: perfil demográfico e de utilização de saúde dos beneficiários IRON (APS) de uma
> competência — 1 linha por matrícula com status, estratificação, vinculação, agenda
> IRON e flags/métricas de consumo nos últimos 12 meses.

---

## 1. Objetivo

Para a competência configurada (enquadramento A–E), a query monta o retrato de cada
beneficiário IRON:

- **Demografia e cadastro**: idade, sexo, UF, faixa etária, nome, datas de
  inscrição/cancelamento.
- **Validação de vínculo**: `status` Ativo/Cancelado (regra de 3 meses) e
  deduplicação por CPF (`ordem = 1` = registro vigente).
- **Dados de saúde IRON**: estratificação atual e tempo de vinculação à APS (dias),
  agendamentos concluídos na agenda IRON.
- **Utilização (últimos 12 meses)** via `faturamento_consolidado`: consultas
  eletivas/urgência (quantidade paga), internações hospitalares (autorizações
  distintas), flag de internação domiciliar, flag de oncologia, imunoterapia, TEA,
  terapias, PGC, APS, exames, odontologia, MAT/MED, OPME.

O resultado permite responder, por exemplo:
- "Quantos beneficiários ativos havia na competência X? Qual o perfil (idade/sexo/UF)?"
- "Quantos tiveram evento oncológico, internação domiciliar/hospitalar ou consultas na janela?"
- "Qual o tempo de vinculação à APS e a estratificação vigente por matrícula?"

---

## 2. Fluxo geral (CTEs)

```
iron_enquadramento (competência) × geap_vw_beneficiario (CPF 11 dígitos)
   │  ROW_NUMBER por CPF (ordem) + CASE status Ativo/Cancelado
   ▼
BENEFICIARIO_VALIDO ──► BENEFICIARIO_ATIVO (ordem = 1)
        │
        ├──► IRS_DEDUP (iron_resumo_saude: 1 por CPF; MAX_BY data de captação)
        │        └──► IRON_AGENDA (agendamentos 'Completed' por usuario_cod)
        │
        ├──► INTERNACAO (faturamento NroTpoGsp=11, janela 12M)
        │        └──► INTERNACAO_MAP (DISTINCT autorização/GSP; Domiciliar/Hospitalar)
        │
        ├──► Imuno (autorizações com serviço de imunoterapia)
        ├──► Onco  (autorizações com subgrupo SIP oncológico)
        │        └──► FAT_BASE (faturamento + CASE TpoEvento_Base + flag Imuno/Onco)
        ▼
SELECT final: B LEFT JOIN FAT_BASE (F.idcliente = matrícula, janela 12M)
             LEFT JOIN IRS_DEDUP (cpf) ─► IRON_AGENDA (usuario_cod)
             LEFT JOIN INTERNACAO_MAP (nrogsp)
             → 1 linha por beneficiário da competência (GROUP BY)
```

---

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `iron_enquadramento` | bronze | População-alvo: CPF, `usuario_cod`, competência, enquadramento A–E | — |
| `geap_vw_beneficiario` | bronze | Demografia e cadastro (CPF, idade, sexo, UF, faixa etária, datas) | — |
| `iron_resumo_saude` | bronze | Estratificação atual e `usuario_dt_captacao_aps` (dedup por CPF) | — |
| `iron_agendamento` | bronze | Agendamentos com `agendamento_status` ('Completed') | — |
| `faturamento_consolidado` | prata | Utilização 12M: consultas, internações, oncologia, imunoterapia | ~226M |

> Tabelas `iron_*` e `geap_vw_beneficiario` não possuem documentação própria em
> `bronze\` — colunas citadas aqui são apenas as usadas pela query.

---

## 4. Chaves de junção

| Relação | Chaves |
|---|---|
| Enquadramento × beneficiário | `CAST(IE.usuario_cpf AS VARCHAR) = LPAD(CAST(VW.NroCpfCliente AS VARCHAR), 11, '0')` (CPF 11 dígitos) |
| Beneficiário × faturamento | `F.idcliente = CONCAT(NroInscricao, '-', SeqCliente)` |
| Beneficiário × resumo saúde | `B.cpf_padrao = IRS.usuario_cpf` |
| Resumo saúde × agenda | `IRS.usuario_cod = IA.usuario_cod` |
| Faturamento × internação | `F.nrogsp = IM.nrogsp` |
| Faturamento × imuno/onco | `F.autorizacao = IMU.autorizacao` / `F.autorizacao = OC.autorizacao` |

---

## 5. Detalhamento (CTE a CTE)

### `BENEFICIARIO_VALIDO`
- `iron_enquadramento` (competência + enquadramento A–E) × `geap_vw_beneficiario`
  pelo CPF padronizado com 11 dígitos (LPAD).
- `ROW_NUMBER() PARTITION BY NroCpfCliente` priorizando: sem cancelamento →
  cancelamento mais recente → inscrição mais recente; `ordem = 1` é o registro vigente.
- `status_validacao`: `'Cancelado'` quando o cancelamento ocorreu **≥ 3 meses antes**
  da competência (`date_diff('month', dtacancelamento, competência) >= 3`); senão `'Ativo'`.

### `BENEFICIARIO_ATIVO`
- Apenas `ordem = 1` (1 linha por CPF).

### `IRS_DEDUP`
- 1 linha por CPF em `iron_resumo_saude`; `MAX_BY(usuario_cod, usuario_dt_captacao_aps)`
  e `MAX_BY(usuario_estratificacao_atual, ...)` pegam o registro da captação mais recente.

### `IRON_AGENDA`
- Total de agendamentos `'Completed'` por `usuario_cod`.

### `INTERNACAO` / `INTERNACAO_MAP`
- Faturamento com `NroTpoGsp = 11`, excluindo `NroServico 97950017`, janela de 12 meses.
- `TpoInt`: `'Domiciliar'` se o serviço está na lista de 12 códigos domiciliares
  (98012053, 98012010, ..., 50000543, 50000551); senão `'Hospitalar'`.
- `INTERNACAO_MAP` deduplica por `(autorizacao, nrogsp, TpoInt)`.

### `Imuno` / `Onco`
- `Imuno`: autorizações com serviço na lista de imunoterapia (14 códigos 2010xxxx/2020xxxx).
- `Onco`: autorizações com `NroSubGrpSip IN (3030, 3035, 8102, 8103, 8104)`.

### `FAT_BASE`
- Faturamento (sem filtro de janela) + LEFT JOIN `Imuno`/`Onco` por autorização.
- `TpoEvento_Base` por CASE, nesta ordem de prioridade:
  1. `Consulta de Urgência` (lista de 15 serviços)
  2. `Consulta Eletiva` (lista de ~52 serviços)
  3. `Terapias (TEA)` (lista de 12 serviços)
  4. `Imunoterapia` (autorização tem item imuno)
  5. `Oncologia` (autorização tem item onco)
  6. `Terapias (exceto TEA)` (`NroGrpSIP = 30`, fora da lista TEA)
  7. `PGC` (lista de 35 serviços)
  8. `APS` (6 serviços)
  9. `Exames` (grupo SIP 20), `Odontologia` (85), `MAT/MED` (81/80/82 ou NULL),
     `OPME` (96), senão `Outros`.

### `SELECT` final
- 1 linha por beneficiário da competência; agrega as métricas da §8.

---

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `IE.enquadramento IN ('A','B','C','D','E')` | `BENEFICIARIO_VALIDO` | hardcoded — população APS/IRON |
| `IE.competencia = '202603'` | `BENEFICIARIO_VALIDO` | **hardcoded** — comentário do autor: "mudar para competência a ser conferida" |
| `F.DtaAtendimento >= date_add('month', -12, current_date)` e `< current_date` | `INTERNACAO`, `Imuno`, `Onco` e join final com `FAT_BASE` | janela móvel de 12 meses, relativa à data de execução |
| `NroServico NOT IN (97950017)` | `INTERNACAO` | exclui serviço específico de internação |

---

## 7. Regras de negócio

- **Status do beneficiário**: cancelamento ≥ 3 meses antes da competência → `Cancelado`;
  senão `Ativo` (cancelamento recente, < 3 meses, ainda conta como ativo).
- **Registro vigente**: `ROW_NUMBER` por CPF (ativo sem cancelamento primeiro, depois
  cancelamento mais recente, depois inscrição mais recente).
- **`TpoEvento_Base`**: hierarquia de prioridade do `FAT_BASE` (§5). Os flags
  `Imunoterapia`/`Oncologia` são por **autorização** — se qualquer item da autorização
  é imuno/onco, todos os itens dela são marcados.
- **`TpoInt`**: domiciliar por lista de serviços; o restante é hospitalar.
- **`TmpVinculacao`**: `date_diff('day', usuario_dt_captacao_aps, current_date)`.
- **`Teve_Utilizacao_Ultimos_12_Meses`**: `'SIM'` se `COUNT(F.idcliente) > 0` (qualquer
  evento de faturamento na janela).

---

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `Matricula` | `NroInscricao-SeqCliente` (concat) |
| `usuario_cod`, `cpf_padrao`, `NmeCliente` | Identificação IRON / CPF 11 dígitos / nome |
| `competencia`, `enquadramento` | Competência da análise e enquadramento A–E |
| `IdadeAtual`, `SglSexo`, `UFResidencia`, `FaixaEtaria` | Demografia (da `geap_vw_beneficiario`) |
| `status` | `Ativo`/`Cancelado` (regra de 3 meses) |
| `dtacancelamento` | Data de cancelamento (se houver) |
| `Flag_Oncologia` | `'SIM'`/`'NÃO'` — houve evento Oncológica na janela |
| `Flag_Domiciliar` | `'SIM'`/`'NÃO'` — houve internação domiciliar na janela |
| `Qtd_Internacoes_Hospitalares` | Autorizações distintas de internação hospitalar |
| `Qtd_Consulta_Eletiva` / `Qtd_Consulta_Urgencia` | Soma de `Qtdpaga` por tipo de consulta |
| `usuario_estratificacao_atual` | Estratificação IRON mais recente |
| `Iron_Consulta` | Agendamentos concluídos na agenda IRON |
| `TmpVinculacao` | Dias entre a captação na APS e hoje |
| `Teve_Utilizacao_Ultimos_12_Meses` | `'SIM'`/`'NÃO'` — houve faturamento na janela |

---

## 9. Cuidados e limitações

1. **Query provavelmente não executa como está**: `B.dtacancelamento` está no SELECT
   final mas **não** está no GROUP BY nem agregada — no Athena/Trino isso gera erro;
   corrigir com `MAX(B.dtacancelamento)` ou incluí-la no GROUP BY.
2. **Competência hardcoded** `'202603'`: trocar para a competência da demanda. O status
   é calculado em relação a ela, mas as janelas de utilização são móveis
   (`current_date`) — não alinhadas à competência.
3. **Custo alto**: `FAT_BASE` varre `faturamento_consolidado` inteiro (~226M linhas);
   o filtro de 12 meses é aplicado apenas no join do SELECT final, não no CTE.
4. **Dedup por CPF**: CPFs duplicados em `geap_vw_beneficiario` geram várias
   matrículas; `ordem = 1` escolhe uma, e a utilização é a da matrícula escolhida.
5. **`TpoInt` pode gerar duas linhas por autorização** (item domiciliar + item
   hospitalar na mesma GSP): `Qtd_Internacoes_Hospitalares` usa DISTINCT e não infla,
   mas `Flag_Domiciliar` e o contador hospitalar podem coexistir.
6. **Imuno/Onco por autorização**: consultas dentro de uma autorização com item
   imuno/onco são rotuladas Imunoterapia/Oncologia.
7. **`Iron_Consulta`** vem da agenda IRON (agendamentos), não do faturamento — não é
   comparável com `Qtd_Consulta_*`.
8. `group by` final é por matrícula + demografia + `usuario_cod`/`competencia`/
   `enquadramento`/`status` — a demografia é fixa por beneficiário.

---

## 10. Como usar numa demanda

1. Troque `IE.competencia = '202603'` pela competência a conferir.
2. (Opcional) restrinja `enquadramento` para um grupo específico.
3. Se o Athena acusar coluna não agregada (`dtacancelamento`), ajuste com MAX/GROUP BY.
4. Leia o resultado: `status` separa ativos/cancelados; `Flag_*` e `Qtd_*` dão a
   utilização; `TmpVinculacao` e `usuario_estratificacao_atual` dão o quadro APS/IRON.

---

## 11. Referências relacionadas

- `relações\integracao_iron.md` — integração IRON (enquadramento, resumo de saúde)
- `prata\iron_pessoa.md` — espelho IRON em prata (contexto da plataforma)
- `prata\faturamento_consolidado.md` — tabela central de eventos de saúde
- `prata\beneficiario.md` — cadastro de beneficiários (contexto `geap_vw_beneficiario`)
