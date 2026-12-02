-- =============================================================
-- 00_create_table.sql
-- Creates the stock_data table. Executed automatically by
-- src/load_to_mysql.py before loading the CSV, so you normally
-- don't run this file by hand.
-- =============================================================

DROP TABLE IF EXISTS stock_data;

CREATE TABLE stock_data (
    `Date`  DATE        NOT NULL,
    `Close` DOUBLE,
    High    DOUBLE,
    Low     DOUBLE,
    `Open`  DOUBLE,
    Volume  BIGINT,
    Ticker  VARCHAR(10) NOT NULL,
    PRIMARY KEY (Ticker, `Date`)
);
