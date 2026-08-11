# Relações entre Tabelas do Banco `prata`

| Campo | Valor |
|---|---|
| Banco (Database) | `prata` (workgroup `prd.predicta`, região `sa-east-1`) |
| Objetivo | Mapear as junções (JOINs) possíveis entre as 60 tabelas |
| Complemento | Ver documentação individual das tabelas em `../prata/README.md` |

Este diretório mapeia as relações de tabelas que podem ser unidas por JOIN,
organizadas por domínio de negócio:

| Arquivo | Domínio |
|---|---|
| [cadastro.md](cadastro.md) | Cadastros mestres e dimensões (beneficiário, carteira, prestador, conveniada, plano, serviço...) |
| [receita.md](receita.md) | Receita/arrecadação (cobranças, desempenho, histórico de cálculo, custeio) |
| [despesa.md](despesa.md) | Despesa/pagamento (faturamento, guias, itens, remessas, relatórios 107/108) |
| [autorizacao_opme.md](autorizacao_opme.md) | Autorizações e OPME (pedidos, SLA, cotação, leilão) |
| [integracao_iron.md](integracao_iron.md) | Integração com a plataforma Iron |
| [inpart.md](inpart.md) | Domínio Inpart Saúde (19 views `inpart_vw_geap_*` do bronze) |

## Chaves principais por tabela

| Tabela | Chaves de junção |
|---|---|
| `beneficiario` / `beneficiario_snapshot` | `nroinscricao` + `seqcliente`, `cod_ts` (TopSaúde), `num_associado` (carteira) |
| `v1_geap_base_beneficiario` | `nroinscricao` + `seqcliente`, `idcliente`, `num_carteira`, `cod_plano` |
| `carteira_beneficiario*` | `nroinscricao` + `seqcliente`, `num_associado`, `competencia`, `nroplano` |
| `desempenho_carteira*` | `nroinscricao` + `seqcliente`, `competencia`, `nroplano`, `nroconveniada` |
| `receita_historico_calculo` | `nroinscricao` + `seqcliente`, `competencia`, `nroplano`, `nroconveniada`, `nrovldcusteio` |
| `arrecadacao_*` | `nroinscricao` + `seqcliente`, `competencia` |
| `tb_custeio_planos_geap` | `nroconveniada` + `nroplano` + `desfxaidade` + `nrovldcusteio` |
| `faturamento_consolidado` / `faturamento_opme_ppe` | `nrogsp`, `nroservico`, `idcliente`, `nrocartao`, `nroplano`, `nroconveniada`, `nrocontratado`, `nrosenhaautorizacao`, `anomes`/`year` |
| `faturamento_eventos` | `nrogsp` + `nrofolha` + `nroitem`, `nroservico`, `num_pedido` |
| `guia` | `nrogsp` (decimal — cast), `num_guia`, `nro_remessa_prestador`, `cod_prestador`, `idcliente`, `num_associado` |
| `guia_prestador` | `nrogsp`, `nrocontratado`, `nroprotocolo`, `nrolote` |
| `item` | `nrogsp` (double — cast), `num_guia`, `nro_remessa_prestador`, `cod_procedimento`, `num_associado` |
| `despesa_item` | `nroremessa`, `nrocontratado`, `cod_procedimento`, `num_associado`, `nroinscricao` |
| `pagamento` | `numero_guia_geap`, `numero_documento` (GSP), `numero_lote`, `numero_prestador`, `numero_beneficiario`, `numero_servico` |
| `remessa` | `nro_remessa_prestador`, `cod_prestador` |
| `remessa_inpart` | `senhaconvenio`, `num_autorizacao`, `num_grd` |
| `report107_*` | `nrogsp` / `numerododocumento`, `numerodoprotocolo`, `ano`+`mes` |
| `report108_*` | `"numero do documento"`, `"numero do protocolo"`, `"numero do prestador"`, `ano`+`mes` |
| `viw_rpt_report002` | `nrogsp`, `nrocontratado`, `nrolote`, `nrocarteira` |
| `autorizacao` | `numero_autorizacao`, `numero_beneficiario` (carteira), `numero_servico`, `numero_prestador` |
| `pedido_datas` | `num_pedido` + `num_seq_pedido` |
| `ts_v1_autorizacao*` | `num_pedido` + `num_seq_pedido`, `num_associado`, `cod_prestador` |
| `opme` | `senhaconvenio`, `nrocartao`, `nroservico`, `chavecotacao` |
| `opme_pedido` | `senhaconvenio`, `nrocartao`, `fonte` (SISGEAP/Inpart) |
| `faturamento_opme_sisgeap` | `nrosenhaautorizacao`, `nrocartao`, `nroleilao` |
| `beneficiarios_iron` / `envio_beneficiarios_iron` / `integracao_envio_iron` / `iron_pessoa` | `cod_cliente`, `num_carteira`, `cod_cliente_titular` |
| `prestador` | `cod_prestador` / `geap_nrocontratado` = `nrocontratado` |
| `dim_plano` | `nroplano` |
| `dim_conveniada` / `conveniada` | `nroconveniada` / `sglconveniada` |
| `dim_servico` | `nroservico` |
| `dim_geografica` | `nroua` / `abrua` |
| `dim_vinculo` | `nrovinculo` |
| `faixa_etaria` | `nroidade` ↔ `idade`; `desfxaidade` |
| `dim_calendario` | `data` ↔ datas/`competencia`; `ano_mes` ↔ `anomes` |

## Cuidados gerais com JOINs

1. **`nrogsp` com tipos diferentes**: `guia` é `decimal(38,0)`, `item` é `double`,
   `faturamento_consolidado`/`report107_quitados`/`viw_rpt_report002` são
   `bigint`. Usar `CAST(nrogsp AS BIGINT)` nos dois lados.
2. **Carteira**: `num_associado` (TMS), `num_carteira` (Iron/v1 base),
   `nrocartao`/`nrocarteira` (bigint, sem zeros à esquerda) e
   `numero_beneficiario` (decimal) representam a carteira em tabelas
   diferentes — normalizar para string e comparar dígitos (cuidado com zeros à
   esquerda e DV).
3. **`idcliente`** = `"nroinscricao-seqcliente"` (ex.: "1193063-0") — facilita
   joins entre `faturamento_consolidado`/`guia`/`item` e `beneficiario`.
4. **Período**: `competencia` é `date` (primeiro dia do mês); `anomes` é `int`
   (AAAAMM) ou `string` conforme a tabela; `dim_calendario.ano_mes` é 'AAAA-MM'.
   Normalizar com `date_format(competencia,'%Y%m')` ou `date_parse`.
5. **`data_snapshot`**: tabelas `_snapshot` têm partição `data_snapshot` — unir
   apenas fotos do mesmo mês (`data_snapshot = DATE 'YYYY-MM-01'`).
6. **Colunas com espaços/acentos** (`report108_*`): usar aspas duplas nos
   selects (`"numero do documento"`).
7. **Dimensões**: sempre considerar vigência (`dtainivalidade`/`dtafimvalidade`
   em `dim_plano`, `dim_servico`, `tb_custeio_planos_geap`) para joins por data.
