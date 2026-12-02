-- =============================================================
-- 02_exploration.sql
-- Exploratory analysis: prices, returns, daily movements,
-- volatility, yearly performance and company comparisons.
-- Run order: python src/load_to_mysql.py -> 01 -> 02 -> 03
-- Requires: stock_data loaded by src/load_to_mysql.py
-- =============================================================

-- Descriptive Analysis 


-- Average Closing Price per Company 

SELECT Ticker, ROUND(AVG((High - Low) / `Close` * 100),2) as Avg_Daily_Range_Pct
FROM stock_data 
GROUP BY Ticker
ORDER BY Avg_Daily_Range_Pct DESC;


-- Highest and Lowest Price per Company and when it occured.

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




-- Price Performance

-- Overall percentage return


with first_pos as (
SELECT Ticker, Date,SUM(Close) as First_Val
FROM stock_data
GROUP BY Ticker, Date
ORDER BY Date ASC 
LIMIT 30
),
last_pos as (
SELECT Ticker, Date,SUM(Close) as Last_Val
FROM stock_data
GROUP BY Ticker, Date
ORDER BY Date DESC 
LIMIT 30 
),
ranking as (
SELECT f.Ticker, f.`Date` as First_Date,First_Val, l.`Date` as Last_Date, Last_Val,ROUND((First_Val - Last_Val)/First_Val * -100,2) as rank_Column,
 CONCAT(ROUND((First_Val - Last_Val)/First_Val * -100,2),'%') as Pct_Increase
FROM first_pos f
JOIN last_pos l 
ON f.Ticker = l.Ticker 
)
SELECT Ticker, First_Date, First_Val, Last_Date, Last_Val, Pct_Increase
FROM ranking
ORDER BY rank_Column DESC;


-- Daily Price Analysis 

-- Daily price Change

SELECT Ticker, ROUND(AVG(`Close` - `Open`),4) as Avg_daily_change
FROM stock_data
GROUP BY Ticker
ORDER BY ROUND(AVG(`Close` - `Open`),4) DESC;


-- Company with the largest daily Trading Range

SELECT 
    Ticker, 
    AVG(High - Low) AS Average_Daily_Range
FROM stock_data
GROUP BY Ticker 
ORDER BY Average_Daily_Range DESC 
LIMIT 5;



-- Largest single-day movement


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
SELECT Ticker, ROUND(STDDEV(daily_return) * 100,4) as Volatility 
FROM daily_returns
GROUP BY Ticker 
ORDER BY Volatility DESC;


-- Volume vs. price movement !!!! For Python Analysis 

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
ORDER BY Ticker, Volume DESC;


 -- Time-Based Analysisж
 
 
 -- Creating Temporary Table to calculacte yearly return 
 
 CREATE temporary TABLE yearly_return_tmp as
 with ranked_data as (
SELECT Ticker, YEAR(`Date`) as `Year`, `Close`, Volume,
ROW_NUMBER()OVER(PARTITION BY Ticker, Year(`Date`) ORDER BY `Date` ASC) as first_day,
ROW_NUMBER()OVER(PARTITION BY Ticker, Year(`Date`) ORDER BY `Date` DESC) as last_day
FROM stock_data
),
yearly_prices as (
SELECT Ticker, `Year`, 
MAX(CASE WHEN first_day = 1 THEN `Close` END) as start_price,
MAX(CASE WHEN last_day = 1 THEN `Close` END) as end_price 
FROM ranked_data
GROUP BY Ticker, `Year`
)
SELECT Ticker, `Year`, 
ROUND(start_price,2) as `start`,
ROUND(end_price,2) as `end`,
ROUND((end_price-start_price)/start_price*100,2) as `Return%`
FROM yearly_prices;	
 

-- Yearly performance !!!! - use for Python Analysis Later On 

SELECT * 
FROM yearly_return_tmp;

-- Best-performing year and Worst-performing year


with year_ranking as 
(
SELECT *,
RANK()OVER(PARTITION BY Ticker ORDER BY `Return%` DESC) as best_year,
RANK()OVER(PARTITION BY Ticker ORDER BY `Return%` ASC) as worst_year
FROM yearly_return_tmp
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
SELECT r.Ticker, r.`Year`, r.start,r.end,r.`Return%`, v.avg_volume 
FROM yearly_return_tmp r
JOIN avg_year_volume v
ON r.Ticker = v.Ticker and r.`Year` = v.`Year`;



-- Company Comparisons

-- Top 5 Companies by Total_Return 

with borders as 
(
SELECT Ticker, `CLose`, 
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` DESC) as last_position,
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` ASC) as first_position
FROM stock_data
),
calc as (
SELECT Ticker, 
ROUND(MAX(CASE WHEN first_position = 1 THEN `Close` END),2) as `first_value`,
ROUND(MAX(CASE WHEN last_position = 1 THEN `Close` END),2) as `last_value`
FROM borders 
GROUP bY Ticker
),
total_return as(
SELECT Ticker, `last_value`, `first_value`, 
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
'Lowest return' as Category 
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
volatility as( 
SELECT Ticker, ROUND(STDDEV(daily_return) * 100,4) as Volatility 
FROM daily_returns
GROUP BY Ticker 
ORDER BY Volatility DESC 
),
ranking as 
(
SELECT Ticker,Volatility,
RANK()OVER(ORDER BY Volatility DESC) as high_rank,
RANK()OVER(ORDER BY Volatility ASC) as low_rank
FROM volatility
)
SELECT Ticker, Volatility,
'Most Volatile' as Category 
FROM ranking 
WHERE high_rank <= 5 

UNION ALL 

SELECT Ticker, Volatility, 
'Least Volatile' as Category 
FROM ranking 
WHERE low_rank <= 5;

-- Combining Total Return % with Volatility of the Companies 

CREATE temporary TABLE total_return_tab as
with borders as 
(
SELECT Ticker, `CLose`, 
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` DESC) as last_position,
ROW_NUMBER()OVER(PARTITION BY Ticker ORDER BY `Date` ASC) as first_position
FROM stock_data
),
calc as (
SELECT Ticker, 
ROUND(MAX(CASE WHEN first_position = 1 THEN `Close` END),2) as `first_value`,
ROUND(MAX(CASE WHEN last_position = 1 THEN `Close` END),2) as `last_value`
FROM borders 
GROUP bY Ticker
)
SELECT Ticker, `last_value`, `first_value`, 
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
SELECT Ticker, ROUND(STDDEV(daily_return) * 100,4) as Volatility 
FROM daily_returns
GROUP BY Ticker 
ORDER BY Volatility DESC;


SELECT t.Ticker, t.`total_return%`, v.Volatility
FROM total_return_tab t 
JOIN Volatility_tab v
ON t.Ticker = v.Ticker 
ORDER BY t.`total_return%` DESC;
