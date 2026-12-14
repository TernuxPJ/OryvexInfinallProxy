@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>nul
title OryvexInfinallProxy
cls

for /F %%a in ('echo prompt $E ^| cmd') do set "E=%%a"
set "C_BLUE=%E%[38;2;71;155;255m"
set "C_COBALT=%E%[38;2;26;123;255m"
set "C_GREEN=%E%[38;2;46;229;139m"
set "C_AMBER=%E%[38;2;255;176;32m"
set "C_RED=%E%[38;2;255;69;87m"
set "C_MUTED=%E%[38;2;147;160;184m"
set "C_BOLD=%E%[1m"
set "C_RST=%E%[0m"

cd /d "%~dp0"

set "NODE_DIR=%~dp0node"
set "NODE_EXE=%NODE_DIR%\node.exe"
set "NODE_VERSION=22.11.0"
set "DATA_DIR=%APPDATA%\infinall-proxy"
set "PORT=8787"
set "PANEL=http://127.0.0.1:%PORT%/panel"

echo.
echo   %C_COBALT%%C_BOLD%∞ OryvexInfinallProxy%C_RST% %C_MUTED%— Windows Launcher%C_RST%
echo   %C_MUTED%────────────────────────────────────────────────────────────%C_RST%

REM --- 1. Resolve usable Node.js runtime ---
set "NODE_CMD="

if exist "%NODE_EXE%" (
  "%NODE_EXE%" "%~dp0preflight.js" --probe >nul 2>nul
  if not errorlevel 1 (
    set "NODE_CMD=%NODE_EXE%"
    echo   %C_GREEN%[OK]%C_RST% Portable Node.js runtime verified
    goto :node_ready
  )
  echo   %C_AMBER%[..]%C_RST% Updating bundled Node.js runtime...
  rmdir /s /q "%NODE_DIR%" >nul 2>nul
)

where node >nul 2>nul
if not errorlevel 1 (
  node "%~dp0preflight.js" --probe >nul 2>nul
  if not errorlevel 1 (
    set "NODE_CMD=node"
    echo   %C_GREEN%[OK]%C_RST% System Node.js runtime verified
    goto :node_ready
  )
  echo   %C_AMBER%[..]%C_RST% System Node.js is outdated; downloading portable Node.js %NODE_VERSION%...
)

REM --- 2. Download portable Node.js (one-time) ---
echo   %C_BLUE%[..]%C_RST% Downloading portable Node.js v%NODE_VERSION% ^(one-time setup^)...

set "ZIP=%TEMP%\oryvex-infinall-node.zip"
set "URL=https://nodejs.org/dist/v%NODE_VERSION%/node-v%NODE_VERSION%-win-x64.zip"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference='Stop';" ^
  "[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12;" ^
  "Invoke-WebRequest -Uri '%URL%' -OutFile '%ZIP%' -UseBasicParsing;" ^
  "Expand-Archive -Path '%ZIP%' -DestinationPath '%TEMP%\oryvex-node' -Force;" ^
  "New-Item -ItemType Directory -Force -Path '%NODE_DIR%' | Out-Null;" ^
  "Copy-Item '%TEMP%\oryvex-node\node-v%NODE_VERSION%-win-x64\node.exe' -Destination '%NODE_DIR%' -Force;" ^
  "Remove-Item '%ZIP%' -Force -ErrorAction SilentlyContinue;" ^
  "Remove-Item '%TEMP%\oryvex-node' -Recurse -Force -ErrorAction SilentlyContinue"

if not exist "%NODE_EXE%" (
  echo.
  echo   %C_RED%[ERR]%C_RST% Node.js download failed. Install Node.js 22+ from https://nodejs.org and retry.
  echo.
  pause
  exit /b 1
)

set "NODE_CMD=%NODE_EXE%"
echo   %C_GREEN%[OK]%C_RST% Portable Node.js v%NODE_VERSION% ready

:node_ready

REM --- 3. Check port & running instance ---
set "HOST=127.0.0.1"
set "INFPROXY_DATA=%DATA_DIR%"
if not exist "%DATA_DIR%" mkdir "%DATA_DIR%" >nul 2>nul

"%NODE_CMD%" "%~dp0preflight.js"
set "PREP=!errorlevel!"

if "!PREP!"=="1" (
  echo   %C_GREEN%[OK]%C_RST% OryvexInfinallProxy is already running — opening Control Panel...
  "%NODE_CMD%" "%~dp0preflight.js" --open-panel
  if errorlevel 1 pause
  exit /b 0
)

if not "!PREP!"=="0" (
  echo.
  echo   %C_RED%[ERR]%C_RST% Port %PORT% is already in use by another application.
  echo   %C_MUTED%Close that program or change PORT, then run start.bat again.%C_RST%
  echo.
  pause
  exit /b 1
)

echo   %C_BLUE%[..]%C_RST% Starting server on port %PORT% and opening Control Panel...

start "" /min "%NODE_CMD%" "%~dp0preflight.js" --open-panel
"%NODE_CMD%" "%~dp0src\index.js"

echo.
echo   %C_MUTED%OryvexInfinallProxy stopped.%C_RST%
echo.
pause
exit /b 0
