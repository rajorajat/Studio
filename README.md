# Binary Defender Studio — Local AI Video Editor

A locally-run AI video editing studio built for the **Binary Defender** educational YouTube channel (IT networking, cloud tutorials, and tech concepts). Runs 100% on `localhost` with zero cloud hosting, accounts, or monetization.

---

## Prerequisites

- **Python 3.10+** (`python --version`)
- **Node.js 18+ & npm** (`node --version`)
- **FFmpeg & ffprobe** on your system `PATH`:
  - **Windows:** `winget install Gyan.FFmpeg` (or `choco install ffmpeg` / `scoop install ffmpeg`)
  - **macOS:** `brew install ffmpeg`
  - **Linux (Ubuntu/Debian):** `sudo apt update && sudo apt install -y ffmpeg`

*(Optional for AI Director & faster transcription)*
- **Gemini API Key** (free tier or paid key from [Google AI Studio](https://aistudio.google.com/apikey)) — if omitted or offline, the studio automatically falls back to its built-in **Local Rule-Based Director**.
- **NVIDIA GPU + CUDA** — auto-detected by `faster-whisper` and FFmpeg (`h264_nvenc`). Falls back smoothly to CPU (`int8` + `libx264` or Intel `h264_qsv` / AMD `h264_amf`).

---

## One-Click Start

### Windows
Double-click **`start.bat`** (or run `.\start.bat` in terminal).

### macOS / Linux
```bash
chmod +x start.sh
./start.sh
```

The launcher script automatically:
1. Copies `.env.example` to `.env` if `.env` does not exist yet.
2. Creates a Python `.venv` and installs `requirements.txt` if missing.
3. Installs `frontend/node_modules` if missing.
4. Starts the FastAPI backend (`http://127.0.0.1:8010`) and Vite frontend (`http://localhost:5001`).
5. Waits for health checks and opens **`http://localhost:5001`** in your browser.

---

## Getting a Gemini API Key (Optional)

1. Visit [Google AI Studio](https://aistudio.google.com/apikey) and sign in.
2. Click **Create API key**.
3. Open `.env` in the project root and set:
   ```env
   GEMINI_API_KEY=your_key_here
   GEMINI_MODEL=gemini-2.5-flash
   ```
4. Restart the backend (or click **Re-check** / **Re-run AI Director**).

> **Offline Mode:** If `GEMINI_API_KEY` is blank or there is no internet connection, the UI clearly shows **Local Director Active** and performs silence removal, filler/retake trimming, regex-based technical-term zooms/callouts, captions, and YouTube metadata locally.

---

## Editing Workflow Walkthrough

1. **Upload:** Drag and drop an `.mp4`, `.mov`, or `.mkv` video. Multi-GB files stream directly to `./workspace/<project_id>/source/` in 1 MiB chunks. The backend probes media metadata (`ffprobe`), extracts a 16 kHz mono WAV, and generates a 720p proxy MP4 for smooth browser scrubbing.
2. **Transcribe:** Choose a `faster-whisper` model (`base`, `small`, `medium`, `large-v3`) and click **Transcribe**. Watch live SSE progress as word-level timestamps (`VAD` enabled) populate the interactive transcript.
3. **Run AI Director:** Adjust silence threshold (`-35 dB` default), min silence (`0.8 s` default), zoom intensity, and caption style, then click **Run AI Director**.
4. **Review & Refine:**
   - **Transcript:** Click any word to seek; red strikethrough = cut, sky blue = zoom, emerald = callout, amber = filler. Shift+Click a range of words to manually add a Cut, Zoom, or Callout.
   - **Video Player:** Live preview skips enabled cuts, previews CSS zooms, callouts, subscribe pill, and active-word captions. Keyboard shortcuts: `Space`/`K` (play/pause), `J`/`L` (±5s), `←`/`→` (±1s).
   - **Timeline:** Click any clip to toggle it ON/OFF, drag to reposition, or drag edges to trim. All edits auto-save to `edl.json`.
5. **Metadata:** Switch to the **Metadata** tab to edit/copy 3 high-CTR titles, chapter timestamps (remapped to the post-cut timeline), SEO description, and 3 pinned comments.
6. **Export:** Switch to **Export** (or click **Render MP4**), pick resolution (`1080p`/`720p`), FPS mode (`Match Source` recommended vs `Force 60 fps`), and H.264 encoder, then export with two-pass `-14 LUFS` EBU R128 loudness normalization, `.srt` sidecar, and live FFmpeg progress/ETA.

---

## Configuration (`.env`)

| Variable | Default | Description |
|---|---|---|
| `GEMINI_API_KEY` | *(empty)* | Google Gemini API key for AI Director |
| `GEMINI_MODEL` | `gemini-2.5-flash` | Gemini model ID read dynamically from `.env` |
| `WHISPER_MODEL` | `small` | Default `faster-whisper` size (`base`/`small`/`medium`/`large-v3`) |
| `WORKSPACE_DIR` | `./workspace` | Disk directory storing projects, proxies, EDLs, and renders |

---

## Project Structure

```text
├── backend/
│   ├── app/
│   │   ├── main.py                # FastAPI app, CORS, startup checks
│   │   ├── config.py              # Pydantic .env settings
│   │   ├── models/schemas.py      # EDL, Transcript, Media, API schemas
│   │   ├── routers/               # /api/system/check, /api/projects/*
│   │   └── services/
│   │       ├── system_service.py      # FFmpeg/ffprobe, GPU, encoders, internet
│   │       ├── storage_service.py     # SQLite + per-project workspace JSON
│   │       ├── ffmpeg_service.py      # Probe, 720p proxy, 16kHz mono WAV
│   │       ├── transcribe_service.py  # faster-whisper word timestamps + SSE
│   │       ├── analysis_service.py    # silencedetect, fillers, retakes
│   │       ├── director_service.py    # Gemini SDK + Local Director fallback
│   │       ├── metadata_service.py    # YouTube titles, chapters, comments
│   │       ├── captions_service.py    # .ass active-word highlight + .srt
│   │       ├── assets_service.py      # Callout PNGs, subscribe MOV & SFX WAV
│   │       ├── render_service.py      # Batched cuts, zooms, overlays, loudnorm
│   │       └── timeline_utils.py      # source_to_output_time() single source
│   └── prompts/director_prompt.txt
├── frontend/                      # Vite + React + TypeScript + Tailwind CSS
├── tests/                         # Unit & end-to-end FFmpeg render tests
├── .env.example
├── requirements.txt
├── start.bat
└── start.sh
```

---

## Troubleshooting

- **FFmpeg / ffprobe missing on PATH:** Install FFmpeg (e.g. `winget install Gyan.FFmpeg`), then click **Re-check System** in the UI modal (on Windows the backend also inspects WinGet links & registry PATH automatically).
- **Slow transcription on CPU:** Switch Whisper model from `small` to `base` in the Transcript header or `.env`, or run on an NVIDIA CUDA GPU for ~5–10x speedup.
- **Large multi-GB uploads:** Uploads stream in 1 MiB chunks directly to disk without buffering in RAM; proxy generation may take 30–90s on very long 4K recordings.
- **Port 5001 or 8010 already in use:** Update `frontend/vite.config.ts` / `frontend/package.json` (frontend port) or `backend/app/config.py` / `frontend/src/api/client.ts` (backend port).

## Known Limitations

- Whisper model weights are downloaded from Hugging Face on first transcription run if not already cached locally.
- Browser preview uses CSS transforms for zoom approximation and skips cuts via HTML5 `video.currentTime` seeking, so cut transitions are slightly smoother in the final FFmpeg MP4 render than in live browser preview.
