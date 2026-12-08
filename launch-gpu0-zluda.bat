@echo off
rem ComfyUI bound to GPU 0 (default — typically the 6950 XT in the primary PCIe slot)
rem Listens on port 8188.
cd /d "%~dp0"
call "C:\BuildTools\VC\Auxiliary\Build\vcvarsall.bat" x64
set "HIP_PATH=C:\Program Files\AMD\ROCm\6.2\"
set "PATH=%HIP_PATH%bin;%PATH%"
set HIP_VISIBLE_DEVICES=0
set ZLUDA_COMGR_LOG_LEVEL=1
set MIOPEN_FIND_MODE=3
set MIOPEN_LOG_LEVEL=1
set MIOPEN_USER_DB_PATH=D:\AI\ComfyUI\miopen-cache-gpu0
set MIOPEN_CUSTOM_CACHE_DIR=D:\AI\ComfyUI\miopen-cache-gpu0
rem find-DB stores per-shape tuning info; isolating it stops the two GPUs from racing on the same file during first-iter JIT
set MIOPEN_FIND_DB_PATH=D:\AI\ComfyUI\miopen-cache-gpu0\find_db
rem Per-process temp dir so MIOpen's kernel-compile scratch files don't collide with the sibling process
set "TMP=D:\AI\ComfyUI\tmp-gpu0"
set "TEMP=D:\AI\ComfyUI\tmp-gpu0"
if not exist "%MIOPEN_FIND_DB_PATH%" mkdir "%MIOPEN_FIND_DB_PATH%"
if not exist "%TMP%" mkdir "%TMP%"
set FLASH_ATTENTION_TRITON_AMD_ENABLE=TRUE
rem [Jarvis 2026-06-04] expandable_segments fixes the ZLUDA SDXL fragmentation OOM
rem ("can't allocate 122MB despite ~16GB free") so icon/backsplash gen fits on the 6950 XT.
rem It supersedes max_split_size_mb (incompatible), so that's dropped; gc_threshold kept.
rem ORIGINAL (revert here if gpu0 RAM behavior regresses):
rem   set PYTORCH_CUDA_ALLOC_CONF=garbage_collection_threshold:0.9,max_split_size_mb:512
set PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True,garbage_collection_threshold:0.9
echo === GPU0 instance ===
echo HIP_PATH = %HIP_PATH%
echo HIP_VISIBLE_DEVICES = %HIP_VISIBLE_DEVICES%
echo Port = 8188
call venv\Scripts\activate.bat
zluda\zluda.exe -- python main.py --use-quad-cross-attention --reserve-vram 0.3 --disable-async-offload --disable-pinned-memory --listen 127.0.0.1 --port 8188 --output-directory D:\AI\ComfyUI\output\gpu0 --database-url sqlite:///D:/AI/ComfyUI/user/comfyui_gpu0.db
