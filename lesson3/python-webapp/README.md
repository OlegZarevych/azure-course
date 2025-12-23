Powershell:
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python app.py

Linux:
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py


Zip:
zip -r app.zip .