@echo off
chcp 65001 >nul
set PYTHONUTF8=1
cd /d "%~dp0"
title cardsParry - piloto automatico
python --version >nul 2>nul && goto rodar
echo.
echo Falta o Python. Vou instalar pelo instalador oficial da Microsoft (winget).
pause
winget install --id Python.Python.3.13 -e --source winget --accept-package-agreements --accept-source-agreements
echo.
set "PATH=%LOCALAPPDATA%\Programs\Python\Python313;%LOCALAPPDATA%\Programs\Python\Python313\Scripts;%PATH%"
python --version >nul 2>nul && goto rodar
echo Pronto. Feche esta janela e abra o INICIAR de novo.
pause
exit /b
:rodar
python scripts\piloto.py %*
echo.
pause
