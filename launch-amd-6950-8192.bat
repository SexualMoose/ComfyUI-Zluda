@echo off
rem ComfyUI worker on the RX 6950 XT, port 8192: the second card of the image-generation service
rem (D:\AI\system-monitor\imagegen). The service starts it only after Forge lends it the 6950 (a card
rem lease bound to this port: work mode, the card idle, power headroom), and stops it after 15 idle minutes
rem or when Forge takes the card back (Tyler switching to a game mode). Nothing else should start it; it is
rem never an autostart.
rem The 6950 XT drives every monitor and is the gaming card.
rem ROCm 10.2 PyTorch (venv-rocm10, the same venv as the 6900 XT launchers). HIP device 1 = RX 6950 XT;
rem HIP_VISIBLE_DEVICES=1 makes it the only device this process sees (device 0 inside it), and the check
rem below refuses to start if that device is not the 6950.
rem Own MIOpen cache, temp folder (ComfyUI empties its temp folder at start-up), output folder and database,
rem so it never touches the other ComfyUI copies' files. The input folder is the shared default.
rem COMFY_ROOT / COMFY_PORT / COMFY_OUT / COMFY_DB / COMFY_TEMP override the tree, port, output folder,
rem database and temp folder (tests only).
if "%COMFY_ROOT%"=="" set "COMFY_ROOT=%~dp0"
cd /d "%COMFY_ROOT%"
if "%COMFY_PORT%"=="" set COMFY_PORT=8192
if "%COMFY_OUT%"=="" set "COMFY_OUT=D:\AI\ComfyUI\output\imagegen\rx6950"
if "%COMFY_DB%"=="" set "COMFY_DB=sqlite:///D:/AI/ComfyUI/user/comfyui_imagegen_6950.db"
if "%COMFY_TEMP%"=="" set "COMFY_TEMP=D:\AI\ComfyUI\temp-imagegen-6950"
set HIP_VISIBLE_DEVICES=1
set MIOPEN_FIND_MODE=3
set MIOPEN_LOG_LEVEL=1
set MIOPEN_USER_DB_PATH=D:\AI\ComfyUI\miopen-cache-rocm10-6950
set MIOPEN_CUSTOM_CACHE_DIR=D:\AI\ComfyUI\miopen-cache-rocm10-6950
set "TMP=D:\AI\ComfyUI\tmp-6950"
set "TEMP=D:\AI\ComfyUI\tmp-6950"
if not exist "%MIOPEN_USER_DB_PATH%" mkdir "%MIOPEN_USER_DB_PATH%"
if not exist "%TMP%" mkdir "%TMP%"
if not exist "%COMFY_OUT%" mkdir "%COMFY_OUT%"
if not exist "%COMFY_TEMP%" mkdir "%COMFY_TEMP%"
set PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True,garbage_collection_threshold:0.9
echo === 6950 XT ComfyUI worker on ROCm 10.2, port %COMFY_PORT% ===
venv-rocm10\Scripts\python.exe -c "import sys,torch; n=torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'none'; print('HIP device (visible 1):', n); sys.exit(0 if '6950' in n else 3)"
if errorlevel 1 (
  echo HIP device 1 is not the RX 6950 XT: not starting. Fix the device order before using this launcher.
  exit /b 3
)
venv-rocm10\Scripts\python.exe main.py --use-quad-cross-attention --reserve-vram 0.3 --listen 127.0.0.1 --port %COMFY_PORT% --output-directory "%COMFY_OUT%" --temp-directory "%COMFY_TEMP%" --database-url %COMFY_DB%
