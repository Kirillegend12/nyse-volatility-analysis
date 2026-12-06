
from pathlib import Path
import yfinance as yf 
import pandas as pd 

# Paths are built from this file's location, so the script runs from any folder
PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_ROOT / "data" / "raw"
COMBINED_PATH = PROJECT_ROOT / "data" / "processed" / "Combined_file.csv"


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

    file_path = RAW_DIR / f"{ticker}.csv"

    # If already downloaded, load the file instead of downloading again

    if file_path.exists():
        df = pd.read_csv(file_path)
        dataframes.append(df)
        print(f"{ticker} already exists - loaded from file")
        continue 
   
    data = yf.download(
        ticker,
        start="2021-08-18",
        end="2026-08-18",
        interval="1d"
    )

    
    # Convert the downloaded data into a DataFrame


    df = pd.DataFrame(data)

    # Remove the Ticker Level from the columns 
    
    df.columns = df.columns.get_level_values(0)

    # Create additional column 'Ticker' 

    df['Ticker'] = ticker 



    df.index.name = "Date"

    df.reset_index(inplace = True)

    dataframes.append(df)



    df.to_csv(file_path, index = False)


    print(f"{ticker} successfully downloaded")

    

combined_df = pd.concat(dataframes, ignore_index = True)

combined_df.to_csv(COMBINED_PATH, index = False)



