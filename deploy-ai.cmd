@echo off
rem Deploys the AI functions (voice-parse, ai-summary) to Supabase.
rem First run: logs you in to Supabase in the browser.
rem The Anthropic API key is NOT in here: add it in the Supabase dashboard
rem (Edge Functions > Secrets > ANTHROPIC_API_KEY).
title VoiceInvoice - deploy AI function
set "PATH=C:\Program Files\nodejs;%PATH%"
set "SUPABASE=npx --yes supabase@2.120.0"
cd /d "%~dp0"

call %SUPABASE% projects list >nul 2>nul
if errorlevel 1 (
  echo You need to log in to Supabase once. A browser window will open.
  call %SUPABASE% login || goto :error
)
echo.
echo Deploying voice-parse...
call %SUPABASE% functions deploy voice-parse --project-ref fmczbqrxwjwuepgoiktw --use-api || goto :error
echo Deploying ai-summary...
call %SUPABASE% functions deploy ai-summary --project-ref fmczbqrxwjwuepgoiktw --use-api || goto :error
echo.
echo Done. Voice lists and daily summaries now use AI (once ANTHROPIC_API_KEY is set).
pause
goto :eof

:error
echo.
echo Something failed. See the messages above.
pause
