@echo off
cd /d "%~dp0"
rem --- Visual Studio Build Tools (MSVC + Windows SDK headers, for Triton/clang) ---
call "C:\BuildTools\VC\Auxiliary\Build\vcvarsall.bat" x64
rem --- AMD HIP SDK (ZLUDA's compute backend) ---
set "HIP_PATH=C:\Program Files\AMD\ROCm\6.2\"
set "PATH=%HIP_PATH%bin;%PATH%"
set HIP_VISIBLE_DEVICES=0
rem --- ZLUDA & MIOpen ---
set ZLUDA_COMGR_LOG_LEVEL=1
set MIOPEN_FIND_MODE=3
set MIOPEN_LOG_LEVEL=1
set MIOPEN_USER_DB_PATH=D:\AI\ComfyUI\miopen-cache
set MIOPEN_CUSTOM_CACHE_DIR=D:\AI\ComfyUI\miopen-cache
set FLASH_ATTENTION_TRITON_AMD_ENABLE=TRUE
echo HIP_PATH = %HIP_PATH%
echo INCLUDE has %INCLUDE:~0,80%...
call venv\Scripts\activate.bat
echo Launching ComfyUI via ZLUDA...
zluda\zluda.exe -- python main.py --use-quad-cross-attention --reserve-vram 0.9 --disable-async-offload --disable-pinned-memory --listen 127.0.0.1 --port 8188
