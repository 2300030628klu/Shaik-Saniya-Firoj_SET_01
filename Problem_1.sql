CREATE DATABASE IF NOT EXISTS retailmart;
USE retailmart;

DROP TABLE IF EXISTS order_lines;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS stores;

CREATE TABLE stores (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(50) NOT NULL
);

CREATE TABLE products (
    sku INT PRIMARY KEY,
    item_name VARCHAR(50) NOT NULL
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    store_id INT NOT NULL,
    FOREIGN KEY (store_id) REFERENCES stores(store_id)
);

CREATE TABLE order_lines (
    line_id INT PRIMARY KEY,
    order_id INT NOT NULL,
    sku INT NOT NULL,
    ordered INT NOT NULL,
    shipped INT NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (sku) REFERENCES products(sku)
);

INSERT INTO stores (store_id, store_name) VALUES
(1, 'Central'),
(2, 'Harbour'),
(3, 'Hills');

INSERT INTO products (sku, item_name) VALUES
(11, 'Kettle'),
(12, 'Mixer');

INSERT INTO orders (order_id, store_id) VALUES
(21, 1),
(22, 2),
(23, 1);

INSERT INTO order_lines (line_id, order_id, sku, ordered, shipped) VALUES
(31, 21, 11, 8, 4),
(32, 21, 12, 3, 3),
(33, 22, 11, 5, 3),
(34, 23, 12, 2, 1);

SELECT 'Set 01' AS set_number, '22015246' AS roll_number;

SELECT
    s.store_id,
    p.sku,
    COALESCE(sh.missing_units, 0) AS missing_units
FROM stores s
CROSS JOIN products p
LEFT JOIN (
    SELECT
        o.store_id,
        ol.sku,
        SUM(ol.ordered - ol.shipped) AS missing_units
    FROM orders o
    JOIN order_lines ol
        ON ol.order_id = o.order_id
    GROUP BY o.store_id, ol.sku
) sh
    ON sh.store_id = s.store_id
    AND sh.sku = p.sku
ORDER BY s.store_id, p.sku;

WITH shortage_grid AS (
    SELECT
        s.store_id,
        s.store_name,
        p.sku,
        COALESCE(sh.missing_units, 0) AS missing_units
    FROM stores s
    CROSS JOIN products p
    LEFT JOIN (
        SELECT
            o.store_id,
            ol.sku,
            SUM(ol.ordered - ol.shipped) AS missing_units
        FROM orders o
        JOIN order_lines ol
            ON ol.order_id = o.order_id
        GROUP BY o.store_id, ol.sku
    ) sh
        ON sh.store_id = s.store_id
        AND sh.sku = p.sku
)
SELECT
    store_id,
    store_name
FROM shortage_grid
GROUP BY store_id, store_name
HAVING MAX(missing_units) <= 0
ORDER BY store_id;

SELECT
    'A query starting from order_lines only includes store-SKU pairs that actually appeared in orders, so absent combinations like store 2 with SKU 12 and store 3 with SKUs 11 and 12 are lost. Without those zero-shortage cells, store 3 disappears completely and cannot be identified as having no positive shortages.' AS explanation;
