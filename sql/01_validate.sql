-- =============================================================
-- 01_validate.sql
-- Checks that the loaded data is complete and valid.
-- Requires: stock_data loaded by src/load_to_mysql.py
-- =============================================================

-- DATA VALIDATION 

SELECT * 
FROM stock_data
LIMIT 10;

-- Validating the Rows

SELECT COUNT(*)
FROM stock_data;

-- Checking the Datatypes

describe stock_data;

-- How many unique Ticker Symbols

SELECT COUNT(distinct(Ticker)) as number_of_tickers
FROM stock_data;


-- Date Range 

SELECT Ticker, MIN(`Date`), MAX(`Date`)
FROM stock_data
GROUP BY Ticker;

-- Check duplicates 

SELECT Ticker, Date, COUNT(*)
FROM stock_data 
GROUP BY Ticker,Date
HAVING COUNT(*) > 1 ;


-- Invalid Values 

SELECT * 
FROM stock_data
WHERE Volume <= 0 OR `Close` <= 0 OR High <= 0 OR `Open` <= 0 OR Low <= 0;

SELECT * 
FROM stock_data 
WHERE Volume IS NULL OR `Date` IS NULL OR `Close` IS NULL OR High IS NULL OR Low IS NULL OR `Open` IS NULL OR Ticker is NULL;


-- Observations per company 

SELECT Ticker, COUNT(*)
FROM stock_data 
GROUP BY Ticker;
