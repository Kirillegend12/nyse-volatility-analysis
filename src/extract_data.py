import os 

from pathlib import Path

from dotenv import load_dotenv 

import pandas as pd

import requests 

import time

# Read the API key from .env

load_dotenv()

api_key = os.getenv("ALPHA_VANTAGE_API_KEY")


url = "https://www.alphavantage.co/query"

# Paths are built from this file's location, so the script runs from any folder
PROJECT_ROOT = Path(__file__).resolve().parent.parent
ALPHA_DIR = PROJECT_ROOT / "data" / "Alpha_Vantage_Data"


tickers = [
    "IBM", "KO", "JPM", "WMT", "MCD",
    "XOM", "CVX", "VZ", "DIS", "NKE",
    "CAT", "BA", "GE", "MMM", "GS",
    "MS", "C", "BAC", "T", "GM"
    ]

 
## Creating a 'for loop' to extract information for all tickers 

for ticker in tickers:

    file_path = ALPHA_DIR / f"{ticker}.csv"

    
    # Skip if already downloaded 

    if os.path.exists(file_path):
        print(f"{ticker} already exists - skipping")
        continue 

    params = {

            "function" : "TIME_SERIES_DAILY",

            "symbol" : ticker,

            "apikey" : api_key 

            }

    response = requests.get(url, params = params)

    data = response.json()

    if "Time Series (Daily)" in data: 

        df = pd.DataFrame.from_dict(data["Time Series (Daily)"],orient = "index")

        df.index.name = "date"

        df.reset_index(inplace = True)


        df.to_csv(file_path, index = False)

        print(f"{ticker} OK")

    else:
        print(f"{ticker} FAILED")
        print(data)
    
    if "Information" in data:
        print(f"API limit reached. Stopping at ticker: {ticker}")
        break 

    time.sleep(1)


