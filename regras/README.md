# Regras — Demandas Recorrentes

Diferente de `queries\` (consultas SQL avulsas, reutilizáveis com ajuste de
parâmetro), esta pasta documenta **processos recorrentes** — demandas que se
repetem com o mesmo fluxo de trabalho, mas que envolvem mais de uma consulta
e/ou manipulação de arquivos externos (planilhas enviadas por terceiros,
templates de entrega). O objetivo é registrar o processo uma vez para que
qualquer execução futura da mesma demanda siga o mesmo padrão, sem precisar
redescobrir as regras a cada pedido.

## Índice

| Arquivo | Demanda | Resumo |
|---|---|---|
| [analise_remessa.md](analise_remessa.md) | Análise de Remessa | Reconciliar planilha de remessa/protocolo enviada pelo prestador contra a base SIGEAP/TMS, produzindo planilha de análise (base geral + análise agregada) |

## Convenção de cada arquivo de regra

- **Contexto**: por que a demanda existe, quem a solicita, com que frequência.
- **Entradas**: arquivos/parâmetros necessários a cada execução.
- **Processo**: passo a passo, incluindo pontos de decisão e como tratar
  exceções (ir para o campo/coluna de observação, não travar a entrega).
- **Saída**: formato final esperado (planilha, abas, colunas).
- **Cuidados**: armadilhas conhecidas de execuções anteriores.
