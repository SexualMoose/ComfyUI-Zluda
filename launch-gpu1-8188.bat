@echo off
rem ComfyUI on the RX 6900 XT, port 8188 (Jarvis's "default" mode image generation).
rem Since 8 Dec 2026 (Tyler's choice) it runs on AMD's ROCm 10.2 PyTorch (TheRock stable channel, venv-rocm10)
rem instead of ZLUDA: 10.2 s per 1024x1024 icon vs 12.3 s, start-up 12 s vs 32 s, same images.
rem ROLLBACK: launch-gpu1-8188-zluda.bat is the previous ZLUDA launcher; rename it back to this name.
rem HIP device 0 = RX 6900 XT under ROCm 10.2; the check below refuses to start if that ever changes.
rem COMFY_PORT / COMFY_OUT / COMFY_DB override port, output folder and database (tests only).
cd /d "%~dp0"
if "%COMFY_PORT%"=="" set COMFY_PORT=8188
if "%COMFY_OUT%"=="" set "COMFY_OUT=D:\AI\ComfyUI\output\gpu1-8188"
if "%COMFY_DB%"=="" set "COMFY_DB=sqlite:///D:/AI/ComfyUI/user/comfyui_gpu1_8188.db"
set HIP_VISIBLE_DEVICES=0
set MIOPEN_FIND_MODE=3
set MIOPEN_LOG_LEVEL=1
set MIOPEN_USER_DB_PATH=D:\AI\ComfyUI\miopen-cache-rocm10-6900
set MIOPEN_CUSTOM_CACHE_DIR=D:\AI\ComfyUI\miopen-cache-rocm10-6900
set "TMP=D:\AI\ComfyUI\tmp-gpu1-8188"
set "TEMP=D:\AI\ComfyUI\tmp-gpu1-8188"
if not exist "%MIOPEN_USER_DB_PATH%" mkdir "%MIOPEN_USER_DB_PATH%"
if not exist "%TMP%" mkdir "%TMP%"
set PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True,garbage_collection_threshold:0.9
echo === 6900 XT ComfyUI on ROCm 10.2, port %COMFY_PORT% ===
venv-rocm10\Scripts\python.exe -c "import sys,torch; n=torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'none'; print('HIP device 0:', n); sys.exit(0 if '6900' in n else 3)"
if errorlevel 1 (
  echo HIP device 0 is not the RX 6900 XT: not starting. Use launch-gpu1-8188-zluda.bat or fix the device order.
  exit /b 3
)
venv-rocm10\Scripts\python.exe main.py --use-quad-cross-attention --reserve-vram 0.3 --listen 127.0.0.1 --port %COMFY_PORT% --output-directory "%COMFY_OUT%" --database-url %COMFY_DB%
