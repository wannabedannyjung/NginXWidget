@echo off
setlocal

REM ==============================
REM Nginx Control Script (Windows)
REM ==============================

set NGINX_HOME=C:\Project\NginxWidget
set NGINX_EXE=%NGINX_HOME%\nginx.exe
set NGINX_CONF=%NGINX_HOME%\conf\nginx.conf

cd /d "%NGINX_HOME%"

:menu
echo.
echo ==============================
echo Nginx Control Menu
echo ==============================
echo 1. Start Nginx
echo 2. Stop Nginx
echo 3. Reload Config
echo 4. Restart Nginx
echo 5. Check Config
echo 0. Exit
echo ==============================

set "choice="
set /p choice=Select option:

if "%choice%"=="0" goto end
if "%choice%"=="1" goto start
if "%choice%"=="2" goto stop
if "%choice%"=="3" goto reload
if "%choice%"=="4" goto restart
if "%choice%"=="5" goto test

echo Invalid choice: %choice%
goto menu

:start
echo Starting Nginx...
start "" "%NGINX_EXE%" -c "%NGINX_CONF%"
goto menu

:stop
echo Stopping Nginx...
"%NGINX_EXE%" -s stop
goto menu

:reload
echo Checking config before reload...
"%NGINX_EXE%" -t -c "%NGINX_CONF%"
if errorlevel 1 (
    echo.
    echo Config test failed. Reload canceled.
    goto menu
)
echo Reloading config...
"%NGINX_EXE%" -s reload
goto menu

:restart
echo Checking config before restart...
"%NGINX_EXE%" -t -c "%NGINX_CONF%"
if errorlevel 1 (
    echo.
    echo Config test failed. Restart canceled.
    goto menu
)
echo Reloading config first...
"%NGINX_EXE%" -s reload
if not errorlevel 1 (
    echo Reload completed.
    goto menu
)
echo Reload failed. Trying full restart...
"%NGINX_EXE%" -s stop
timeout /t 2 >nul
start "" "%NGINX_EXE%" -c "%NGINX_CONF%"
goto menu

:test
echo Checking config...
"%NGINX_EXE%" -t -c "%NGINX_CONF%"
goto menu

:end
echo Bye.
