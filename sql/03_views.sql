-- =============================================================
-- 03_views.sql

-- =============================================================

-- Base view: daily close-to-close return per ticker (used by several views below)

CREATE OR REPLACE VIEW daily_returns AS
SELECT Ticker, `Date`, `Close`, Volume, Previous_Close,
(`Close` - Previous_Close) / Previous_Close AS Daily_Return
FROM (
SELECT Ticker, `Date`, `Close`, Volume,
LAG(`Close`) OVER (PARTITION BY Ticker ORDER BY `Date`) AS Previous_Close
FROM stock_data
) AS t;


-- Maximal and Minimal Value for Each Ticker + Date 

CREATE OR REPLACE VIEW minimum_maximum_price as

with cte as(
SELECT Ticker,MIN(`Close`) as Minimal, MAX(`Close`) as Maximal 
FROM stock_data 
GROUP BY Ticker
),
minimal_value as (
SELECT s.Ticker, s.`Date`, `Close` as Minimum_value
FROM stock_data s 
JOIN cte c 
ON s.Ticker = c.Ticker
AND s.`Close` = c.Minimal 
),
maximal_value as (
SELECT s.Ticker, s.`Date`, `Close` as Maximum_value
FROM stock_data s 
JOIN cte c 
ON s.Ticker = c.Ticker
AND  s.`Close` = c.Maximal 
)
SELECT min.Ticker, min.`Date` as min_Date, min.Minimum_value, max.`Date` as max_Date, max.Maximum_value
FROM minimal_value min
JOIN maximal_value max
ON min.Ticker = max.Ticker 
ORDER BY max.Maximum_value DESC, min.Minimum_value ASC;


-- First and last closing price and total return (%) for the whole period, per ticker

CREATE OR REPLACE VIEW Period_return AS

WITH borders AS (
SELECT Ticker, `Date`, `Close`,
ROW_NUMBER() OVER (PARTITION BY Ticker ORDER BY `Date` ASC)  AS first_position,
ROW_NUMBER() OVER (PARTITION BY Ticker ORDER BY `Date` DESC) AS last_position
FROM stock_data
),
first_last AS (
SELECT Ticker,
MAX(CASE WHEN first_position = 1 THEN `Date`  END) AS First_Date,
MAX(CASE WHEN first_position = 1 THEN `Close` END) AS First_Val,
MAX(CASE WHEN last_position  = 1 THEN `Date`  END) AS Last_Date,
MAX(CASE WHEN last_position  = 1 THEN `Close` END) AS Last_Val
FROM borders
GROUP BY Ticker
)
SELECT Ticker, First_Date, First_Val, Last_Date, Last_Val,
ROUND((Last_Val - First_Val) / First_Val * 100, 2) AS Pct_Increase
FROM first_last
ORDER BY Pct_Increase DESC;

-- Largest single-day increase

CREATE OR REPLACE VIEW Largest_day_increase AS
WITH daily_difference AS (
SELECT Ticker, `Date`,
`Close` - Previous_Close AS Daily_Change,
ROUND(Daily_Return * 100, 2) AS pct_change
FROM daily_returns
),
ranking AS (
SELECT *, RANK() OVER (PARTITION BY Ticker ORDER BY pct_change DESC) AS rnk
FROM daily_difference
)
SELECT Ticker, `Date`, Daily_Change, pct_change
FROM ranking
WHERE rnk = 1
ORDER BY pct_change DESC;

-- Volume vs. price movement

CREATE OR REPLACE VIEW price_volume_movement AS
WITH ranked AS (
SELECT Ticker, `Date`, Volume, Previous_Close,
Daily_Return * 100 AS Daily_movement,
RANK() OVER (PARTITION BY Ticker ORDER BY Volume DESC) AS volume_rank,
RANK() OVER (PARTITION BY Ticker ORDER BY ABS(Daily_Return) DESC) AS movement_rank
FROM daily_returns
)
SELECT Ticker, `Date`, ROUND(Daily_movement, 2) AS 'Daily_return%', movement_rank, volume_rank
FROM ranked
WHERE volume_rank <= 5
AND Previous_Close IS NOT NULL
ORDER BY Ticker, Volume DESC;



-- Yearly return per ticker. Start = previous year's last close.
-- The first and last year of the dataset are partial (Is_Full_Year = 0).

