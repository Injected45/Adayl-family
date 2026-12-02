@echo off
REM build_web.bat - builds the website for Netlify and zips it.
REM Run it together with build_apk.bat at EVERY release, then drag
REM app\build\adayl-web.zip onto https://app.netlify.com/projects/adayl/deploys
setlocal
cd /d "%~dp0app"
set "SUPABASE_URL=https://wvryyidbjvvomurvfhpw.supabase.co"
set "SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind2cnl5aWRianZ2b211cnZmaHB3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODY3MjgzMzgsImV4cCI6MjEwMjMwNDMzOH0.ZvppQmbFK_mU-XWocTFqc9zIUW0CTb9lctD_9yuZ8nk"
REM The WEB client of the Google project adyl-dev. It must be listed in
REM Supabase > Authentication > Sign In / Providers > Google > Client IDs.
set "GOOGLE_WEB_CLIENT_ID=581970576385-nc7vk2komgj2j8lkiujptj84gm577ee8.apps.googleusercontent.com"
call flutter build web --release --base-href / --dart-define=SUPABASE_URL=%SUPABASE_URL% --dart-define=SUPABASE_ANON_KEY=%SUPABASE_ANON_KEY% --dart-define=GOOGLE_SERVER_CLIENT_ID=%GOOGLE_WEB_CLIENT_ID% --dart-define=GOOGLE_CLIENT_ID=%GOOGLE_WEB_CLIENT_ID%
if errorlevel 1 (echo build failed & exit /b 1)
> build\web\_redirects echo /*    /index.html   200
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\zip_web.ps1"
echo.
echo Done. Drag app\build\adayl-web.zip onto the Netlify deploys page.
