# 02-powerquery — Transformações e dados limpos

- `transformacoes.pq`: parâmetro `pPasta` + 5 consultas M (`qClientes`, `qProdutos`, `qPedidos`, `qItens`, `qCategoriaMes`).
- `dados-limpos/*.csv`: saída tratada (datas ISO, decimais com ponto, sem duplicatas). Vieram da planilha `01-excel/varejo_ecommerce_tratado.xlsx`.

Tratamentos aplicados: tipagem com cultura `en-US`, `Trim`/`Lower`/`Proper`, remoção de duplicatas por chave, nulos de pagamento → "Não Informado", filtro de itens inválidos, `NestedJoin` + `Group` e `UnpivotOtherColumns`.

## Passo a passo
1. Excel novo → salvar `varejo_powerquery.xlsx`.
2. Dados → Obter Dados → Consulta em Branco → Editor Avançado: crie `pPasta` (ajuste o caminho) e cole cada bloco do `.pq` numa consulta com o nome indicado.
3. Fechar e Carregar Para → **Somente Conexão** + **Adicionar ao Modelo de Dados**.
4. Salve em `02-powerquery/` e inclua um print do painel Consultas.

> Escrito sem acesso ao Excel: se alguma etapa der erro, copie a mensagem e ajuste o passo indicado. Os `.pq` não foram executados aqui.
