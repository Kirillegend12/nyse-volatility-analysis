
import os 
import yfinance as yf 
import pandas as pd 
import time 


tickers = [
    "IBM", "KO", "JPM", "WMT", "MCD",
    "XOM", "CVX", "VZ", "DIS", "NKE",
    "CAT", "BA", "GE", "MMM", "GS",
    "MS", "C", "BAC", "T", "GM",
    "F", "UPS", "UNP", "HD", "LOW",
    "TGT", "SBUX", "MO", "PFE", "BMY"
]


for ticker in tickers:

    file_path = f"../data/raw/{ticker}.csv"

    #Skip is already downloaded 

    if os.path.exists(file_path):
        print(f"File {ticker} already exists - skipping")
        continue 
   
    data = yf.download(
        ticker,
        start="2021-08-18",
        end="2026-08-18",
        interval="1d"
    )

    
    # Converting data into 


    df = pd.DataFrame(data)


    df.to_csv(file_path, index = False)

    print(f"{ticker} succesfully downloaded")

    time.sleep(0.5)

    



