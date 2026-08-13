General Approaches to the project structuring:


1. Create the project directory
mkdir NYSE-Data-Analysis
cd NYSE-Data-Analysis
2. Initialize Git
git init

Now Git tracks this directory.

3. Create the Python environment with uv

Yes, I recommend using uv.

uv venv myvenv

Activate it:

source myvenv/bin/activate

4. Important: don't put the environment in Git

Add this to .gitignore:

myvenv/

So the beginning is:

NYSE-Data-Analysis/
├── .git/
├── myvenv/
└── .gitignore


5. — Create the project structure

From the project root:

mkdir -p data/raw data/processed
mkdir -p src/extraction src/transformation src/database src/analysis
mkdir -p sql notebooks outputs/figures outputs/tables

6. — Create the main files
touch README.md
touch .gitignore
touch requirements.txt

7. — Add myvenv to Git ignore
echo "myvenv/" >> .gitignore

8. — Configure .gitignore
echo "myvenv/" >> .gitignore
echo ".env" >> .gitignore
echo "__pycache__/" >> .gitignore
echo ".ipynb_checkpoints/" >> .gitignore

9. — Make your first commit
git add .
git commit -m "Initialize project structure"


10. — Set up Python dependencies

First, make sure your virtual environment is active:

source myvenv/bin/activate

Then install the packages you'll need initially:

-- uv pip install pandas numpy requests python-dotenv

python-dotenv - lets Python read variables from .env file. For example API Keys, that can be store inside and used in Python script.

Then save the environment:

-- uv pip freeze > requirements.txt


