@echo off
rem ComfyUI bound to GPU 1 (6900 XT) on port 8190 — the Mode 2 ("independent
rem instances") launcher for the 6900. ADDITIVE: a sibling of launch-gpu1.bat,
rem which stays on :8189 (legacy/unused; the 3060's launch-gpu2.bat owns :8189 in
rem monitor.json). Mode 2 runs the 3060 (:8189) AND the 6900 together, so the
rem 6900 needs a distinct port — hence :8190 here. Same card => reuses the gpu1
rem MIOpen cache / output / db (only one 6900 instance ever runs at a time).
cd /d "%~dp0"
call "C:\BuildTools\VC\Auxiliary\Build\vcvarsall.bat" x64
set "HIP_PATH=C:\Program Files\AMD\ROCm\6.2\"
set "PATH=%HIP_PATH%bin;%PATH%"
rem VERIFIED: HIP device 0 = RX 6900 XT, device 1 = RX 6950 XT. Mode 2 wants the
rem 6900 (per "3060 + 6900"), so HIP device 0.
set HIP_VISIBLE_DEVICES=0
set ZLUDA_COMGR_LOG_LEVEL=1
set MIOPEN_FIND_MODE=3
set MIOPEN_LOG_LEVEL=1
set MIOPEN_USER_DB_PATH=D:\AI\ComfyUI\miopen-cache-gpu1
set MIOPEN_CUSTOM_CACHE_DIR=D:\AI\ComfyUI\miopen-cache-gpu1
set MIOPEN_FIND_DB_PATH=D:\AI\ComfyUI\miopen-cache-gpu1\find_db
set "TMP=D:\AI\ComfyUI\tmp-gpu1"
set "TEMP=D:\AI\ComfyUI\tmp-gpu1"
if not exist "%MIOPEN_FIND_DB_PATH%" mkdir "%MIOPEN_FIND_DB_PATH%"
if not exist "%TMP%" mkdir "%TMP%"
set FLASH_ATTENTION_TRITON_AMD_ENABLE=TRUE
set PYTORCH_CUDA_ALLOC_CONF=garbage_collection_threshold:0.9,max_split_size_mb:512
echo === GPU1 (6900 XT) instance — Mode 2 ===
echo HIP_PATH = %HIP_PATH%
echo HIP_VISIBLE_DEVICES = %HIP_VISIBLE_DEVICES%
echo Port = 8190
call venv\Scripts\activate.bat
zluda\zluda.exe -- python main.py --use-quad-cross-attention --reserve-vram 0.3 --disable-async-offload --disable-pinned-memory --listen 127.0.0.1 --port 8190 --output-directory D:\AI\ComfyUI\output\gpu1 --database-url sqlite:///D:/AI/ComfyUI/user/comfyui_gpu1.db
