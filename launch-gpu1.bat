@echo off
rem ComfyUI bound to GPU 1 (typically the 6900 XT in the secondary PCIe slot)
rem Listens on port 8189 — separate instance from the GPU 0 one.
rem
rem If you find GPU 0 and GPU 1 are swapped (i.e. this launcher binds to your
rem 6950 XT and the other to your 6900 XT), just change HIP_VISIBLE_DEVICES below.
cd /d "%~dp0"
call "C:\BuildTools\VC\Auxiliary\Build\vcvarsall.bat" x64
set "HIP_PATH=C:\Program Files\AMD\ROCm\6.2\"
set "PATH=%HIP_PATH%bin;%PATH%"
set HIP_VISIBLE_DEVICES=1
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
echo === GPU1 instance ===
echo HIP_PATH = %HIP_PATH%
echo HIP_VISIBLE_DEVICES = %HIP_VISIBLE_DEVICES%
echo Port = 8189
call venv\Scripts\activate.bat
zluda\zluda.exe -- python main.py --use-quad-cross-attention --reserve-vram 0.3 --disable-async-offload --disable-pinned-memory --listen 0.0.0.0 --port 8189 --output-directory D:\AI\ComfyUI\output\gpu1 --database-url sqlite:///D:/AI/ComfyUI/user/comfyui_gpu1.db
