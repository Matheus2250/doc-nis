# Query: Remessas Gerais (faturamento SISGEAP + batimento TMS, agregado por GSP)

> Arquivo: `queries\Query's\Remessas Gerais.txt`
> Uso: visão geral de remessas de um contratado: itens de GSP do
> `faturamento_consolidado` enriquecidos com batimento TMS (TI029), guia
> finalizada (TI028), recepção terceirizada (TI026), situação calculada,
> recursos vinculados e totais agregados por GSP.

---

## 1. Objetivo

- CTE `FINAL`: itens de faturamento com dims de contratado (nome, classe, grupo
  econômico).
- CTE `CABECUDO`: deduplica por GSP e agrega as informações TMS (código da
  conta/remessa, protocolo externo), situação por CASE, flag de glosa e dados
  do recurso (GSP vinculada do tipo 18).
- SELECT final: soma valores por GSP — responde "qual o total informado,
  calculado e glosado por remessa do contratado, com situação e recurso?".

## 2. Fluxo geral (CTEs)

```
faturamento_consolidado (FT001)
├─ LEFT JOIN geap_d024_contratado (D024)      → NmeFantasia
├─ LEFT JOIN geap_d045_classe_contratado (D045)      ┐ dims de enriquecimento
├─ LEFT JOIN geap_pr166_grupo_economico_raiz_cnpj (PR166)  │ não consumidas
└─ LEFT JOIN geap_pr165_grupo_economico (PR165)      ┘ depois (mortas)
        ▼ FINAL
CABECUDO (SELECT DISTINCT)
├─ LEFT JOIN geap_ti028 ON NroGuiaFinalizada      → NroProtocoloExterno
├─ LEFT JOIN geap_ti029 ON num_grd = TI028.NroProtocoloExterno
│                          AND nrogsp = F.NroGspGEAP  → cod_ts_conta/num_grd/mes_ano_ref
├─ LEFT JOIN geap_ti026 ON NroGuiaFinalizada      → StaTransferido (situação)
├─ LEFT JOIN geap_ps01_servico ON NroServico      → nome do serviço
├─ LEFT JOIN geap_ps47_grupo_servico ON NroGrpServico → NmeGrpServico (sem alias)
└─ LEFT JOIN r (recursos: FINAL com NroTipoGuia = 18,
                 ROW_NUMBER por NroGspVinculada + NroContratado)
        ▼
SELECT final: SUM(VlrInformado/VlrCalculado/VlrGlosa) GROUP BY GSP...
└─ LEFT JOIN geap_d030_cliente (D030) ← join morto (não selecionado)
```

## 3. Tabelas envolvidas

| Tabela | Schema | Papel na query | Volume real |
|---|---|---|---|
| `faturamento_consolidado` | prata | Itens de GSP (fonte principal) | — (ver doc) |
| `geap_d024_contratado` | bronze | Nome fantasia do contratado | — |
| `geap_d045_classe_contratado` | bronze | Classe do contratado — não usada no resultado | — |
| `geap_pr166_grupo_economico_raiz_cnpj` | bronze | Raiz de CNPJ → grupo econômico — não usada no resultado | — |
| `geap_pr165_grupo_economico` | bronze | Nome do grupo econômico — não usada no resultado | — |
| `geap_ti028_guia_finalizada_tercerizada` | bronze | Guia finalizada × protocolo externo (remessa TMS) | — |
| `geap_ti029_batimento_remessa_tms` | bronze | Batimento conta TMS ↔ GSP (`num_grd`, `cod_ts_conta`, `mes_ano_ref`) | — |
| `geap_ti026_recepcao_tercerizada` | bronze | Estado de transferência da recepção (situação) | — |
| `geap_ps01_servico` / `geap_ps47_grupo_servico` | bronze | Nome do serviço / grupo de serviço | — |
| `geap_d030_cliente` | bronze | Cliente — join morto no SELECT final | — |

## 4. Chaves de junção

- `TI029.num_grd` = `TI028.NroProtocoloExterno` **e** `TI029.nrogsp` = `F.NroGspGEAP`
- `TI028.NroGuiaFinalizada` = `F.NroGuiaFinalizada` = `TI026.NroGuiaFinalizada`
- Recurso: `r.NroGspVinculada` = `F.NroGspGEAP` e `r.NroContratado` =
  `F.NroContratado` (GSP do tipo 18 vinculada à GSP original)
- `PS01.NroServico` = `F.NroServico`; `PS47.NroGrpServico` = `PS01.NroGrpServico`
- `CONCAT(D030.nroinscricao,'-',D030.seqcliente)` = `C.Beneficiario` (morto)

## 5. Detalhamento

- **`FINAL`**: projeção das colunas de item (`FT001`) + dims. `D045`/`PR166`/
  `PR165` nunca são consumidos em `CABECUDO` nem no final — **código morto**.
