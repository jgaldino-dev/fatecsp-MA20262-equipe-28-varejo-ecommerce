# 02-bancodedados-sql — Banco de dados relacional

Ordem de execução (SQLite 3.x ou PostgreSQL 14+; no PostgreSQL remova a linha `PRAGMA`):

| # | Arquivo | Conteúdo |
|---|---------|----------|
| 1 | `01_ddl.sql` | 4 tabelas (`cliente`, `produto`, `pedido`, `item_pedido`) com PK/FK/CHECK/índices + 4 views |
| 2 | `02_dml_carga.sql` | Carga dos dados tratados (900 / 56 / 3.500 / 5.891 linhas) |
| 3 | `03_consultas.sql` | Consultas da demonstração (SELECT, JOIN, GROUP BY) |

Demo rápida: `sqlite3 varejo.db < 01_ddl.sql && sqlite3 varejo.db < 02_dml_carga.sql && sqlite3 -header -column varejo.db < 03_consultas.sql` (ou DB Browser for SQLite).

## DER
```
cliente 1───< pedido 1───< item_pedido >───1 produto
```
Decisão de modelagem: colunas derivadas (receita, custo, margem, faixa) **não** são armazenadas; vivem na view `vw_itens_detalhado` (3FN, sem redundância). `02_dml_carga.sql` é gerado dos CSVs de `02-powerquery/dados-limpos/`.

## Resultados validados (batem com a planilha e com o DAX)
Receita válida R$ 4.056.972,45 · cancelamento 7,94% · devolução 4,09% · Informática R$ 1.660.240,42 · Moda é a maior margem (41,96%) e Informática a menor (9,98%).
