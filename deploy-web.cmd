@echo off
rem Builds VoiceInvoice and publishes it to Vercel (the public test link).
rem First run: logs you in to Vercel and asks you to name the project.
title VoiceInvoice - deploy to Vercel
set "PATH=C:\src\flutter\bin;C:\Program Files\Git\cmd;C:\Program Files\nodejs;%APPDATA%\npm;%PATH%"
set "VERCEL=npx --yes vercel@64.7.0"
cd /d "%~dp0app"

rem Rebuild unless the person chooses to reuse the last build.
if exist "build\web\index.html" (
  choice /c YN /m "Rebuild the app first (choose N to publish the last build)"
  if errorlevel 2 goto :publish
)
echo Building the web app - this can take several minutes...
call flutter build web --release --dart-define-from-file=env.json || goto :error

:publish
echo.
call %VERCEL% whoami >nul 2>nul
if errorlevel 1 (
  echo You need to log in to Vercel once. Follow the steps below.
  call %VERCEL% login || goto :error
)
echo.
echo Publishing to Vercel...
call %VERCEL% deploy --prod || goto :error
echo.
echo Done. Open the "Production" link above and share it with testers.
pause
goto :eof

:error
echo.
echo Something failed. See the messages above.
pause
