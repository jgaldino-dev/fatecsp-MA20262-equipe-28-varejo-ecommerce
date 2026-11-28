# Modelo Power Pivot e medidas DAX

## Relacionamentos (1:N, filtro único)
| De (lado 1) | Para (lado N) |
|---|---|
| `qClientes[id_cliente]` | `qPedidos[id_cliente]` |
| `qPedidos[id_pedido]` | `qItens[id_pedido]` |
| `qProdutos[id_produto]` | `qItens[id_produto]` |
| `Calendario[Data]` | `qPedidos[data_pedido]` |

Chaves: PK `id_cliente`, `id_produto`, `id_pedido`; `qItens` tem chave composta (`id_pedido`,`id_produto`).

`qCategoriaMes` permanece sem relacionamentos. `pPasta` fica somente como conexão, fora do modelo.

## Tabela Calendario — Power Query

Criada como consulta nula, carregada como conexão e adicionada ao Modelo de Dados. No Power Pivot, marcar como tabela de datas usando `Data`. São 1.096 datas contínuas de 01/01/2024 a 31/12/2026.

```powerquery
let
    Inicio = #date(2024, 1, 1),
    Fim = #date(2026, 12, 31),
    Datas = List.Dates(Inicio, Duration.Days(Fim - Inicio) + 1, #duration(1, 0, 0, 0)),
    Tabela = Table.FromColumns({Datas}, type table [Data = date]),
    Ano = Table.AddColumn(Tabela, "Ano", each Date.Year([Data]), Int64.Type),
    Mes = Table.AddColumn(Ano, "Mes", each Date.Month([Data]), Int64.Type),
    AnoMes = Table.AddColumn(Mes, "AnoMes", each Date.ToText([Data], "yyyy-MM", "pt-BR"), type text),
    NomeMes = Table.AddColumn(AnoMes, "NomeMes", each Date.ToText([Data], "MMM", "pt-BR"), type text),
    Trimestre = Table.AddColumn(NomeMes, "Trimestre", each "T" & Text.From(Date.QuarterOfYear([Data])), type text)
in
    Trimestre
```

## Colunas calculadas — qItens

Criar em Adicionar Coluna, usando a expressão após `=` e renomeando o cabeçalho.

```dax
receita_linha = qItens[quantidade] * qItens[preco_unit] * (1 - qItens[desconto])
custo_linha = qItens[quantidade] * RELATED(qProdutos[custo])
```

## Medidas

São 14 medidas, criadas separadamente na Área de Cálculo. O prefixo `m_` evita conflitos com nomes de colunas. Os exemplos usam `;`; substituir por `,` conforme a configuração do Excel.

### qPedidos — quatro medidas

```dax
m_pedidos:=DISTINCTCOUNT(qPedidos[id_pedido])

m_taxa_cancelamento:=DIVIDE(
    CALCULATE([m_pedidos]; qPedidos[status] = "Cancelado");
    [m_pedidos]
)

m_taxa_devolucao:=DIVIDE(
    CALCULATE([m_pedidos]; qPedidos[status] = "Devolvido");
    [m_pedidos]
)

m_ticket_medio:=DIVIDE(
    CALCULATE(SUM(qPedidos[valor_itens]); qPedidos[status] = "Entregue");
    CALCULATE([m_pedidos]; qPedidos[status] = "Entregue")
)
```

O ticket médio considera apenas pedidos entregues, sem frete.

### qItens — dez medidas

```dax
m_receita_bruta:=SUM(qItens[receita_linha])

m_receita_valida:=CALCULATE(
    [m_receita_bruta];
    qPedidos[status] <> "Cancelado";
    qPedidos[status] <> "Devolvido"
)

m_receita_cancelada:=CALCULATE([m_receita_bruta]; qPedidos[status] = "Cancelado")
m_receita_devolvida:=CALCULATE([m_receita_bruta]; qPedidos[status] = "Devolvido")
m_receita_perdida:=[m_receita_cancelada] + [m_receita_devolvida]
m_perda_pct:=DIVIDE([m_receita_perdida]; [m_receita_bruta])

m_custo_valido:=CALCULATE(
    SUM(qItens[custo_linha]);
    qPedidos[status] <> "Cancelado";
    qPedidos[status] <> "Devolvido"
)

m_margem_valida:=[m_receita_valida] - [m_custo_valido]
m_margem_pct:=DIVIDE([m_margem_valida]; [m_receita_valida])

m_receita_valida_yoy:=
VAR atual = [m_receita_valida]
VAR anterior =
    CALCULATE(
        [m_receita_valida];
        SAMEPERIODLASTYEAR(Calendario[Data])
    )
RETURN
    IF(
        HASONEVALUE(Calendario[Ano])
            && NOT(ISBLANK(atual))
            && NOT(ISBLANK(anterior));
        DIVIDE(atual - anterior; anterior);
        BLANK()
    )
```

