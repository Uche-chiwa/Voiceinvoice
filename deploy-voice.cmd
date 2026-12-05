@echo off
rem Deploys the voice-transcribe function (Groq, free) to Supabase.
rem First run: logs you in to Supabase in the browser.
rem The Groq API key is NOT in here: add it in the Supabase dashboard
rem (Edge Functions > Secrets > GROQ_API_KEY).
title VoiceInvoice - deploy voice function
set "PATH=C:\Program Files\nodejs;%PATH%"
set "SUPABASE=npx --yes supabase@2.120.0"
cd /d "%~dp0"

call %SUPABASE% projects list >nul 2>nul
if errorlevel 1 (
  echo You need to log in to Supabase once. A browser window will open.
  call %SUPABASE% login || goto :error
)
echo.
echo Deploying voice-transcribe...
call %SUPABASE% functions deploy voice-transcribe --project-ref fmczbqrxwjwuepgoiktw --use-api || goto :error
echo.
echo Done. Tell Claude, so the app can switch to the better voice.
pause
goto :eof

:error
echo.
echo Something failed. See the messages above.
pause
