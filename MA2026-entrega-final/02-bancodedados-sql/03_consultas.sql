-- ============================================================================
-- 03_consultas.sql — Consultas para a demonstração ao vivo (SELECT/JOIN/GROUP BY)
-- Executar APÓS 01_ddl.sql e 02_dml_carga.sql.
-- ============================================================================

-- Q0. Conferência de carga (esperado: 900 | 56 | 3500 | 5891)
SELECT (SELECT COUNT(*) FROM cliente) AS clientes, (SELECT COUNT(*) FROM produto) AS produtos,
       (SELECT COUNT(*) FROM pedido) AS pedidos, (SELECT COUNT(*) FROM item_pedido) AS itens;

-- Q1. KPIs globais (esperado: receita válida ≈ 4.056.972,45 | cancel. 7,94% | devol. 4,09%)
SELECT * FROM vw_resumo_geral;

-- Q2. KPI 1 — Margem % por categoria (responde "quais categorias geram mais margem")
SELECT categoria, receita_valida, margem_valida, margem_pct
FROM vw_margem_categoria ORDER BY margem_pct DESC;

-- Q3. KPI 2 — Receita perdida por canal (cancelamentos + devoluções)
SELECT canal, receita_bruta, receita_cancelada, receita_devolvida, perda_pct
FROM vw_perdas_canal ORDER BY (receita_cancelada + receita_devolvida) DESC;

-- Q4. Margem por canal (JOIN + GROUP BY, apenas receita válida)
SELECT canal, ROUND(SUM(receita_liquida),2) AS receita, ROUND(SUM(margem),2) AS margem,
       ROUND(SUM(margem)*100.0/SUM(receita_liquida),2) AS margem_pct
FROM vw_itens_detalhado WHERE is_valido = 1
GROUP BY canal ORDER BY margem DESC;

-- Q5. Cruzamento canal x categoria: onde a perda é maior
SELECT canal, categoria,
       ROUND(SUM(CASE WHEN is_valido = 0 THEN receita_liquida ELSE 0 END),2) AS receita_perdida
FROM vw_itens_detalhado GROUP BY canal, categoria ORDER BY receita_perdida DESC LIMIT 10;

-- Q6. Evolução mensal da receita válida
SELECT SUBSTR(data_pedido,1,7) AS ano_mes, ROUND(SUM(receita_liquida),2) AS receita_valida
FROM vw_itens_detalhado WHERE is_valido = 1 GROUP BY SUBSTR(data_pedido,1,7) ORDER BY ano_mes;

-- Q7. Top 10 clientes por receita válida (JOIN de 4 tabelas)
SELECT c.id_cliente, c.nome, c.uf, ROUND(SUM(d.receita_liquida),2) AS receita
FROM vw_itens_detalhado d
JOIN pedido p  ON p.id_pedido  = d.id_pedido
JOIN cliente c ON c.id_cliente = p.id_cliente
WHERE d.is_valido = 1 GROUP BY c.id_cliente, c.nome, c.uf ORDER BY receita DESC LIMIT 10;

-- Q8. Receita válida por UF do cliente
SELECT c.uf, COUNT(DISTINCT p.id_pedido) AS pedidos, ROUND(SUM(d.receita_liquida),2) AS receita
FROM vw_itens_detalhado d JOIN pedido p ON p.id_pedido = d.id_pedido JOIN cliente c ON c.id_cliente = p.id_cliente
WHERE d.is_valido = 1 GROUP BY c.uf ORDER BY receita DESC;
