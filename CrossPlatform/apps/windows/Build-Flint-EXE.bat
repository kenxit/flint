@echo off
setlocal
echo ===================================================
echo   FLINT 1.0 FOR WINDOWS — BUILD STANDALONE .EXE
echo ===================================================
python --version >nul 2>&1
if errorlevel 1 (
  echo [BLAD] Zainstaluj Python 3 ze strony https://python.org (zaznacz Add to PATH).
  pause
  exit /b 1
)

echo [1/2] Instalacja pywebview, psutil i pyinstaller...
python -m pip install --upgrade pip -q
python -m pip install -r requirements.txt -q

echo [2/2] Budowanie Flint-1.0.0.exe...
python -m PyInstaller --noconfirm --onefile --windowed ^
  --name "Flint-1.0.0" ^
  --icon "flint.ico" ^
  --add-data "ui;ui" ^
  flint_win.py

echo.
echo ===================================================
echo   GOTOWE! Plik znajduje sie w: dist\Flint-1.0.0.exe
echo ===================================================
start "" "dist\Flint-1.0.0.exe"
pause
