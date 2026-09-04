import os 
from dotenv import load_dotenv
from sqlalchemy import create_engine 
from sqlalchemy.engine import URL

load_dotenv()

DB_HOST = os.getenv("DB_HOST")
DB_PORT = os.getenv("DB_PORT")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")
DB_NAME = os.getenv("DB_NAME")

connection_url = URL.create(
        "mysql+pymysql",
        username = DB_USER,
        password = DB_PASSWORD,
        host = DB_HOST, 
        port = DB_PORT,
        database = DB_NAME
    )

engine = create_engine(connection_url)

