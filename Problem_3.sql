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

