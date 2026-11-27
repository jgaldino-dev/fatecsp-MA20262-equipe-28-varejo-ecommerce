# Modelo Power Pivot e medidas DAX

## Relacionamentos (esquema estrela, 1:N, filtro único)
| De (lado 1) | Para (lado N) |
|---|---|
| `qClientes[id_cliente]` | `qPedidos[id_cliente]` |
| `qPedidos[id_pedido]` | `qItens[id_pedido]` |
| `qProdutos[id_produto]` | `qItens[id_produto]` |
| `Calendario[Data]` | `qPedidos[data_pedido]` |

Chaves: PK `id_cliente`, `id_produto`, `id_pedido`; `qItens` tem chave composta (`id_pedido`,`id_produto`).

## Tabela Calendário (Design → Nova Tabela; marcar como tabela de datas)
```dax
Calendario =
ADDCOLUMNS(
    CALENDAR(DATE(2024,1,1), DATE(2026,12,31)),
    "Ano", YEAR([Date]),
    "Mes", MONTH([Date]),
    "AnoMes", FORMAT([Date], "yyyy-mm"),
    "NomeMes", FORMAT([Date], "mmm"),
    "Trimestre", "T" & QUARTER([Date])
)
```
(Renomeie a coluna `Date` para `Data` ou ajuste o relacionamento.)

## Colunas calculadas
```dax
-- em qItens
Receita Linha = qItens[quantidade] * qItens[preco_unit] * (1 - qItens[desconto])
Custo Linha   = qItens[quantidade] * RELATED(qProdutos[custo])
```

## Medidas
```dax
Pedidos = DISTINCTCOUNT(qPedidos[id_pedido])

Receita Bruta = SUM(qItens[Receita Linha])

Receita Valida =
CALCULATE([Receita Bruta], qPedidos[status] <> "Cancelado", qPedidos[status] <> "Devolvido")

Receita Cancelada = CALCULATE([Receita Bruta], qPedidos[status] = "Cancelado")
Receita Devolvida = CALCULATE([Receita Bruta], qPedidos[status] = "Devolvido")
Receita Perdida   = [Receita Cancelada] + [Receita Devolvida]
Perda %           = DIVIDE([Receita Perdida], [Receita Bruta])

Custo Valido =
CALCULATE(SUM(qItens[Custo Linha]), qPedidos[status] <> "Cancelado", qPedidos[status] <> "Devolvido")

Margem = [Receita Valida] - [Custo Valido]
Margem % = DIVIDE([Margem], [Receita Valida])

Taxa Cancelamento =
DIVIDE(CALCULATE([Pedidos], qPedidos[status] = "Cancelado"), [Pedidos])
Taxa Devolucao =
DIVIDE(CALCULATE([Pedidos], qPedidos[status] = "Devolvido"), [Pedidos])

Ticket Medio =
DIVIDE(
    CALCULATE(SUM(qPedidos[valor_itens]), qPedidos[status] = "Entregue"),
    CALCULATE([Pedidos], qPedidos[status] = "Entregue"))

Receita Valida YoY =
VAR ant = CALCULATE([Receita Valida], SAMEPERIODLASTYEAR(Calendario[Data]))
RETURN DIVIDE([Receita Valida] - ant, ant)
```

## Valores de conferência (validar nesta ordem: Excel ↔ SQL ↔ DAX)
| Medida | Esperado |
|---|---|
| Pedidos | 3.500 |
| Receita Valida | ≈ R$ 4.056.972 |
| Taxa Cancelamento / Devolução | 7,94% / 4,09% |
| Receita Valida – Informática | ≈ R$ 1.660.240 |
| Receita Valida – Eletrônicos | ≈ R$ 1.391.686 |
| Margem % – Moda (maior) / Informática (menor) | ≈ 41,96% / 9,98% |
| Perda % – Redes Sociais (maior) / Site (menor) | ≈ 14,45% / 10,42% |

> Atenção: a aba Resumo da planilha mostra margem % incluindo cancelados (ex.: Informática 10,14%); o DAX/SQL usam só receita válida (9,98%). Explique a diferença na defesa.
