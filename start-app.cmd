@echo off
rem Starts VoiceInvoice at http://localhost:8080 (keep this window open).
rem Serves the last build in app\build\web; it does not rebuild.
title VoiceInvoice - http://localhost:8080
set "PATH=C:\src\flutter\bin;C:\Program Files\Git\cmd;%PATH%"
cd /d "%~dp0app"
if not exist "build\web\index.html" (
  echo No web build found. Building it now - this can take several minutes...
  call flutter build web --dart-define-from-file=env.json || goto :error
)
start "" "http://localhost:8080"
dart run tool/serve_web.dart 8080
goto :eof

:error
echo.
echo The build failed. See the messages above.
pause
