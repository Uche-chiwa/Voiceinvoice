@echo off
rem Opens the VoiceInvoice showcase (phone mockup for recording) at http://localhost:8090.
rem The phone runs the app from this computer (http://localhost:8080), which loads
rem much faster than the live site on a slow connection. Keep both windows open.
rem To show the live site instead, open http://localhost:8090 without ?app=...
title VoiceInvoice showcase - http://localhost:8090
set "PATH=C:\src\flutter\bin;C:\Program Files\Git\cmd;%PATH%"
if not exist "%~dp0app\build\web\index.html" (
  echo No app build found. Run start-app.cmd once first.
  pause
  goto :eof
)
start "VoiceInvoice app - http://localhost:8080" /min /d "%~dp0app" dart run tool/serve_web.dart 8080
cd /d "%~dp0showcase"
start "" "http://localhost:8090/?app=http://localhost:8080"
node serve.cjs 8090
