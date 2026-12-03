-- =============================================================
-- 02_exploration.sql
-- Exploratory analysis: prices, returns, daily movements.
-- =============================================================

-- Descriptive Analysis 


-- Highest and Lowest Price per Company and when it occurred.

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
SELECT min.Ticker, min.`Date`, min.Minimum_value, max.`Date`, max.Maximum_value
FROM minimal_value min
JOIN maximal_value max
ON min.Ticker = max.Ticker 
ORDER BY max.Maximum_value DESC, min.Minimum_value ASC;


-- Average Trading Volume and Total Trading Volume 

SELECT Ticker, AVG(Volume) as Average_Volume, SUM(Volume) as Total_Volume
FROM stock_data
GROUP BY Ticker
ORDER BY AVG(Volume) DESC, SUM(Volume) DESC;




-- Daily Price Analysis 

-- Average intraday change (Open → Close, % of Open)

SELECT Ticker, ROUND(AVG((`Close` - `Open`) / `Open` * 100), 4) AS Avg_Intraday_Change_Pct
FROM stock_data
GROUP BY Ticker
ORDER BY Avg_Intraday_Change_Pct DESC;


-- Average daily trading range (% of closing price)

SELECT Ticker, ROUND(AVG((High - Low) / `Close` * 100),2) as Avg_Daily_Range_Pct
FROM stock_data 
GROUP BY Ticker
ORDER BY Avg_Daily_Range_Pct DESC
LIMIT 5;



-- Largest single-day increase


with calculations as(
SELECT Ticker, `Date`,`Close` as current_value , LAG(`Close`)OVER(PARTITION BY Ticker ORDER BY `Date`) as previous_value
FROM stock_data
),
daily_difference as (
SELECT Ticker, `Date`, (current_value - previous_value) as Daily_Change, 
ROUND(((current_value - previous_value)/previous_value) * 100,2) as pct_change
FROM calculations
),
ranking as 
(
SELECT *, 
RANK()OVER(PARTITION BY Ticker ORDER BY pct_change DESC) as rnk
FROM daily_difference
)
SELECT Ticker, `Date`, Daily_Change, pct_change
FROM ranking 
WHERE rnk = 1
ORDER BY pct_change DESC;


-- Most volatile companies


with calculations as(
SELECT Ticker, `Date`,`Close` as current_value , LAG(`Close`)OVER(PARTITION BY Ticker ORDER BY `Date`) as previous_value
FROM stock_data
),
daily_returns as (
SELECT Ticker, `Date`, ((current_value - previous_value)/previous_value) as Daily_return
FROM calculations
)
SELECT Ticker,
ROUND(STDDEV_SAMP(Daily_return) * 100, 4) AS Daily_Volatility_Pct,
ROUND(STDDEV_SAMP(Daily_return) * SQRT(252) * 100, 2) AS Annualized_Volatility_Pct
FROM daily_returns
GROUP BY Ticker
ORDER BY Daily_Volatility_Pct DESC;


-- Volume vs. price movement (top 5 volume days per ticker)

with daily_data as(

SELECT Ticker,`Date`, `Close` as current_value, LAG(`Close`)OVER(PARTITION BY Ticker ORDER BY `Date`) as previous_value, Volume
FROM stock_data
),
ranked as (
SELECT *,
(current_value - previous_value)/previous_value * 100 as Daily_movement,
RANK()OVER(PARTITION BY Ticker ORDER BY Volume DESC) as volume_rank,
RANK()OVER(PARTITION BY Ticker ORDER BY ABS((current_value - previous_value)/previous_value * 100) DESC) as movement_rank
FROM daily_data
)
SELECT Ticker, `Date`, ROUND(Daily_movement,2) as 'Daily_return%', movement_rank, volume_rank
FROM ranked 
WHERE volume_rank <=5
AND previous_value IS NOT NULL
ORDER BY Ticker, Volume DESC;


 -- Time-Based Analysis
 
 
 -- Creating Temporary Table to calculate yearly return 
 
CREATE TEMPORARY TABLE yearly_return_tmp AS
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
 

-- Yearly performance (all years; partial years flagged)

SELECT * 
FROM yearly_return_tmp;

-- Best-performing year and Worst-performing year


with year_ranking as 
(
SELECT *,
RANK()OVER(PARTITION BY Ticker ORDER BY `Return%` DESC) as best_year,
RANK()OVER(PARTITION BY Ticker ORDER BY `Return%` ASC) as worst_year
FROM yearly_return_tmp
WHERE Is_Full_Year = 1          -- compare full years only
)
SELECT Ticker, 
MAX(CASE WHEN best_year = 1 THEN `Year` END) as Best_year,
MAX(CASE WHEN best_year = 1 THEN `Return%` END) as Best_return,
MAX(CASE WHEN worst_year = 1 THEN `Year` END) as Worst_year,
MAX(CASE WHEN worst_year = 1 THEN `Return%` END) as Worst_return
FROM year_ranking
GROUP BY Ticker;


-- Yearly trading volume 

