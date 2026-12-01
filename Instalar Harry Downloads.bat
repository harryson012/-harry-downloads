@echo off
title Instalar Harry Downloads
echo.
echo  ==========================================
echo           Instalando o Harry Downloads
echo  ==========================================
echo.
if not exist "%~dp0HarryDownloads.ps1" (
    echo  [ERRO] O arquivo HarryDownloads.ps1 precisa estar
    echo  na mesma pasta deste instalador. Extraia o .zip inteiro.
    echo.
    pause
    exit /b 1
)
echo  Fechando o Harry Downloads, se estiver aberto...
powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -like '*HarryDownloads.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"
timeout /t 1 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0HarryDownloads.ps1" -Install
if errorlevel 1 (
    echo  [ERRO] A instalacao falhou.
    pause
    exit /b 1
)
for /f "tokens=2 delims='" %%V in ('findstr /C:"$AppVersion = " "%LOCALAPPDATA%\HarryDownloads\HarryDownloads.ps1"') do echo  Versao instalada: %%V
echo.
timeout /t 4 >nul
