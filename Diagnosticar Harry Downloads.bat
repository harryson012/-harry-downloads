@echo off
chcp 65001 >nul
title Diagnostico do Harry Downloads
set "PS1=%~dp0HarryDownloads.ps1"
if not exist "%PS1%" set "PS1=%LOCALAPPDATA%\HarryDownloads\HarryDownloads.ps1"
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Environment]::GetFolderPath('Desktop')"`) do set "DESK=%%D"
set "OUT=%DESK%\Diagnostico Harry Downloads.txt"
echo.
echo  Verificando o Harry Downloads... (a janela do programa pode abrir:
echo  se abrir, feche-a para terminar o diagnostico)
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$f=$env:PS1; 'Arquivo: ' + $f; 'Windows: ' + [Environment]::OSVersion.VersionString + ' | PowerShell ' + $PSVersionTable.PSVersion; $e=$null; [void][System.Management.Automation.Language.Parser]::ParseFile($f,[ref]$null,[ref]$e); if($e){ ''; 'ERROS DE SINTAXE:'; foreach($x in $e){ 'Linha ' + $x.Extent.StartLineNumber + ': ' + $x.Message + '   >> ' + $x.Extent.Text } } else { 'Sintaxe: OK' }; $l=Join-Path $env:LOCALAPPDATA 'HarryDownloads\erro-ao-abrir.txt'; if(Test-Path $l){ ''; '--- erro-ao-abrir.txt ---'; Get-Content $l -Tail 60 }" > "%OUT%" 2>&1
echo. >> "%OUT%"
echo --- Executando o programa --- >> "%OUT%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" -Diagnose >> "%OUT%" 2>&1
echo.
echo  Pronto. O resultado foi salvo na Area de Trabalho:
echo  "Diagnostico Harry Downloads.txt"
echo  Mande esse arquivo (ou um print desta janela) para o suporte.
echo.
type "%OUT%"
echo.
pause
