@echo off
rem Runs every Prep404 check on Windows and writes the results to verify_logs\.
rem Double-click it, or run "tools\verify_all.bat" from the project folder.
setlocal EnableDelayedExpansion
set ROOT=%~dp0..
set LOG=%ROOT%\verify_logs
if exist "%LOG%" rmdir /s /q "%LOG%"
mkdir "%LOG%"
set SUMMARY=%LOG%\summary.txt
echo Prep404 verification %DATE% %TIME% > "%SUMMARY%"

echo [0/7] Installing dependencies (updates lockfiles after manifest changes)...
cd /d "%ROOT%\server"
call npm install --no-audit --no-fund > "%LOG%\server_npm_install.txt" 2>&1
echo server npm install: exit !ERRORLEVEL! >> "%SUMMARY%"
cd /d "%ROOT%"
call flutter pub get > "%LOG%\flutter_pub_get.txt" 2>&1
echo flutter pub get: exit !ERRORLEVEL! >> "%SUMMARY%"

echo [1/7] Server type check...
cd /d "%ROOT%\server"
call node node_modules\typescript\bin\tsc --noEmit -p . > "%LOG%\server_tsc.txt" 2>&1
echo server tsc: exit !ERRORLEVEL! >> "%SUMMARY%"

echo [2/7] Server tests...
for %%f in (test\*.test.ts) do (
  echo ===== %%f >> "%LOG%\server_tests.txt"
  call node_modules\.bin\tsx.cmd %%f >> "%LOG%\server_tests.txt" 2>&1
  echo server test %%~nxf: exit !ERRORLEVEL! >> "%SUMMARY%"
)

echo [3/7] Admin type check and tests...
cd /d "%ROOT%\admin"
call node node_modules\typescript\bin\tsc --noEmit -p . > "%LOG%\admin_tsc.txt" 2>&1
echo admin tsc: exit !ERRORLEVEL! >> "%SUMMARY%"
call node --experimental-strip-types --test "test/**/*.test.mjs" > "%LOG%\admin_tests.txt" 2>&1
echo admin tests: exit !ERRORLEVEL! >> "%SUMMARY%"

cd /d "%ROOT%"
echo [4/7] flutter analyze...
call flutter analyze > "%LOG%\flutter_analyze.txt" 2>&1
echo flutter analyze: exit !ERRORLEVEL! >> "%SUMMARY%"

echo [5/7] flutter test...
call flutter test > "%LOG%\flutter_test.txt" 2>&1
echo flutter test: exit !ERRORLEVEL! >> "%SUMMARY%"

echo [6/7] Android debug build...
call flutter build apk --debug > "%LOG%\flutter_build.txt" 2>&1
echo flutter build debug: exit !ERRORLEVEL! >> "%SUMMARY%"

echo [7/7] Release guard (a release with no API settings must be refused)...
call flutter build apk --release > "%LOG%\release_guard.txt" 2>&1
findstr /C:"Release build blocked" "%LOG%\release_guard.txt" > nul
if !ERRORLEVEL! EQU 0 (echo release guard: OK, blocked as expected >> "%SUMMARY%") else (echo release guard: NOT TRIGGERED, see release_guard.txt >> "%SUMMARY%")

echo.
type "%SUMMARY%"
echo.
echo Done. Logs are in %LOG%
pause
