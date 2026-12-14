# NYSE Volatility & Risk Analysis

**Question:** Which large US stocks offered the best balance between return and risk, and did higher risk come with higher return?

**Answer:** The best balance between return and risk came from GE Aerospace, Walmart and IBM, the highest average Sharpe ratios over the full years 2022–2025. Higher risk did not bring higher return: across 30 stocks from 18 Aug 2021 to 17 Aug 2026, there is no significant relationship between annualized volatility and total return (correlation −0.02, p = 0.91), and a strong positive relationship is ruled out (95% confidence interval −0.38 to 0.34).

**Interactive dashboard:** [NYSE Analysis on Tableau Public](https://public.tableau.com/app/profile/kiril.pavlenko/viz/NYSEAnalysis/Dashboard1)

**Presentation:** [8-slide summary of findings (PDF)](reports/NYSE_Risk_Return_Findings.pdf)

## Key findings

- **Return:** GE Aerospace (+498.9%), Caterpillar (+358.0%) and ExxonMobil (+253.7%) led; five stocks lost value, led by Nike (−74.8%).
- **Volatility:** from 16.6% a year (Coca-Cola) to 39.3% (Ford).
- **Sharpe ratio (average of full years 2022–2025):** best GE Aerospace (2.00), Walmart (1.28) and IBM (1.01); worst Pfizer (−0.73).
- **Risk vs. return:** eight stocks combined below-median risk with above-median return: BAC, CVX, JPM, KO, MO, T, WMT and XOM.
- **Drawdown:** every stock fell at least 17% from a peak; seven fell more than 55%. 21 of 30 recovered to their previous peak.
- **Correlation:** strongest within industries (Home Depot–Lowe's 0.88); weakest across unrelated ones (Caterpillar–Coca-Cola 0.03).

## Data

- Daily prices for 30 large US stocks (29 NYSE-listed, plus Starbucks on Nasdaq), from Yahoo Finance via `yfinance`, adjusted for dividends and splits.
- 1,254 trading days per stock, 37,620 rows.
- Risk-free rate: 3-month U.S. Treasury bill, annual average ([FRED, TB3MS](https://fred.stlouisfed.org/series/TB3MS)).
- `src/extract_data.py` downloads the same kind of data from the Alpha Vantage API. It is included to show working with a REST API; its free tier is too limited for five years of data, so the analysis uses `yfinance`.

## Project structure

```
data/raw/                  one CSV per stock (yfinance)
data/Alpha_Vantage_Data/   API showcase data
data/processed/            combined dataset (generated, not in git)
src/yfinance_data.py       download prices and build the combined file
src/extract_data.py        Alpha Vantage API download
src/database.py            MySQL connection (credentials from .env)
src/load_to_mysql.py       create the table and load the data
src/jupyter/               data inspection and analysis notebooks
sql/00_create_table.sql    table design (run by load_to_mysql.py)
sql/01_validate.sql        data quality checks
sql/02_exploration.sql     exploratory queries
sql/03_views.sql           reusable views for Python and Tableau
excel extractions/         results used by the Tableau dashboard
```

## How to run

1. Install Python 3 and MySQL 8, and create a MySQL database (e.g. `nyse`).
2. Create a virtual environment and install the packages:
   ```bash
   python -m venv myvenv
   source myvenv/bin/activate
   pip install -r requirements.txt
   ```
3. Copy `.env.example` to `.env` and fill in your values.
4. `python src/yfinance_data.py` downloads the prices and builds the combined file.
5. `python src/load_to_mysql.py` creates the table and loads 37,620 rows.
6. Run `sql/01_validate.sql`, `sql/02_exploration.sql` and `sql/03_views.sql` in MySQL (e.g. MySQL Workbench).
7. Run `src/jupyter/Analysis.ipynb`; it also writes the Excel files used by Tableau.

## Tools

Python (pandas, SQLAlchemy, matplotlib, seaborn), MySQL, Jupyter, Tableau, Git

## Limitations

- One five-year period and 30 hand-picked companies that exist today (survivorship bias).
- 2021 and 2026 are partial years; they are excluded from yearly comparisons.
- Volatility counts upward and downward moves alike; drawdown covers the downside separately.

## Next steps

- Rolling 30-day volatility to find periods of market stress
- A stock-selection rule based on risk-adjusted return
- Volume analysis relative to each stock's average volume

## Versions

- **v1.0:** initial analysis: return, volatility, Sharpe ratio, drawdown, correlation, risk vs. return

## Author

Kiril Pavlenko · [LinkedIn](https://www.linkedin.com/in/kiril-pavlenko-4857691a1/)
