-- ============================================================================
-- PROJETO: Varejo e E-commerce — Equipe 28
-- DISCIPLINA: Microinformática Aplicada (ILP590) — Fatec São Paulo (2º/2026)
-- DOCENTE: Prof. Veríssimo
-- ARQUIVO: 01_ddl.sql (Modelo relacional + views analíticas)
-- COMPATIBILIDADE: SQLite 3.x e PostgreSQL 14+
-- Pergunta Central: quais categorias e canais geram mais margem e quanto da
-- receita se perde com cancelamentos e devoluções?
-- ============================================================================
PRAGMA foreign_keys = ON;  -- SQLite (no PostgreSQL esta linha deve ser removida)

DROP VIEW IF EXISTS vw_perdas_canal;
DROP VIEW IF EXISTS vw_margem_categoria;
DROP VIEW IF EXISTS vw_resumo_geral;
DROP VIEW IF EXISTS vw_itens_detalhado;
DROP TABLE IF EXISTS item_pedido;
DROP TABLE IF EXISTS pedido;
DROP TABLE IF EXISTS produto;
DROP TABLE IF EXISTS cliente;

-- 1. Dimensão cliente
CREATE TABLE cliente (
    id_cliente     INTEGER      NOT NULL,
    nome           VARCHAR(100) NOT NULL,
    email          VARCHAR(150) NOT NULL,
    cidade         VARCHAR(80)  NOT NULL,
    uf             CHAR(2)      NOT NULL,
    data_cadastro  DATE         NOT NULL,
    CONSTRAINT pk_cliente PRIMARY KEY (id_cliente)
);
CREATE INDEX idx_cliente_uf ON cliente (uf);

-- 2. Dimensão produto
CREATE TABLE produto (
    id_produto    INTEGER       NOT NULL,
    nome_produto  VARCHAR(100)  NOT NULL,
    categoria     VARCHAR(60)   NOT NULL,
    preco         NUMERIC(12,2) NOT NULL,
    custo         NUMERIC(12,2) NOT NULL,
    CONSTRAINT pk_produto PRIMARY KEY (id_produto),
    CONSTRAINT chk_produto_valores CHECK (preco > 0 AND custo >= 0)
);
CREATE INDEX idx_produto_categoria ON produto (categoria);

-- 3. Fato pedido (1 linha por pedido)
CREATE TABLE pedido (
    id_pedido        INTEGER       NOT NULL,
    id_cliente       INTEGER       NOT NULL,
    data_pedido      DATE          NOT NULL,
    status           VARCHAR(20)   NOT NULL,
    canal            VARCHAR(30)   NOT NULL,
    forma_pagamento  VARCHAR(30)   NOT NULL,
    frete            NUMERIC(10,2) NOT NULL,
    prazo_dias       INTEGER       NOT NULL,
    CONSTRAINT pk_pedido PRIMARY KEY (id_pedido),
    CONSTRAINT fk_pedido_cliente FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente),
    CONSTRAINT chk_pedido_status CHECK (status IN ('Entregue','Cancelado','Devolvido','Em Trânsito')),
    CONSTRAINT chk_pedido_frete CHECK (frete >= 0 AND prazo_dias >= 0)
);
CREATE INDEX idx_pedido_cliente ON pedido (id_cliente);
CREATE INDEX idx_pedido_data    ON pedido (data_pedido);
CREATE INDEX idx_pedido_canal   ON pedido (canal);
CREATE INDEX idx_pedido_status  ON pedido (status);

-- 4. Fato item (1 linha por pedido x produto)
CREATE TABLE item_pedido (
    id_pedido   INTEGER       NOT NULL,
    id_produto  INTEGER       NOT NULL,
    quantidade  INTEGER       NOT NULL,
    desconto    NUMERIC(4,3)  NOT NULL DEFAULT 0,
    preco_unit  NUMERIC(12,2) NOT NULL,
    CONSTRAINT pk_item_pedido PRIMARY KEY (id_pedido, id_produto),
    CONSTRAINT fk_item_pedido  FOREIGN KEY (id_pedido)  REFERENCES pedido (id_pedido)   ON DELETE CASCADE,
    CONSTRAINT fk_item_produto FOREIGN KEY (id_produto) REFERENCES produto (id_produto),
    CONSTRAINT chk_item_valores CHECK (quantidade > 0 AND desconto >= 0 AND desconto <= 0.5 AND preco_unit > 0)
);
CREATE INDEX idx_item_produto ON item_pedido (id_produto);

-- ============================================================================
-- VIEWS ANALÍTICAS
-- Regra de negócio: receita válida = itens de pedidos que NÃO estão
-- Cancelados nem Devolvidos (alinhado ao KPI da planilha e ao DAX).
-- ============================================================================
CREATE VIEW vw_itens_detalhado AS
SELECT
    i.id_pedido, i.id_produto, p.categoria, o.canal, o.status, o.data_pedido,
    i.quantidade, i.desconto,
    ROUND(i.quantidade * i.preco_unit * (1 - i.desconto), 4) AS receita_liquida,
    ROUND(i.quantidade * p.custo, 4)                         AS custo_total,
    ROUND(i.quantidade * i.preco_unit * (1 - i.desconto) - i.quantidade * p.custo, 4) AS margem,
    CASE WHEN o.status IN ('Cancelado','Devolvido') THEN 0 ELSE 1 END AS is_valido
FROM item_pedido i
JOIN produto p ON p.id_produto = i.id_produto
JOIN pedido  o ON o.id_pedido  = i.id_pedido;

CREATE VIEW vw_margem_categoria AS
SELECT
    categoria,
    ROUND(SUM(receita_liquida), 2) AS receita_valida,
    ROUND(SUM(margem), 2)          AS margem_valida,
    ROUND(SUM(margem) * 100.0 / NULLIF(SUM(receita_liquida), 0), 2) AS margem_pct
FROM vw_itens_detalhado
WHERE is_valido = 1
GROUP BY categoria;

CREATE VIEW vw_perdas_canal AS
SELECT
    canal,
    ROUND(SUM(receita_liquida), 2) AS receita_bruta,
    ROUND(SUM(CASE WHEN status = 'Cancelado' THEN receita_liquida ELSE 0 END), 2) AS receita_cancelada,
    ROUND(SUM(CASE WHEN status = 'Devolvido' THEN receita_liquida ELSE 0 END), 2) AS receita_devolvida,
    ROUND(SUM(CASE WHEN is_valido = 0 THEN receita_liquida ELSE 0 END) * 100.0
          / NULLIF(SUM(receita_liquida), 0), 2) AS perda_pct
FROM vw_itens_detalhado
GROUP BY canal;

CREATE VIEW vw_resumo_geral AS
SELECT
    (SELECT COUNT(*) FROM pedido) AS total_pedidos,
    (SELECT ROUND(SUM(receita_liquida), 2) FROM vw_itens_detalhado WHERE is_valido = 1) AS receita_valida,
    (SELECT ROUND(100.0 * SUM(CASE WHEN status = 'Cancelado' THEN 1 ELSE 0 END) / COUNT(*), 2) FROM pedido) AS taxa_cancelamento_pct,
    (SELECT ROUND(100.0 * SUM(CASE WHEN status = 'Devolvido' THEN 1 ELSE 0 END) / COUNT(*), 2) FROM pedido) AS taxa_devolucao_pct;
