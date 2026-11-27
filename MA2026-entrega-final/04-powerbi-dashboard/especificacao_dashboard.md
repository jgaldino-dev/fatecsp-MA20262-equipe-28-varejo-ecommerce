# Especificação do Dashboard Power BI — Varejo e E-commerce (Equipe 28)

**Pergunta Central:** quais categorias e canais geram mais margem, e quanto da receita se perde com cancelamentos e devoluções?

**Fontes:** `varejo_powerquery.xlsx` (ou CSVs de `02-powerquery/dados-limpos/`). Relacionamentos e medidas: `03-powerpivot/modelo_e_medidas_dax.md`. Tema: `theme_varejo.json` (Exibir → Temas → Procurar).

## Página 1 — Visão Geral
- Cartões: Receita Valida, Margem %, Taxa Cancelamento, Taxa Devolucao, Ticket Medio.
- Linha: Receita Valida por `Calendario[AnoMes]`.
- Barras: Receita Valida por `canal`. Barras: Receita Valida por UF do cliente.
- Segmentadores: Ano, canal, status, UF.

## Página 2 — Produtos e Margem (KPI 1)
- Barras ordenadas: **Margem %** por `categoria` (formatação condicional: < 15% vermelho).
- Dispersão: Eixo X Receita Valida, Y Margem %, detalhe `categoria`, tamanho Margem.
- Matriz com drill-down: `categoria` → `nome_produto` com Receita, Margem, Margem %.
- Insight: Informática e Eletrônicos somam ~75% da receita mas têm as menores margens (≈10% e ≈13%).

## Página 3 — Perdas (KPI 2)
- Colunas empilhadas: Receita Cancelada + Receita Devolvida por `canal`.
- Matriz de calor `canal` × `categoria` com Receita Perdida.
- Cartões: Receita Perdida, Perda %. Tooltip com Taxa Cancelamento por canal.
- Insight: Redes Sociais tem a maior perda % (≈14,5%); em valor, App e Site em Informática/Eletrônicos concentram a perda.

## Validação antes de salvar `varejo_dashboard.pbix`
Receita Valida ≈ R$ 4,06 mi · Cancelamento 7,9% · Devolução 4,1%.
