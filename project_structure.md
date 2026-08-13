
NYSE Volatility & Risk Analysis

Question: Which NYSE stocks have the highest risk, and does higher risk correspond to higher return?

Data

30–50 NYSE stocks
Daily prices, 5–10 years

Process

Acquire OHLCV.
Calculate daily returns.
Calculate:
mean return
standard deviation
maximum drawdown
Sharpe ratio
Load results into SQL.
Descriptive: rank stocks by risk/return.
Diagnostic: investigate periods of unusually high volatility.
Predictive: calculate rolling 30-day volatility and estimate next-period volatility using historical/rolling averages.
Prescriptive: create a simple stock-selection rule based on risk-adjusted return.






1. Define the research question

Keep it simple:

Which NYSE stocks provide the best balance between return and risk?

Your final analysis should answer:

Which stocks generated the highest returns?
Which were the most volatile?
Which experienced the largest drawdowns?
Does higher risk correspond to higher return?
Which stocks have the best risk-adjusted performance?
Based on historical characteristics, which stocks would qualify under a simple investment rule?


2. Decide exactly what data you need

For every stock, you need daily OHLCV data.

OHLCV =
Column	Meaning
Open	Price when trading day opened
High	Highest price during the day
Low	Lowest price during the day
Close	Price when trading day closed
Volume	Number of shares traded

Example:

Date	Ticker	Open	High	Low	Close	Volume
2025-01-02	IBM	220	224	219	223	3.2M
2025-01-03	IBM	223	225	221	224	2.8M

You can obtain daily OHLCV through Alpha Vantage's TIME_SERIES_DAILY endpoint. It provides daily open, high, low, close and volume and has 20+ years of historical depth.

Alpha Vantage documentation

3. Choose your stocks

This is a separate step from downloading the prices.

Create a simple file:

stocks.csv

|  # | Ticker | Company               |
| -: | ------ | --------------------- |
|  1 | IBM    | IBM                   |
|  2 | KO     | Coca-Cola             |
|  3 | JPM    | JPMorgan Chase        |
|  4 | WMT    | Walmart               |
|  5 | MCD    | McDonald's            |
|  6 | XOM    | Exxon Mobil           |
|  7 | CVX    | Chevron               |
|  8 | VZ     | Verizon               |
|  9 | DIS    | Walt Disney           |
| 10 | NKE    | Nike                  |
| 11 | CAT    | Caterpillar           |
| 12 | BA     | Boeing                |
| 13 | GE     | GE Aerospace          |
| 14 | MMM    | 3M                    |
| 15 | GS     | Goldman Sachs         |
| 16 | MS     | Morgan Stanley        |
| 17 | C      | Citigroup             |
| 18 | BAC    | Bank of America       |
| 19 | T      | AT&T                  |
| 20 | GM     | General Motors        |
| 21 | F      | Ford Motor            |
| 22 | UPS    | United Parcel Service |
| 23 | UNP    | Union Pacific         |
| 24 | HD     | Home Depot            |
| 25 | LOW    | Lowe's                |
| 26 | TGT    | Target                |
| 27 | SBUX   | Starbucks             |
| 28 | MO     | Altria                |
| 29 | PFE    | Pfizer                |
| 30 | BMY    | Bristol Myers Squibb  |



4. Acquire the data — Python


tickers = [
    "IBM", "KO", "JPM", "WMT", "MCD",
    "XOM", "CVX", "VZ", "DIS", "NKE",
    "CAT", "BA", "GE", "MMM", "GS",
    "MS", "C", "BAC", "T", "GM",
    "F", "UPS", "UNP", "HD", "LOW",
    "TGT", "SBUX", "MO", "PFE", "BMY"
]


-------------------

import requests
import pandas as pd

api_key = "J3VAYISTJGJ1VNQB"

tickers = ["IBM", "KO", "JPM", "WMT", "MCD", "XOM"]

all_data = []

for ticker in tickers:

    url = (
        f"https://www.alphavantage.co/query"
        f"?function=TIME_SERIES_DAILY"
        f"&symbol={ticker}"
        f"&apikey={api_key}"
    )

    r = requests.get(url)
    data = r.json()

    # Extract daily prices
    prices = data["Time Series (Daily)"]

    # Convert JSON to DataFrame
    df = pd.DataFrame.from_dict(prices, orient="index")

    # Add ticker
    df["ticker"] = ticker

## If you want cleaner column names

df = df.rename(columns={
    "1. open": "open",
    "2. high": "high",
    "3. low": "low",
    "4. close": "close",
    "5. volume": "volume"
})


    # Add DataFrame to our list
    all_data.append(df)


Before uploading to CSV, clean the data (see point "6")

# Combine all companies
final_df = pd.concat(all_data)

# Save to CSV
final_df.to_csv("nyse_stocks.csv")

print("CSV file created!")



----------------------
    
5. Define the period

Use something manageable:

2021-01-01 → 2025-12-31

That's approximately five years.

You don't need 20 years for this project.

The objective is to learn the analytical workflow, not collect the largest possible dataset.



6. Clean the data — Python

Before SQL, use Python/pandas for basic data preparation.

For each dataset:

Check
df.info()
df.isna().sum()
df.duplicated().sum()

Check:

dates
missing values
duplicate rows
numerical columns
incorrect data types