// ============================================================================
// transformacoes.pq — Consultas Power Query (M) — Varejo e E-commerce, Equipe 28
// Cada bloco "// === nome ===" vira UMA consulta no Editor Avançado.
// Parâmetro pPasta: consulta em branco com o caminho da pasta dados-limpos\
// terminando em barra, entre aspas. Ex.: "C:\projeto\02-powerquery\dados-limpos\"
// ============================================================================

// === pPasta ===
"C:\projeto\MA2026-entrega-parcial\02-powerquery\dados-limpos\"

// === qClientes ===
let
    Fonte    = Csv.Document(File.Contents(pPasta & "clientes.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Cab      = Table.PromoteHeaders(Fonte, [PromoteAllScalars=true]),
    Tipos    = Table.TransformColumnTypes(Cab, {{"id_cliente", Int64.Type}, {"data_cadastro", type date}, {"ano_cadastro", Int64.Type}}, "en-US"),
    Aparar   = Table.TransformColumns(Tipos, {{"nome", Text.Trim, type text}, {"cidade", Text.Trim, type text}, {"email", each Text.Lower(Text.Trim(_)), type text}}),
    SemDup   = Table.Distinct(Aparar, {"id_cliente"}),
    SemNulos = Table.SelectRows(SemDup, each [id_cliente] <> null and [nome] <> null)
in
    SemNulos

// === qProdutos ===
let
    Fonte  = Csv.Document(File.Contents(pPasta & "produtos.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Cab    = Table.PromoteHeaders(Fonte, [PromoteAllScalars=true]),
    Tipos  = Table.TransformColumnTypes(Cab, {{"id_produto", Int64.Type}, {"preco", type number}, {"custo", type number}, {"margem_unit", type number}, {"margem_pct", Percentage.Type}}, "en-US"),
    SemDup = Table.Distinct(Tipos, {"id_produto"})
in
    SemDup

// === qPedidos ===
let
    Fonte   = Csv.Document(File.Contents(pPasta & "pedidos.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Cab     = Table.PromoteHeaders(Fonte, [PromoteAllScalars=true]),
    // Locale en-US: separador decimal "." e data ISO yyyy-mm-dd (evita o erro de data/decimal)
    Tipos   = Table.TransformColumnTypes(Cab, {{"id_pedido", Int64.Type}, {"id_cliente", Int64.Type}, {"data_pedido", type date}, {"frete", type number}, {"prazo_dias", Int64.Type}, {"valor_itens", type number}, {"valor_total", type number}, {"receita_valida", type number}}, "en-US"),
    SemDup  = Table.Distinct(Tipos, {"id_pedido"}),
    // Nulo/branco em pagamento -> "Não Informado" (padronização)
    Pgto    = Table.ReplaceValue(SemDup, null, "Não Informado", Replacer.ReplaceValue, {"forma_pagamento"}),
    Padroniza = Table.TransformColumns(Pgto, {{"status", Text.Proper, type text}, {"canal", Text.Trim, type text}}),
    Flag    = Table.AddColumn(Padroniza, "is_perda", each [status] = "Cancelado" or [status] = "Devolvido", type logical)
in
    Flag

// === qItens ===
let
    Fonte  = Csv.Document(File.Contents(pPasta & "itens.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Cab    = Table.PromoteHeaders(Fonte, [PromoteAllScalars=true]),
    Tipos  = Table.TransformColumnTypes(Cab, {{"id_pedido", Int64.Type}, {"id_produto", Int64.Type}, {"quantidade", Int64.Type}, {"desconto", Percentage.Type}, {"preco_unit", type number}, {"receita_liquida", type number}, {"custo_total", type number}, {"margem", type number}}, "en-US"),
    SemDup = Table.Distinct(Tipos, {"id_pedido", "id_produto"}),
    Valid  = Table.SelectRows(SemDup, each [quantidade] > 0 and [desconto] >= 0 and [desconto] <= 0.5)
in
    Valid

// === qCategoriaMes ===  (agregação + pivot/unpivot para análise de sazonalidade)
let
    Itens   = qItens,
    Ped     = Table.SelectColumns(qPedidos, {"id_pedido", "ano_mes", "status"}),
    Junta   = Table.NestedJoin(Itens, {"id_pedido"}, Ped, {"id_pedido"}, "P", JoinKind.Inner),
    Expande = Table.ExpandTableColumn(Junta, "P", {"ano_mes", "status"}),
    Valida  = Table.SelectRows(Expande, each [status] <> "Cancelado" and [status] <> "Devolvido"),
    Agrupa  = Table.Group(Valida, {"ano_mes", "categoria"}, {{"receita", each List.Sum([receita_liquida]), type number}, {"margem", each List.Sum([margem]), type number}}),
    // Largo -> longo (unpivot): uma linha por (mês, categoria, medida)
    Longo   = Table.UnpivotOtherColumns(Agrupa, {"ano_mes", "categoria"}, "medida", "valor")
in
    Longo
