@echo off
setlocal EnableDelayedExpansion
title Prep404 Head-to-Head Verification Runner

echo ==============================================================================
echo             PREP404 HEAD-TO-HEAD: MOBILE APP VS ADMIN STUDIO
echo ==============================================================================
echo.

set ROOT=%~dp0..
cd /d "%ROOT%"

set NODE_PATH=%ROOT%\server\node_modules
node "%ROOT%\server\node_modules\tsx\dist\cli.mjs" "%ROOT%\tools\test_head_to_head.ts"

echo.
pause
