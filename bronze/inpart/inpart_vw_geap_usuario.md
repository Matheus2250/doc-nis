# inpart_vw_geap_usuario

| Campo | Valor |
|---|---|
| Banco (Database) | `bronze` |
| Workgroup | `prd.predicta` |
| Região | `sa-east-1` |
| Origem | `InpartSaude` |

## Descrição

Usuários do Inpart (operadora GEAP e correlatos): nome, grupo de cliente,
perfil (ex.: Operadora Comum, Usuário Consulta), perfil alternativo, e-mail e
flag de ativo.

## Estrutura (colunas)

| # | Coluna | Tipo (inferido) | Descrição |
|---|---|---|---|
| 1 | idusuario | int | Id do usuário |
| 2 | nmusuario | string | Nome do usuário |
| 3 | idgrupocliente | int | Id do grupo de cliente |
| 4 | idperfil | int | Id do perfil |
| 5 | nmperfil | string | Nome do perfil |
| 6 | idperfilalternativo | int | Id do perfil alternativo |
| 7 | nmperfilalternativo | string | Nome do perfil alternativo |
| 8 | nmemail | string | E-mail |
| 9 | ativo | integer | Flag ativo (1 = ativo) |
| 10 | database_pred | string | Origem = `InpartSaude` |

## Amostra de dados (2 linhas)

| idusuario | nmusuario | idgrupocliente | idperfil | nmperfil | nmemail | ativo |
|---|---|---|---|---|---|---|
| 4124 | Kailany Cristina de Oliveira de Jesus | 144 | 27 | Usuário Consulta | kailany.jesus@geap.com.br | 1 |
| 11447 | PAULO HENRIQUE CARDOSO DE SOUZA | 144 | 1 | Operadora Comum | paulo.cardoso@geap.org.br | 1 |

## Observações

- E-mails contêm PII — cuidado em extrações para fora do ambiente.
- `idperfil` é usado em `inpart_vw_geap_cotacao_historico.idusuario` para
  identificar quem executou cada ação.

## Consultas de referência

```sql
-- Usuários ativos do grupo GEAP
SELECT idusuario, nmusuario, nmperfil, nmemail
FROM bronze.inpart_vw_geap_usuario
WHERE ativo = '1';
```
