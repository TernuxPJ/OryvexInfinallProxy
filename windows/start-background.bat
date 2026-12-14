@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>nul
title OryvexInfinallProxy — Background

for /F %%a in ('echo prompt $E ^| cmd') do set "E=%%a"
set "C_BLUE=%E%[38;2;71;155;255m"
set "C_COBALT=%E%[38;2;26;123;255m"
set "C_GREEN=%E%[38;2;46;229;139m"
set "C_RED=%E%[38;2;255;69;87m"
set "C_MUTED=%E%[38;2;147;160;184m"
set "C_BOLD=%E%[1m"
set "C_RST=%E%[0m"

cd /d "%~dp0"

set "NODE_DIR=%~dp0node"
set "NODE_EXE=%NODE_DIR%\node.exe"
set "DATA_DIR=%APPDATA%\infinall-proxy"
set "PORT=8787"
set "HOST=127.0.0.1"
set "INFPROXY_DATA=%DATA_DIR%"

set "NODE_CMD="
if exist "%NODE_EXE%" (
  "%NODE_EXE%" "%~dp0preflight.js" --probe >nul 2>nul
  if not errorlevel 1 set "NODE_CMD=%NODE_EXE%"
)
if not defined NODE_CMD (
  where node >nul 2>nul
  if not errorlevel 1 (
    node "%~dp0preflight.js" --probe >nul 2>nul
    if not errorlevel 1 set "NODE_CMD=node"
  )
)
if not defined NODE_CMD (
  echo   %C_RED%[ERR]%C_RST% No compatible Node.js found. Run start.bat once to download a portable copy.
  pause
  exit /b 1
)

if /i "%~1"=="stop" goto :stop

"%NODE_CMD%" "%~dp0preflight.js"
set "PREP=!errorlevel!"

if "!PREP!"=="1" (
  echo   %C_GREEN%[OK]%C_RST% Already running — opening Control Panel...
  "%NODE_CMD%" "%~dp0preflight.js" --open-panel
  exit /b 0
)
if not "!PREP!"=="0" (
  echo   %C_RED%[ERR]%C_RST% Port %PORT% is in use by another program.
  pause
  exit /b 1
)

if not exist "%DATA_DIR%" mkdir "%DATA_DIR%" >nul 2>nul
echo   %C_BLUE%[..]%C_RST% Starting OryvexInfinallProxy in the background...

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$env:HOST='%HOST%';" ^
  "$env:INFPROXY_DATA='%DATA_DIR%';" ^
  "$env:PORT='%PORT%';" ^
  "Start-Process -FilePath '%NODE_CMD%' -ArgumentList '\"%~dp0src\index.js\"' -WindowStyle Hidden"

"%NODE_CMD%" "%~dp0preflight.js" --open-panel
if errorlevel 1 (
  echo   %C_RED%[ERR]%C_RST% Failed to start. Run start.bat to inspect logs.
  pause
  exit /b 1
)

echo   %C_GREEN%[OK]%C_RST% Running in background — Panel: %C_BLUE%http://127.0.0.1:%PORT%/panel%C_RST%
echo   %C_MUTED%Stop anytime with stop.bat or: start-background.bat stop%C_RST%
exit /b 0

:stop
echo   %C_BLUE%[..]%C_RST% Stopping OryvexInfinallProxy...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$env:PORT='%PORT%';" ^
  "& '%NODE_CMD%' '%~dp0preflight.js' --stop"
echo   %C_GREEN%[OK]%C_RST% Stopped.
exit /b 0
