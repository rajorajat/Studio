@echo off
setlocal enabledelayedexpansion

echo ==================================================
echo   Binary Defender Studio - Local AI Video Editor
echo ==================================================

cd /d "%~dp0"

if not exist ".env" (
    if exist ".env.example" (
        copy /Y ".env.example" ".env" >nul
        echo [setup] Created .env from .env.example
    )
)

if not exist "workspace" mkdir "workspace"

where python >nul 2>nul
if errorlevel 1 (
    echo [error] Python 3.10+ not found on PATH. Please install Python and try again.
    pause
    exit /b 1
)

where npm >nul 2>nul
if errorlevel 1 (
    echo [error] Node.js / npm not found on PATH. Please install Node.js 18+ and try again.
    pause
    exit /b 1
)

if not exist ".venv\Scripts\python.exe" (
    echo [setup] Creating Python virtual environment in .venv...
    python -m venv .venv
    if errorlevel 1 (
        echo [error] Failed to create .venv
        pause
        exit /b 1
    )
)

set "VENV_PY=%~dp0.venv\Scripts\python.exe"

"%VENV_PY%" -c "import fastapi, uvicorn, faster_whisper, google.genai, PIL" >nul 2>nul
if errorlevel 1 (
    echo [setup] Installing Python dependencies...
    "%VENV_PY%" -m pip install --upgrade pip
    "%VENV_PY%" -m pip install -r requirements.txt
    if errorlevel 1 (
        echo [error] Failed to install Python dependencies.
        pause
        exit /b 1
    )
)

if not exist "frontend\node_modules" (
    echo [setup] Installing frontend npm dependencies...
    pushd frontend
    call npm.cmd install
    if errorlevel 1 (
        popd
        echo [error] Failed to install frontend dependencies.
        pause
        exit /b 1
    )
    popd
)

echo [start] Launching FastAPI backend on http://127.0.0.1:8010 ...
start "BDS-Backend" /B "%VENV_PY%" -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8010

echo [start] Launching Vite frontend on http://localhost:5001 ...
pushd frontend
start "BDS-Frontend" /B cmd /c "npm.cmd run dev"
popd

echo [wait] Waiting for backend and frontend health...
powershell -NoProfile -Command ^
  "$ok=$false; for($i=0; $i -lt 60; $i++){ try { $b=Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:8010/api/system/check' -TimeoutSec 2; $f=Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:5001' -TimeoutSec 2; if($b.StatusCode -eq 200 -and $f.StatusCode -eq 200){ $ok=$true; break } } catch {}; Start-Sleep -Milliseconds 500 }; if($ok){ Write-Host '[ready] Opening http://localhost:5001'; Start-Process 'http://localhost:5001' } else { Write-Host '[warn] Timed out waiting for services; open http://localhost:5001 manually.' }"

echo.
echo Binary Defender Studio is running. Press any key to stop both servers...
pause >nul

echo [stop] Shutting down servers...
powershell -NoProfile -Command ^
  "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'uvicorn backend\.app\.main:app' -or $_.CommandLine -match 'vite.*5001' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

endlocal