with avg_year_volume as 
(
SELECT Ticker, 	Year(`Date`) as Year, AVG(Volume) as avg_volume 
FROM stock_data 
GROUP BY Ticker, YEAR(`Date`) 
)
SELECT r.Ticker, r.`Year`, r.start, r.end, r.`Return%`, r.Is_Full_Year, v.avg_volume
FROM yearly_return_tmp r
JOIN avg_year_volume v
ON r.Ticker = v.Ticker and r.`Year` = v.`Year`;



-- Company Comparisons

-- Top 5 Companies by Total_Return 

with borders as 
(
SELECT Ticker, `Close`, 
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` DESC) as last_position,
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` ASC) as first_position
FROM stock_data
),
calc as (
SELECT Ticker, 
MAX(CASE WHEN first_position = 1 THEN `Close` END) as `first_value`,
MAX(CASE WHEN last_position = 1 THEN `Close` END) as `last_value`
FROM borders 
GROUP BY Ticker
),
total_return as(
SELECT Ticker, ROUND(`last_value`, 2) AS `last_value`, ROUND(`first_value`, 2) AS `first_value`, 
ROUND((`last_value` - `first_value`)/`first_value` * 100,2) as `total_return%`
FROM calc
),
ranked as 
(
SELECT * ,
RANK()OVER(ORDER BY `total_return%` DESC) high_rank,
RANK()OVER(ORDER BY `total_return%` ASC) low_rank
FROM total_return 
)
SELECT Ticker, `first_value`, `last_value`, `total_return%`, 
'Highest Return' as Category 
FROM ranked 
WHERE high_rank <=5 

UNION ALL 

SELECT Ticker, `first_value`, `last_value`, `total_return%`, 
'Lowest Return' as Category 
FROM ranked 
WHERE low_rank <=5;


-- Top 5 Most and Least volatile companies:

with calculations as(
SELECT Ticker, `Date`,`Close` as current_value , LAG(`Close`)OVER(PARTITION BY Ticker ORDER BY `Date`) as previous_value
FROM stock_data
),
daily_returns as (
SELECT Ticker, `Date`, ((current_value - previous_value)/previous_value) as Daily_return
FROM calculations
),
volatility AS (
SELECT Ticker,
ROUND(STDDEV_SAMP(Daily_return) * 100, 4) AS Daily_Volatility_Pct,
ROUND(STDDEV_SAMP(Daily_return) * SQRT(252) * 100, 2) AS Annualized_Volatility_Pct
FROM daily_returns
GROUP BY Ticker
),
ranking AS (
SELECT Ticker, Daily_Volatility_Pct, Annualized_Volatility_Pct,
RANK() OVER (ORDER BY Daily_Volatility_Pct DESC) AS high_rank,
RANK() OVER (ORDER BY Daily_Volatility_Pct ASC)  AS low_rank
FROM volatility
)
SELECT Ticker, Daily_Volatility_Pct, Annualized_Volatility_Pct,
'Most Volatile' AS Category
FROM ranking
WHERE high_rank <= 5

UNION ALL

SELECT Ticker, Daily_Volatility_Pct, Annualized_Volatility_Pct,
'Least Volatile' AS Category
FROM ranking
WHERE low_rank <= 5;

-- Combining Total Return % with Volatility of the Companies 

CREATE temporary TABLE total_return_tab as
with borders as 
(
SELECT Ticker, `Close`, 
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` DESC) as last_position,
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` ASC) as first_position
FROM stock_data
),
calc as (
SELECT Ticker, 
MAX(CASE WHEN first_position = 1 THEN `Close` END) as `first_value`,
MAX(CASE WHEN last_position = 1 THEN `Close` END) as `last_value`
FROM borders 
GROUP BY Ticker
)
SELECT Ticker, ROUND(`last_value`, 2) AS `last_value`, ROUND(`first_value`, 2) AS `first_value`, 
ROUND((`last_value` - `first_value`)/`first_value` * 100,2) as `total_return%`
FROM calc;

CREATE temporary TABLE 	Volatility_tab as
with calculations as(
SELECT Ticker, `Date`,`Close` as current_value , LAG(`Close`)OVER(PARTITION BY Ticker ORDER BY `Date`) as previous_value
FROM stock_data
),
daily_returns as (
SELECT Ticker, `Date`, ((current_value - previous_value)/previous_value) as Daily_return
FROM calculations
)
SELECT Ticker,
ROUND(STDDEV_SAMP(Daily_return) * 100, 4) AS Daily_Volatility_Pct,
ROUND(STDDEV_SAMP(Daily_return) * SQRT(252) * 100, 2) AS Annualized_Volatility_Pct
FROM daily_returns
GROUP BY Ticker
ORDER BY Daily_Volatility_Pct DESC;


SELECT t.Ticker, t.`total_return%`, v.Daily_Volatility_Pct, v.Annualized_Volatility_Pct
FROM total_return_tab t 
JOIN Volatility_tab v
ON t.Ticker = v.Ticker 
ORDER BY t.`total_return%` DESC;
