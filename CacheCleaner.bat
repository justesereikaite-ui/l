@echo off
rem Double-click to open Cache Cleaner. Right-click > Run as administrator for system targets.
where pythonw >nul 2>nul && (start "" pythonw "%~dp0cachecleaner.py") || (python "%~dp0cachecleaner.py")
