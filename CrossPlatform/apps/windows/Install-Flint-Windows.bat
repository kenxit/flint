@echo off
setlocal
title Flint 1.0 — Instalator Windows
echo ===================================================
echo   FLINT 1.0 — AUTOMATYCZNY INSTALATOR (WINDOWS)
echo ===================================================
echo.

set "INSTALL_DIR=%LOCALAPPDATA%\Flint"
set "EXE_PATH=%INSTALL_DIR%\Flint-1.0.0.exe"
set "URL=https://github.com/kenxit/flint/releases/download/v1.0.0/Flint-1.0.0.exe"

if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%"

echo [1/3] Pobieranie Flint-1.0.0.exe z GitHub Releases...
curl.exe -L --fail --progress-bar "%URL%" -o "%EXE_PATH%"
if errorlevel 1 (
  echo.
  echo [BLAD] Nie udalo sie pobrac pliku. Sprawdz polaczenie z internetem lub czy build v1.0.0 na GitHubie juz sie zakonczyl.
  pause
  exit /b 1
)

echo [2/3] Tworzenie skrotu na Pulpicie...
powershell -NoProfile -Command "$s=(New-Object -COM WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\Flint.lnk');$s.TargetPath='%EXE_PATH%';$s.WorkingDirectory='%INSTALL_DIR%';$s.Save()" >nul 2>&1

echo [3/3] Uruchamianie Flint 1.0...
start "" "%EXE_PATH%"
echo.
echo GOTOWE! Skrot "Flint" pojawil sie na Pulpicie.
timeout /t 3 >nul
