@echo off
setlocal EnableDelayedExpansion

REM ============================================================
REM NginxWidget â€” single-file self-contained build
REM ============================================================

REM ---- ANSI escape ----
for /f "delims=" %%a in ('powershell -NoProfile -Command "[char]27"') do set "ESC=%%a"
set "C_RESET=%ESC%[0m"
set "C_DIM=%ESC%[90m"
set "C_INFO=%ESC%[36m"
set "C_OK=%ESC%[32m"
set "C_WARN=%ESC%[33m"
set "C_ERR=%ESC%[31m"
set "C_STEP=%ESC%[95m"
set "C_TITLE=%ESC%[1;36m"
set "C_LABEL=%ESC%[1;97m"

REM ---- Paths ----
set "PROJ_DIR=%~dp0"
set "PROJ_FILE=%PROJ_DIR%NginxWidget.csproj"
set "PUBLISH_DIR=%PROJ_DIR%publish"
set "OUT_EXE_NAME=NginxWidget.exe"
set "OUT_EXE=%PUBLISH_DIR%\%OUT_EXE_NAME%"
set "DEPLOY_DIR=C:\Project\nginx-1.30.0"
set "DEPLOY_EXE=%DEPLOY_DIR%\%OUT_EXE_NAME%"
set "ROOT_DIR=%PROJ_DIR%.."
set "ROOT_EXE=%ROOT_DIR%\%OUT_EXE_NAME%"
set "RID=win-x64"
set "CFG=Release"

REM ---- Banner ----
echo.
echo %C_TITLE%=========================================================%C_RESET%
echo %C_TITLE%             %C_LABEL%N G I N X   W I D G E T   B U I L D%C_RESET%
echo %C_TITLE%=========================================================%C_RESET%
echo   %C_DIM%Project%C_RESET%    %PROJ_FILE%
echo   %C_DIM%Config%C_RESET%     %CFG%   (single-file, self-contained, %RID%)
echo   %C_DIM%Output%C_RESET%     %OUT_EXE%
echo   %C_DIM%Deploy%C_RESET%     %DEPLOY_EXE%
echo   %C_DIM%Root  %C_RESET%     %ROOT_EXE%
echo %C_TITLE%=========================================================%C_RESET%
echo.

REM ---- 0. Tooling check ----
call :log STEP "Checking dotnet SDK..."
where dotnet >nul 2>&1
if errorlevel 1 (
    call :log ERR "'dotnet' not found in PATH. Install .NET SDK 8.0+."
    exit /b 1
)
for /f "usebackq delims=" %%v in (`dotnet --version 2^>nul`) do set "DOTNET_VER=%%v"
call :log OK "dotnet SDK %DOTNET_VER% found."

REM ---- 1. Clean previous output ----
call :log STEP "Cleaning previous publish output..."
if exist "%PUBLISH_DIR%" (
    rmdir /S /Q "%PUBLISH_DIR%" 2>nul
    if exist "%PUBLISH_DIR%" (
        call :log WARN "Could not fully remove %PUBLISH_DIR% (in use?)."
    ) else (
        call :log OK  "Removed %PUBLISH_DIR%"
    )
) else (
    call :log DIM "No previous publish dir to clean."
)

REM ---- 2. dotnet publish (single-file, self-contained) ----
call :log STEP "Publishing single-file exe (this may take 30-60s)..."
echo.
set "BUILD_LOG=%TEMP%\_nginxwidget_build.log"

dotnet publish "%PROJ_FILE%" ^
    -c %CFG% ^
    -r %RID% ^
    --self-contained true ^
    --nologo ^
    -v minimal ^
    -p:PublishSingleFile=true ^
    -p:IncludeNativeLibrariesForSelfExtract=true ^
    -p:EnableCompressionInSingleFile=true ^
    -p:DebugType=None ^
    -p:DebugSymbols=false ^
    -o "%PUBLISH_DIR%" > "%BUILD_LOG%" 2>&1
set "RC=%ERRORLEVEL%"

REM ---- 2a. Re-emit dotnet log with our prefix + level color ----
set "_LV=INFO"
if not "%RC%"=="0" set "_LV=ERR"
for /f "usebackq delims=" %%L in ("%BUILD_LOG%") do (
    set "_LINE=%%L"
    if defined _LINE call :emit !_LV! "%%L"
)
del "%BUILD_LOG%" >nul 2>&1
echo.

