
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


dataframes = []


for ticker in tickers:

    file_path = f"../data/raw/{ticker}.csv"

    #Skip is already downloaded 

    if os.path.exists(file_path):
        df = pd.read_csv(file_path)
        dataframes.append(df)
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

    # Remove the Ticker Level from the columns 
    
    df.columns = df.columns.get_level_values(0)

    # Create additional column 'Ticker' 

    df['Ticker'] = ticker 



    df.index.name = "Date"

    df.reset_index(inplace = True)

    dataframes.append(df)



    df.to_csv(file_path, index = False)


    print(f"{ticker} succesfully downloaded")

    

combined_df = pd.concat(dataframes, ignore_index = True)

combined_df.to_csv("../data/processed/Combined_file.csv", index = False)



