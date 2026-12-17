@echo off
rem Builds a single CacheCleaner.exe (no console window). Needs Python from python.org.
python -m pip install --upgrade pyinstaller || exit /b 1
python -m PyInstaller --onefile --noconsole --uac-admin --name CacheCleaner "%~dp0cachecleaner.py" || exit /b 1
echo Done: dist\CacheCleaner.exe
