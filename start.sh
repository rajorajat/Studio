#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

echo "=================================================="
echo "  Binary Defender Studio - Local AI Video Editor"
echo "=================================================="

if [ ! -f ".env" ] && [ -f ".env.example" ]; then
  cp ".env.example" ".env"
  echo "[setup] Created .env from .env.example"
fi

mkdir -p workspace

PYTHON_BIN="${PYTHON_BIN:-python3}"
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  PYTHON_BIN="python"
fi
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  echo "[error] Python 3.10+ not found on PATH."
  exit 1
fi

if ! command -v npm >/dev/null 2>&1; then
  echo "[error] Node.js / npm not found on PATH."
  exit 1
fi

if [ ! -d ".venv" ]; then
  echo "[setup] Creating Python virtual environment in .venv..."
  "$PYTHON_BIN" -m venv .venv
fi

VENV_PY="$ROOT_DIR/.venv/bin/python"

if ! "$VENV_PY" -c "import fastapi, uvicorn, faster_whisper, google.genai, PIL" >/dev/null 2>&1; then
  echo "[setup] Installing Python dependencies..."
  "$VENV_PY" -m pip install --upgrade pip
  "$VENV_PY" -m pip install -r requirements.txt
fi

if [ ! -d "frontend/node_modules" ]; then
  echo "[setup] Installing frontend npm dependencies..."
  (cd frontend && npm install)
fi

BACKEND_PID=""
FRONTEND_PID=""

cleanup() {
  echo ""
  echo "[stop] Shutting down servers..."
  if [ -n "$FRONTEND_PID" ] && kill -0 "$FRONTEND_PID" >/dev/null 2>&1; then
    kill "$FRONTEND_PID" >/dev/null 2>&1 || true
  fi
  if [ -n "$BACKEND_PID" ] && kill -0 "$BACKEND_PID" >/dev/null 2>&1; then
    kill "$BACKEND_PID" >/dev/null 2>&1 || true
  fi
  wait >/dev/null 2>&1 || true
}

trap cleanup EXIT INT TERM

echo "[start] Launching FastAPI backend on http://127.0.0.1:8010 ..."
"$VENV_PY" -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8010 &
BACKEND_PID=$!

echo "[start] Launching Vite frontend on http://localhost:5001 ..."
(cd frontend && npm run dev) &
FRONTEND_PID=$!

echo "[wait] Waiting for backend and frontend health..."
for _ in $(seq 1 60); do
  if curl -fsS "http://127.0.0.1:8010/api/system/check" >/dev/null 2>&1 && \
     curl -fsS "http://localhost:5001" >/dev/null 2>&1; then
    echo "[ready] Opening http://localhost:5001"
    if command -v open >/dev/null 2>&1; then
      open "http://localhost:5001"
    elif command -v xdg-open >/dev/null 2>&1; then
      xdg-open "http://localhost:5001" >/dev/null 2>&1 || true
    fi
    break
  fi
  sleep 0.5
done

wait
