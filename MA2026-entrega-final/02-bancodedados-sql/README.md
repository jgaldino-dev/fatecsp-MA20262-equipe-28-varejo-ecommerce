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


## Validação

Os três scripts foram executados, na ordem indicada, em SQLite 3.50.4 com banco temporário em memória. As chaves estrangeiras estavam ativas; `PRAGMA integrity_check` retornou `ok` e `PRAGMA foreign_key_check` não retornou violações. Nenhum arquivo de banco foi persistido. Esta execução não valida compatibilidade com PostgreSQL.

- Estrutura: quatro tabelas, quatro views e sete índices explícitos.
- Carga: 900 clientes, 56 produtos, 3.500 pedidos e 5.891 itens.
- As nove consultas Q0–Q8 executaram sem erro, retornando respectivamente 1, 1, 8, 4, 4, 10, 23, 10 e 10 linhas.
- Os resultados SQL foram comparados com os valores DAX informados pelo usuário e as capturas de conferência: totais, oito categorias, anos e ticket médio coincidiram na precisão de exibição.

| Indicador | SQL e Excel/DAX |
|---|---:|
| Pedidos | 3.500 |
| Receita válida | R$ 4.056.972,45 |
| Custo válido | R$ 3.382.859,51 |
| Margem válida | R$ 674.112,94 |
| Cancelamento | 7,94% |
| Devolução | 4,09% |
| Ticket médio de pedidos entregues, sem frete | R$ 1.314,35 |
| Receita válida de 2024 | R$ 1.175.152,03 |
| Receita válida de 2025 | R$ 2.881.820,42 |

As oito categorias coincidiram em receita válida, margem em reais e margem percentual com a [documentação do modelo](../../MA2026-entrega-parcial/03-powerpivot/modelo_e_medidas_dax.md). Não foram necessárias correções nos scripts.

| Canal | Perda percentual — SQL |
|---|---:|
| App | 13,91% |
| Site | 10,42% |
| Marketplace | 12,37% |
| Redes Sociais | 14,45% |

