@echo off
setlocal enabledelayedexpansion
title Prep404 Lab AI Fleet - 16GB RTX A4000 Model Puller
color 0A

:: Ensure Ollama is found in PATH even immediately after installation
set "PATH=%LOCALAPPDATA%\Programs\Ollama;%PATH%"

echo.
echo ==========================================================================
echo   Prep404 GPU Fleet - 16GB RTX A4000 Model Puller
echo   Optimized for NVIDIA RTX A4000 (16GB GDDR6 VRAM)
echo ==========================================================================
echo.
echo   [1] Pull Recommended 16GB A4000 Suite:
echo       - qwen2.5-coder:14b  (~9.0 GB)  [SOTA Coding]
echo       - qwen2.5-vl:7b      (~6.0 GB)  [High-Res Scan / LaTeX OCR]
echo       - qwen3:8b           (~5.0 GB)  [Agentic Tool Calling]
echo.
echo   [2] Pull qwen2.5-coder:14b only   (~9.0 GB) - SOTA Coding
echo   [3] Pull qwen2.5-vl:7b only       (~6.0 GB) - High-Res Book Scans / LaTeX
echo   [4] Pull qwen3:8b only            (~5.0 GB) - 8B Agentic / Tool Calling
echo   [5] Pull qwen3:14b only           (~9.5 GB) - 14B Agentic / Multi-Step
echo   [6] Pull qwen2.5-coder:7b only    (~4.7 GB) - Ultra-Fast Lightweight Coder
echo   [0] Exit
echo.

set "CHOICE="
set /p CHOICE="Enter your choice (1-6, 0 to exit): "

if not defined CHOICE goto end
set "CHOICE=%CHOICE: =%"

if "%CHOICE%"=="1" goto pullsuite
if "%CHOICE%"=="2" goto pullcoder14b
if "%CHOICE%"=="3" goto pullvl7b
if "%CHOICE%"=="4" goto pullqwen3_8b
if "%CHOICE%"=="5" goto pullqwen3_14b
if "%CHOICE%"=="6" goto pullcoder7b
if "%CHOICE%"=="0" goto end
echo Invalid choice. Exiting.
goto end

:pullsuite
echo.
echo ==========================================================================
echo [*] Pulling Recommended 16GB A4000 Suite (3 Models)...
echo ==========================================================================
echo.
echo [1/3] Pulling qwen2.5-coder:14b ...
ollama pull qwen2.5-coder:14b
echo.
echo [2/3] Pulling qwen2.5-vl:7b ...
ollama pull qwen2.5-vl:7b
echo.
echo [3/3] Pulling qwen3:8b ...
ollama pull qwen3:8b
goto done

:pullcoder14b
echo.
echo [*] Pulling qwen2.5-coder:14b ...
ollama pull qwen2.5-coder:14b
goto done

:pullvl7b
echo.
echo [*] Pulling qwen2.5-vl:7b ...
ollama pull qwen2.5-vl:7b
goto done

:pullqwen3_8b
echo.
echo [*] Pulling qwen3:8b ...
ollama pull qwen3:8b
goto done

:pullqwen3_14b
echo.
echo [*] Pulling qwen3:14b ...
ollama pull qwen3:14b
goto done

:pullcoder7b
echo.
echo [*] Pulling qwen2.5-coder:7b ...
ollama pull qwen2.5-coder:7b
goto done

:done
echo.
echo ==========================================================================
echo   Download Complete! Installed models on this PC:
echo ==========================================================================
ollama list
echo.

:end
pause
