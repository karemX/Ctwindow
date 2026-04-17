DROP TABLE IF EXISTS demand1;
DROP TABLE IF EXISTS demand2;

CREATE TABLE demand1 (
  product  VARCHAR(10),
  location VARCHAR(10),
  sales    INT,
  refunds  INT
);

CREATE TABLE demand2 (
  product VARCHAR(10),
  day     INT,
  qty     FLOAT
);

INSERT INTO demand1 (product, location, sales, refunds) VALUES
  ('A', 'S1', 9, 2),
  ('B', 'S1', 8, 1),
  ('B', 'S1', 7, 3),
  ('B', 'S2', 51, 8),
  ('C', 'S2', 33, 10),
  ('D', 'S2', 12, 3),
  ('A', 'S2', 10, 2),
  ('B', 'S2', 152, 17),
  ('E', 'S3', 101, 23),
  ('C', 'S3', 73, 12),
  ('F', 'S3', 63, 19),
  ('F', 'S3', 23, 4),
  ('D', 'S3', 5, 0),
  ('A', 'S3', 5, 0);

INSERT INTO demand2 (product, day, qty) VALUES
  ('A', 1, 10),
  ('A', 2, 6),
  ('A', 3, 21),
  ('A', 4, 9),
  ('A', 5, 19),
  ('B', 1, 12),
  ('B', 2, 18),
  ('B', 3, 3),
  ('B', 4, 6),
  ('B', 5, 23);


  -- 1) Demande totale cumulée (running total) في demand2
SELECT
  day, product, qty,
  SUM(qty) OVER (ORDER BY day, product) AS cumul_total
FROM demand2
ORDER BY day, product;

-- 2) Demande totale cumulée par produit
SELECT
  product, day, qty,
  SUM(qty) OVER (PARTITION BY product ORDER BY day) AS cumul_par_produit
FROM demand2
ORDER BY product, day;

-- 3) Les 2 jours les moins performants par produit
WITH r AS (
  SELECT
    product, day, qty,
    ROW_NUMBER() OVER (PARTITION BY product ORDER BY qty ASC, day ASC) AS rn
  FROM demand2
)
SELECT product, day, qty
FROM r
WHERE rn <= 2
ORDER BY product, rn;

-- 4) % d’augmentation par rapport au jour précédent
SELECT
  product, day, qty,
  LAG(qty) OVER (PARTITION BY product ORDER BY day) AS qty_prev,
  CASE
    WHEN LAG(qty) OVER (PARTITION BY product ORDER BY day) IS NULL THEN NULL
    WHEN LAG(qty) OVER (PARTITION BY product ORDER BY day) = 0 THEN NULL
    ELSE 100.0 * (qty - LAG(qty) OVER (PARTITION BY product ORDER BY day))
              /  LAG(qty) OVER (PARTITION BY product ORDER BY day)
  END AS pct_aug
FROM demand2
ORDER BY product, day;

-- 5) Min et Max qty vendue par produit
SELECT
  product, day, qty,
  MIN(qty) OVER (PARTITION BY product) AS min_qty,
  MAX(qty) OVER (PARTITION BY product) AS max_qty
FROM demand2
ORDER BY product, day;

-- 6) 2ème plus grande et 2ème plus petite quantité (global)
WITH s AS (
  SELECT
    qty,
    DENSE_RANK() OVER (ORDER BY qty ASC)  AS r_asc,
    DENSE_RANK() OVER (ORDER BY qty DESC) AS r_desc
  FROM demand2
)
SELECT
  MAX(CASE WHEN r_desc = 2 THEN qty END) AS deuxieme_plus_grande,
  MAX(CASE WHEN r_asc  = 2 THEN qty END) AS deuxieme_plus_petite
FROM s;

-- 7) Par jour: produit avec qty la plus élevée
WITH r AS (
  SELECT
    day, product, qty,
    ROW_NUMBER() OVER (PARTITION BY day ORDER BY qty DESC, product) AS rn
  FROM demand2
)
SELECT day, product, qty
FROM r
WHERE rn = 1
ORDER BY day;

-- 8) ROW_NUMBER ordre croissant des ventes (sales) — demand1
SELECT
  product, location, sales, refunds,
  ROW_NUMBER() OVER (ORDER BY sales ASC, product, location) AS row_num_sales
FROM demand1
ORDER BY sales ASC, product, location;

-- 9) Top produits (rang 1 et 2) par location (sales) — demand1
WITH r AS (
  SELECT
    location, product, sales,
    DENSE_RANK() OVER (PARTITION BY location ORDER BY sales DESC) AS rk
  FROM demand1
)
SELECT location, product, sales, rk
FROM r
WHERE rk IN (1,2)
ORDER BY location, rk, product;

-- 10) Total des ventes des trois top produits par location
WITH r AS (
  SELECT
    location, product, sales,
    DENSE_RANK() OVER (PARTITION BY location ORDER BY sales DESC) AS rk
  FROM demand1
)
SELECT location, SUM(sales) AS total_top3
FROM r
WHERE rk <= 3
GROUP BY location
ORDER BY location;

-- 11) % de ventes de chaque location (sur total global)
WITH t AS (
  SELECT location, SUM(sales) AS sales_loc
  FROM demand1
  GROUP BY location
),
g AS (
  SELECT SUM(sales_loc) AS total_sales FROM t
)
SELECT
  t.location,
  t.sales_loc,
  ROUND(100.0 * t.sales_loc / g.total_sales, 2) AS pct_sales_location
FROM t CROSS JOIN g
ORDER BY t.location;

-- 12) Produits qui contribuent à 80% des ventes totales (Pareto)
WITH p AS (
  SELECT product, SUM(sales) AS sales_prod
  FROM demand1
  GROUP BY product
),
x AS (
  SELECT
    product, sales_prod,
    SUM(sales_prod) OVER () AS total_sales,
    SUM(sales_prod) OVER (ORDER BY sales_prod DESC, product) AS cumul_sales
  FROM p
)
SELECT
  product, sales_prod,
  ROUND(100.0 * cumul_sales / total_sales, 2) AS pct_cumul
FROM x
WHERE cumul_sales <= 0.8 * total_sales
ORDER BY sales_prod DESC, product;

-- 13) Valeur médiane des ventes (sales) — demand1
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY sales) AS median_sales
FROM demand1;

-- 14) Valeur médiane des ventes par location
SELECT
  location,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY sales) AS median_sales_loc
FROM demand1
GROUP BY location
ORDER BY location;

-- 15) Produit avec le taux de remboursement le plus élevé
WITH p AS (
  SELECT
    product,
    SUM(sales)   AS sales_sum,
    SUM(refunds) AS refunds_sum
  FROM demand1
  GROUP BY product
),
r AS (
  SELECT
    product,
    sales_sum,
    refunds_sum,
    CASE WHEN sales_sum = 0 THEN NULL
         ELSE 1.0 * refunds_sum / sales_sum
    END AS refund_rate
  FROM p
)
SELECT product, sales_sum, refunds_sum, refund_rate
FROM r
ORDER BY refund_rate DESC NULLS LAST
LIMIT 1;