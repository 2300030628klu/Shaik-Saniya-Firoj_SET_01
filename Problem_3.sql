CREATE DATABASE IF NOT EXISTS retailmart_refunds;
USE retailmart_refunds;

DROP TABLE IF EXISTS published_refunds;
DROP TABLE IF EXISTS staged_refunds;
DROP TABLE IF EXISTS import_runs;
DROP TABLE IF EXISTS store_sales;

CREATE TABLE store_sales (
    store_id VARCHAR(10) PRIMARY KEY,
    sales_rupees INT NOT NULL
);

CREATE TABLE import_runs (
    import_id INT PRIMARY KEY,
    run_name VARCHAR(50) NOT NULL,
    terminal_reached TINYINT NOT NULL,
    status VARCHAR(20) NOT NULL
);

CREATE TABLE staged_refunds (
    seq_no INT PRIMARY KEY,
    import_id INT NOT NULL,
    refund_id VARCHAR(10) NOT NULL,
    store_id VARCHAR(10) NOT NULL,
    amount_rupees INT NOT NULL,
    FOREIGN KEY (import_id) REFERENCES import_runs(import_id)
);

CREATE TABLE published_refunds (
    import_id INT NOT NULL,
    refund_id VARCHAR(10) NOT NULL,
    store_id VARCHAR(10) NOT NULL,
    amount_rupees INT NOT NULL,
    PRIMARY KEY (import_id, refund_id),
    FOREIGN KEY (import_id) REFERENCES import_runs(import_id)
);

INSERT INTO store_sales (store_id, sales_rupees) VALUES
('S1', 4200),
('S2', 3100),
('S3', 5000);

INSERT INTO import_runs (import_id, run_name, terminal_reached, status) VALUES
(1, 'complete_input', 1, 'success'),
(2, 'incomplete_input_page1', 0, 'failed');

INSERT INTO staged_refunds (seq_no, import_id, refund_id, store_id, amount_rupees) VALUES
(1, 1, 'R1', 'S1', 260),
(2, 1, 'R2', 'S2', 100),
(3, 1, 'R3', 'S1', -40),
(4, 1, 'R2', 'S2', 100),
(5, 1, 'R4', 'S2', 380),
(6, 1, 'R5', 'S4', 70);

INSERT INTO published_refunds (import_id, refund_id, store_id, amount_rupees)
WITH valid_ranked AS (
    SELECT
        sr.import_id,
        sr.refund_id,
        sr.store_id,
        sr.amount_rupees,
        ROW_NUMBER() OVER (
            PARTITION BY sr.import_id, sr.refund_id
            ORDER BY sr.seq_no
        ) AS rn
    FROM staged_refunds sr
    JOIN import_runs r
        ON r.import_id = sr.import_id
    WHERE r.status = 'success'
      AND r.terminal_reached = 1
      AND sr.amount_rupees > 0
)
SELECT
    import_id,
    refund_id,
    store_id,
    amount_rupees
FROM valid_ranked
WHERE rn = 1;

SELECT 'Set 01' AS set_number, '22015246' AS roll_number;

SELECT
    import_id,
    refund_id,
    store_id,
    amount_rupees
FROM published_refunds
ORDER BY import_id, refund_id;

SELECT
    p.store_id,
    SUM(p.amount_rupees) AS refund_rupees,
    s.sales_rupees
FROM published_refunds p
JOIN store_sales s
    ON s.store_id = p.store_id
WHERE p.import_id = 1
GROUP BY p.store_id, s.sales_rupees
ORDER BY p.store_id;

WITH store_refunds AS (
    SELECT
        import_id,
        store_id,
        SUM(amount_rupees) AS refund_rupees
    FROM published_refunds
    GROUP BY import_id, store_id
)
SELECT
    r.import_id,
    r.run_name,
    r.status,
    CASE WHEN r.status = 'success' THEN SUM(sr.refund_rupees) ELSE NULL END AS matched_refund_rupees,
    CASE WHEN r.status = 'success' THEN SUM(s.sales_rupees) ELSE NULL END AS matched_sales_rupees,
    CASE
        WHEN r.status = 'success' AND SUM(s.sales_rupees) > 0
        THEN ROUND((SUM(sr.refund_rupees) * 100.0) / SUM(s.sales_rupees), 2)
        ELSE NULL
    END AS refund_pct_of_sales
FROM import_runs r
LEFT JOIN store_refunds sr
    ON sr.import_id = r.import_id
LEFT JOIN store_sales s
    ON s.store_id = sr.store_id
WHERE s.store_id IS NOT NULL OR r.status = 'failed'
GROUP BY r.import_id, r.run_name, r.status
ORDER BY r.import_id;

SELECT
    p.store_id,
    SUM(p.amount_rupees) AS outside_refund_rupees
FROM published_refunds p
LEFT JOIN store_sales s
    ON s.store_id = p.store_id
WHERE p.import_id = 1
  AND s.store_id IS NULL
GROUP BY p.store_id
ORDER BY p.store_id;

SELECT
    'Page count alone cannot confirm whether a paginated import completed because total pages vary with record volume and page size. Receiving one or more pages does not distinguish a small complete dataset from a truncated transfer interrupted by an error or timeout. Only a null next token confirms the terminal page.' AS explanation;
