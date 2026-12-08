@echo off
rem ComfyUI on the 6900 XT (HIP device 1) bound to port 8188 — the DEFAULT-mode
rem image-gen / general-gen card. This shifts Default gen off the 6950 XT (HIP 0,
rem the primary/display card) onto the headless 6900, while keeping :8188 as the
rem standing gen port (tailscale-served + image_gen_comfyui_url) so nothing else
rem changes. Mirrors launch-gpu0's icon-gen profile (expandable_segments fixes the
rem ZLUDA SDXL fragmentation OOM). Mutually exclusive with launch-gpu0 (6950 :8188)
rem and launch-gpu1-8190 (6900 :8190) — only one runs at a time per mode. Shares the
rem 6900's MIOpen cache (miopen-cache-gpu1) so kernels are reused across its ports.
cd /d "%~dp0"
call "C:\BuildTools\VC\Auxiliary\Build\vcvarsall.bat" x64
set "HIP_PATH=C:\Program Files\AMD\ROCm\6.2\"
set "PATH=%HIP_PATH%bin;%PATH%"
rem VERIFIED via torch enumeration: HIP device 0 = RX 6900 XT, device 1 = RX 6950 XT
rem (the OLD launch-gpu0/launch-gpu1 "6950/6900" labels were inverted). So the 6900
rem image-gen card is HIP device 0.
set HIP_VISIBLE_DEVICES=0
set ZLUDA_COMGR_LOG_LEVEL=1
set MIOPEN_FIND_MODE=3
set MIOPEN_LOG_LEVEL=1
set MIOPEN_USER_DB_PATH=D:\AI\ComfyUI\miopen-cache-gpu1
set MIOPEN_CUSTOM_CACHE_DIR=D:\AI\ComfyUI\miopen-cache-gpu1
set MIOPEN_FIND_DB_PATH=D:\AI\ComfyUI\miopen-cache-gpu1\find_db
set "TMP=D:\AI\ComfyUI\tmp-gpu1-8188"
set "TEMP=D:\AI\ComfyUI\tmp-gpu1-8188"
if not exist "%MIOPEN_FIND_DB_PATH%" mkdir "%MIOPEN_FIND_DB_PATH%"
if not exist "%TMP%" mkdir "%TMP%"
set FLASH_ATTENTION_TRITON_AMD_ENABLE=TRUE
set PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True,garbage_collection_threshold:0.9
echo === 6900 XT gen instance (Default) ===
echo HIP_VISIBLE_DEVICES = %HIP_VISIBLE_DEVICES%
echo Port = 8188
call venv\Scripts\activate.bat
zluda\zluda.exe -- python main.py --use-quad-cross-attention --reserve-vram 0.3 --disable-async-offload --disable-pinned-memory --listen 127.0.0.1 --port 8188 --output-directory D:\AI\ComfyUI\output\gpu1-8188 --database-url sqlite:///D:/AI/ComfyUI/user/comfyui_gpu1_8188.db