CREATE OR REPLACE VIEW yearly_return AS
WITH ranked_data AS (
SELECT Ticker, YEAR(`Date`) AS `Year`, `Close`,
ROW_NUMBER() OVER (PARTITION BY Ticker, YEAR(`Date`) ORDER BY `Date` ASC)  AS first_day,
ROW_NUMBER() OVER (PARTITION BY Ticker, YEAR(`Date`) ORDER BY `Date` DESC) AS last_day
FROM stock_data
),
yearly_prices AS (
SELECT Ticker, `Year`,
MAX(CASE WHEN first_day = 1 THEN `Close` END) AS first_close,
MAX(CASE WHEN last_day = 1  THEN `Close` END) AS end_price,
COUNT(*) AS Trading_Days
FROM ranked_data
GROUP BY Ticker, `Year`
),
with_start AS (
SELECT *,
COALESCE(LAG(end_price) OVER (PARTITION BY Ticker ORDER BY `Year`), first_close) AS start_price,
MIN(`Year`) OVER (PARTITION BY Ticker) AS first_year,
MAX(`Year`) OVER (PARTITION BY Ticker) AS last_year
FROM yearly_prices
)
SELECT Ticker, `Year`,
ROUND(start_price, 2) AS `start`,
ROUND(end_price, 2)   AS `end`,
ROUND((end_price - start_price) / start_price * 100, 2) AS `Return%`,
Trading_Days,
CASE WHEN `Year` > first_year AND `Year` < last_year THEN 1 ELSE 0 END AS Is_Full_Year
FROM with_start;


-- Best-performing year and worst-performing year

CREATE OR REPLACE VIEW best_vs_worst_year AS
WITH year_ranking AS (
SELECT *,
RANK() OVER (PARTITION BY Ticker ORDER BY `Return%` DESC) AS best_year,
RANK() OVER (PARTITION BY Ticker ORDER BY `Return%` ASC)  AS worst_year
FROM yearly_return
WHERE Is_Full_Year = 1          -- compare full years only
)
SELECT Ticker,
MAX(CASE WHEN best_year = 1  THEN `Year` END)    AS Best_year,
MAX(CASE WHEN best_year = 1  THEN `Return%` END) AS Best_return,
MAX(CASE WHEN worst_year = 1 THEN `Year` END)    AS Worst_year,
MAX(CASE WHEN worst_year = 1 THEN `Return%` END) AS Worst_return
FROM year_ranking
GROUP BY Ticker;


-- Top 5 highest and lowest return companies

CREATE OR REPLACE VIEW best_and_worst_return AS
WITH ranked AS (
SELECT Ticker,
ROUND(First_Val, 2) AS `first_value`,
ROUND(Last_Val, 2)  AS `last_value`,
Pct_Increase        AS `total_return%`,
RANK() OVER (ORDER BY Pct_Increase DESC) AS high_rank,
RANK() OVER (ORDER BY Pct_Increase ASC)  AS low_rank
FROM Period_return
)
SELECT Ticker, `first_value`, `last_value`, `total_return%`, 'Highest Return' AS Category
FROM ranked WHERE high_rank <= 5
UNION ALL
SELECT Ticker, `first_value`, `last_value`, `total_return%`, 'Lowest Return' AS Category
FROM ranked WHERE low_rank <= 5;


-- Total return + volatility per ticker

CREATE OR REPLACE VIEW stock_performance AS
WITH volatility AS (
SELECT Ticker, STDDEV_SAMP(Daily_Return) AS Daily_Vol
FROM daily_returns
GROUP BY Ticker
)
SELECT p.Ticker,
p.Pct_Increase AS `Total_Return%`,
ROUND(v.Daily_Vol * 100, 4) AS Daily_Volatility_Pct,
ROUND(v.Daily_Vol * SQRT(252) * 100, 2) AS Annualized_Volatility_Pct
FROM Period_return p
JOIN volatility v ON p.Ticker = v.Ticker;


SELECT * FROM daily_returns LIMIT 10;

SELECT * 
FROM best_vs_worst_year;

SELECT * 
FROM minimum_maximum_price;

SELECT * 
FROM best_and_worst_return;

SELECT * 
FROM period_return;

SELECT * 
FROM yearly_return;

SELECT * 
FROM price_volume_movement;

SELECT * 
FROM largest_day_increase;


SELECT * 
FROM stock_performance;