- **`CABECUDO`**: `SELECT DISTINCT`; junta o mundo TMS via TI028 → TI029 (a
  chave da remessa TMS vem de `TI028.NroProtocoloExterno`); situação por CASE
  sobre TI026/`Tabela`/`Dtaquitada`; subquery `r` marca o 1º recurso por GSP
  vinculada; produz `Existe_Glosa`, `TemRecurso`, `Rec_Lote`, `Rec_NroGsp`,
  `REC_Situação`, `Rec_Tabela`.
- **SELECT final**: agrega `SUM` dos três valores agrupando por
  GSP/remessa/etc.; `LEFT JOIN D030` sem uso.

## 6. Filtros e parâmetros

| Filtro | Onde | Observação |
|---|---|---|
| `F.NroContratado IN (21081158)` | WHERE (fim do `CABECUDO`) | **hardcoded** — contratado da demanda |
| `YEAR(COALESCE(F.Dtaentrada, TI026.DtaIntegracao, TI026.DtaImportacao)) >= 2023` | comentado | recorte por data de entrada |
| `F.Tabela = 'GUIA_QUITADA'` | comentado | só remessas quitadas |
| `F.NroLote / NroLoteContratado / NroGspGEAP / NroGspContratado / NroProtocolo / NroServico IN (...)` | comentados | recortes por remessa/serviço |

## 7. Regras de negócio

- **Situação** (CASE de `CABECUDO`, por prioridade): `Aguardando Liberação`
  (TI026 sem transferência com guia, ou `Tabela = 'Controle de Guias'`);
  `Processando Liberação` (StaTransferido = 0 com guia, ou
  FATURAMENTO/FATURAMENTO_OK sem quitação); `Remessa quitada (Pago)`
  (StaTransferido = 1 com UserId/DtaIntegracao, `Tabela = 'GUIA_QUITADA'` ou
  `Dtaquitada` preenchida); `Sem Finalização` (guia não finalizada); `Remessa
  Automática` (transferência automática); senão `Situação não Prevista`.
- `Existe_Glosa`: 'SIM' se `VlrGlosa > 0`.
- Recurso: GSP do tipo 18 (`NroTipoGuia = 18`) vinculada à GSP original;
  `TemRecurso` = 'Não' se não houver; senão 'Sim' com lote/GSP do 1º recurso.
- `Dtaentrada` coalesce `F.Dtaentrada`, `TI026.DtaIntegracao`, `TI026.DtaImportacao`.

## 8. Colunas de saída

| Coluna | Significado |
|---|---|
| `UF`, `NroContratado`, `NmeFantasia` | Prestador |
| `DtaEntrada`, `DtaQuitada` | Datas |
| `NroProtocolo`, `NroLote`, `NroLoteContratado`, `NroGspContratado` | Remessa |
| `NroTipoGuia`, `NroGspGEAP`, `NroGspVinculada` | GSP e tipo |
| `Situacao` | Situação calculada |
| `VlrInformado`, `VlrCalculado`, `VlrGlosa` | Totais (SUM, DECIMAL(12,2)) |
| `TemRecurso`, `Rec_Lote`, `Rec_NroGsp`, `Tabela` | Recurso vinculado e tabela |

## 9. Cuidados e limitações

1. **Joins mortos**: `D045`, `PR166`, `PR165` em `FINAL` e `D030` no SELECT
   final não influenciam o resultado; `PS47` provavelmente só alimenta
   `NmeGrpServico`, que não é projetado no final.
2. **Colunas sem origem explícita**: `Cidade` e `DesClasse` em `FINAL` e
   `NmeGrpServico` em `CABECUDO` não têm alias de tabela no SQL — dependem de
   existirem em alguma tabela do join (dims/PS47); validar antes de executar.
3. O `LEFT JOIN r` pode duplicar linhas se houver **mais de um recurso** por GSP:
   o ROW_NUMBER numera, mas o join não filtra `Rec_SequenciaRecurso = 1`.
4. `CAST AS DECIMAL(12,2)` no SUM pode truncar totais muito grandes.
5. Filtro de data comentado: sem ele, varre o histórico completo do contratado
   (e o join com TI029/TI026 por guia é caro).
6. `DtaEntrada` mistura datas de três origens diferentes (coalesce) — cuidado
   ao comparar com outras fontes.

## 10. Como usar numa demanda

1. Ajuste `F.NroContratado IN (...)` para o contratado da demanda.
2. Descomente filtros de `Tabela`, ano ou GSP/lote para restringir o escopo.
3. Leia os totais por `NroGspGEAP`/`NroLote`; `Situacao` para o estágio e
   `TemRecurso`/`Rec_NroGsp` para verificar reversões.

## 11. Referências relacionadas

- `prata\faturamento_consolidado.md` — fonte dos itens de GSP
- `bronze\geap_ti029_batimento_remessa_tms.md`, `bronze\geap_ti028_guia_finalizada_tercerizada.md`, `bronze\geap_ti026_recepcao_tercerizada.md`, `bronze\geap_d024_contratado.md` — integrações TMS
- `queries\remessa_reconciliacao_tms_sisgeap.md` — mesmo CASE de situação e conceito de recurso
- `relações\despesa.md` — junções de faturamento