REM ---- 3. Result ----
if not "%RC%"=="0" (
    call :log ERR "Build FAILED with exit code %RC%."
    exit /b %RC%
)

if not exist "%OUT_EXE%" (
    call :log ERR "Build returned 0 but %OUT_EXE_NAME% is missing."
    exit /b 1
)

REM Pretty file size
for %%S in ("%OUT_EXE%") do set /a "FSIZE_MB=%%~zS/1024/1024"
for %%S in ("%OUT_EXE%") do set "FSIZE_B=%%~zS"
call :log OK  "Build SUCCEEDED."
call :log INFO "Output : %OUT_EXE%"
call :log INFO "Size   : !FSIZE_MB! MB  (!FSIZE_B! bytes)"

REM ---- 4. Deploy: copy exe to nginx home ----
call :log STEP "Deploying to %DEPLOY_DIR%..."

REM Kill running widget if it's holding the destination exe
tasklist /FI "IMAGENAME eq %OUT_EXE_NAME%" 2>nul | findstr /I "%OUT_EXE_NAME%" >nul
if not errorlevel 1 (
    call :log WARN "Running %OUT_EXE_NAME% detected. Terminating before overwrite..."
    taskkill /F /IM "%OUT_EXE_NAME%" >nul 2>&1
    timeout /t 1 >nul
)

if not exist "%DEPLOY_DIR%" mkdir "%DEPLOY_DIR%" 2>nul
copy /Y "%OUT_EXE%" "%DEPLOY_EXE%" >nul 2>&1
if errorlevel 1 (
    call :log ERR "Copy failed: %OUT_EXE% -> %DEPLOY_EXE%"
    exit /b 1
)
call :log OK  "Deployed: %DEPLOY_EXE%"

REM ---- 5. Copy exe to project root ----
call :log STEP "Copying exe to project root %ROOT_DIR%..."
copy /Y "%OUT_EXE%" "%ROOT_EXE%" >nul 2>&1
if errorlevel 1 (
    call :log ERR "Copy failed: %OUT_EXE% -> %ROOT_EXE%"
    exit /b 1
)
call :log OK  "Copied: %ROOT_EXE%"

echo.
echo %C_TITLE%=========================================================%C_RESET%
call :log OK  "Done. Run with:  %DEPLOY_EXE%"
echo %C_TITLE%=========================================================%C_RESET%
exit /b 0


REM ============================================================
REM :log <LEVEL> "<message>"
REM   LEVEL : INFO | OK | WARN | ERR | STEP | DIM
REM   Output: [yyyy-MM-dd HH:mm:ss] [TAG] colored message
REM ============================================================
:log
set "_LV=%~1"
set "_MSG=%~2"
for /f "usebackq delims=" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm:ss'"`) do set "_TS=%%t"
call :_tag %_LV%
echo %C_DIM%[!_TS!]%C_RESET% !_TAG! !_COL!!_MSG!%C_RESET%
goto :eof

REM Like :log but expects already-determined level via param 1
:emit
set "_LV=%~1"
set "_MSG=%~2"
for /f "usebackq delims=" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'HH:mm:ss'"`) do set "_TS=%%t"
call :_tag %_LV%
echo %C_DIM%[!_TS!]%C_RESET% !_TAG! !_COL!!_MSG!%C_RESET%
goto :eof

:_tag
set "_TAG="
set "_COL="
if /I "%~1"=="OK"   ( set "_TAG=%C_OK%[  OK  ]%C_RESET%"  & set "_COL=%C_OK%"   )
if /I "%~1"=="INFO" ( set "_TAG=%C_INFO%[ INFO ]%C_RESET%" & set "_COL=%C_INFO%" )
if /I "%~1"=="WARN" ( set "_TAG=%C_WARN%[ WARN ]%C_RESET%" & set "_COL=%C_WARN%" )
if /I "%~1"=="ERR"  ( set "_TAG=%C_ERR%[ FAIL ]%C_RESET%"  & set "_COL=%C_ERR%"  )
if /I "%~1"=="STEP" ( set "_TAG=%C_STEP%[ STEP ]%C_RESET%" & set "_COL=%C_STEP%" )
if /I "%~1"=="DIM"  ( set "_TAG=%C_DIM%[ SKIP ]%C_RESET%"  & set "_COL=%C_DIM%"  )
goto :eof