A variação anual exige um único ano no contexto e receita nos dois períodos. Fica em branco para denominador zero ou contexto com vários anos. O Total Geral sem filtros fica em branco; um filtro de ano único permite o cálculo também no total.

### Formatação

- `m_pedidos`: número inteiro, zero casas.
- Taxas, `m_perda_pct`, `m_margem_pct` e `m_receita_valida_yoy`: porcentagem com duas casas.
- Receitas, custos, margem em reais, ticket e colunas calculadas: moeda R$ com duas casas.

A formatação altera apenas a exibição, sem arredondar as fórmulas.

## Valores de referência (Excel ↔ SQL ↔ DAX)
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


## Conferência realizada no Excel

Os resultados abaixo foram informados pelo usuário e conferidos nas capturas. A execução independente dos scripts SQL executada: totais, oito categorias, anos e ticket coincidiram com os resultados do Excel na precisão de exibição. Os extremos por canal foram confirmados em SQL; a comparação por canal com uma Tabela Dinâmica DAX continua pendente. Veja o [registro SQL](../../MA2026-entrega-final/02-bancodedados-sql/README.md).


| Medida | Resultado exibido |
|---|---:|
| `m_pedidos` | 3.500 |
| `m_taxa_cancelamento` | 7,94% |
| `m_taxa_devolucao` | 4,09% |
| `m_ticket_medio` | R$ 1.314,35 |
| `m_receita_bruta` | R$ 4.623.555,50 |
| `m_receita_valida` | R$ 4.056.972,45 |
| `m_receita_cancelada` | R$ 338.854,51 |
| `m_receita_devolvida` | R$ 227.728,54 |
| `m_receita_perdida` | R$ 566.583,05 |
| `m_perda_pct` | 12,25% |
| `m_custo_valido` | R$ 3.382.859,51 |
| `m_margem_valida` | R$ 674.112,94 |
| `m_margem_pct` | 16,62% |

O ticket foi confirmado independentemente em SQL: R$ 1.314,35, usando receita de itens de pedidos entregues dividida pela contagem distinta desses pedidos.

### Por ano — Linhas: Calendario[Ano]

| Ano | Receita válida | Variação anual |
|---|---:|---:|
| 2024 | R$ 1.175.152,03 | Em branco |
| 2025 | R$ 2.881.820,42 | 145,23% |
| Total Geral | R$ 4.056.972,45 | Em branco |

2026 não apresenta receita e ficou oculto automaticamente na Tabela Dinâmica após o ajuste da medida anual.

### Por categoria — Linhas: qProdutos[categoria]

| Categoria | Receita válida | Margem válida | Margem percentual |
|---|---:|---:|---:|
| Beleza | R$ 108.958,04 | R$ 38.633,28 | 35,46% |
| Brinquedos | R$ 77.989,71 | R$ 24.713,31 | 31,69% |
| Casa e Decoração | R$ 260.565,42 | R$ 77.591,28 | 29,78% |
| Eletrônicos | R$ 1.391.685,87 | R$ 184.669,49 | 13,27% |
| Esporte | R$ 288.449,18 | R$ 78.606,53 | 27,25% |
| Informática | R$ 1.660.240,42 | R$ 165.673,92 | 9,98% |
| Livros | R$ 61.906,42 | R$ 17.291,88 | 27,93% |
| Moda | R$ 207.177,39 | R$ 86.933,25 | 41,96% |
| Total Geral | R$ 4.056.972,45 | R$ 674.112,94 | 16,62% |

Moda lidera em margem percentual; Eletrônicos, em margem em reais. O percentual total usa receita e custo válidos totais, não a média simples das margens percentuais.

A observação na aba `Conferencia` explica que a margem original inclui cancelados e devolvidos, enquanto o modelo exclui ambos os status da receita e do custo. Isso explica aproximadamente 10,14% versus 9,98% em Informática.

## Evidências

As duas Tabelas Dinâmicas e a observação ficam juntas na aba `Conferencia` do [arquivo Excel](../02-powerquery/varejo_powerquery.xlsx).

- [Diagrama do modelo](./diagrama_modelo.png): quatro ligações 1:N e `qCategoriaMes` sem relacionamentos.
- [Lista de medidas DAX](./medidas_dax.png): 14 nomes; fórmulas longas parcialmente cortadas na captura. As expressões completas estão documentadas acima.
- [Conferência dos KPIs](./conferencia_kpis.png): resultados por ano e categoria e observação sobre margem.
