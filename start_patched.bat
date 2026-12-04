@echo off
title CodeTantra SEA - patched launcher
setlocal

set "ROOT=%~dp0"
set "APP=%ROOT%program_experiment\codetantra-sea\CodeTantra-SEA.exe"

if not exist "%APP%" (
  echo [!] App not found at:
  echo     %APP%
  pause
  exit /b 1
)

echo [1/3] closing any running instance...
taskkill /F /IM CodeTantra-SEA.exe /T >nul 2>&1
ping -n 3 127.0.0.1 >nul

echo [2/3] launching with inspector on 9229...
set "ELECTRON_RUN_AS_NODE="
start "" "%APP%" --inspect=9229

echo [3/3] attaching live patch (keep this window open)...
ping -n 6 127.0.0.1 >nul

where node >nul 2>&1
if errorlevel 1 (
  echo [!] node not found on PATH - the patch cannot attach.
  pause
  exit /b 1
)

rem no renderer injection by default - the exam page's anti-cheat detects prototype/DOM tampering
set "CT_NO_RENDERER=1"
node "%ROOT%inject.js"

echo.
echo injector stopped. the app is still running but UNPATCHED from now on.
pause
