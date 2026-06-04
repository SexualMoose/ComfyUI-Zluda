@echo off
rem ==========================================================================
rem ComfyUI bound to GPU 2 -- NVIDIA RTX 3060 12GB
rem Listens on port 8189, completely separate venv from the AMD launchers.
rem ==========================================================================
rem
rem WHY A SEPARATE VENV
rem   launch-gpu0.bat / launch-gpu1.bat run inside D:\AI\ComfyUI\venv, which
rem   has the ZLUDA-flavoured PyTorch wheels (AMD ROCm pretending to be CUDA).
rem   Those wheels will not see an actual NVIDIA card. The 3060 needs the
rem   official CUDA wheels of torch, so it gets its own venv at venv-cuda.
rem
rem FIRST-TIME SETUP (one shot, do this BEFORE the first run)
rem
rem   cd /d D:\AI\ComfyUI
rem   "C:\Users\Tyler\AppData\Local\Programs\Python\Python311\python.exe" -m venv venv-cuda
rem   venv-cuda\Scripts\activate
rem   python -m pip install --upgrade pip
rem   rem -- Install CUDA build of PyTorch first so the requirements.txt
rem   rem    doesn't drag in a stub torch from PyPI:
rem   pip install torch torchvision --index-url https://download.pytorch.org/whl/cu121
rem   pip install -r requirements.txt
rem   rem -- Optional but recommended on Ampere/Ada:
rem   pip install xformers --index-url https://download.pytorch.org/whl/cu121
rem
rem   Verify CUDA is wired up:
rem   python -c "import torch; print(torch.cuda.is_available(), torch.cuda.get_device_name(0))"
rem   -> should print:  True NVIDIA GeForce RTX 3060
rem
rem   Optional: sageattention (2x faster attention, lower VRAM for video gen)
rem
rem   Install pip-distributed CUDA 12 dev components (headers + nvcc + nvrtc)
rem   so Triton can JIT its kernels without the system CUDA 12 toolkit:
rem   pip install nvidia-cuda-runtime-cu12 nvidia-cuda-nvrtc-cu12 nvidia-cuda-nvcc-cu12
rem
rem   Then install prebuilt triton-windows + sageattention wheels matching
rem   torch 2.5.1 + cu121 + py3.11 + win_amd64. URLs in D:\AI\ComfyUI\wheels\
rem   on this machine; sources:
rem     https://github.com/woct0rdho/triton-windows/releases  (v3.1.0-windows.post9, triton-3.1.0-cp311)
rem     https://github.com/woct0rdho/SageAttention/releases   (v2.1.1-windows, cu124torch2.5.1-cp311)
rem   pip install <triton wheel> <sageattention wheel>
rem
rem   The CUDA_PATH below makes Triton find the pip-installed CUDA 12
rem   headers instead of the system v11.8 install.
rem
rem CUDA DEVICE ORDERING
rem   CUDA_VISIBLE_DEVICES=0 picks the first CUDA-visible card. Since the
rem   3060 is the only NVIDIA GPU in the system, it is always device 0 to
rem   CUDA. (HIP_VISIBLE_DEVICES is ignored here -- it's an AMD-only var.)
rem
rem CHECKPOINT / OUTPUT ISOLATION
rem   This instance writes to D:\AI\ComfyUI\output\gpu2 and uses its own
rem   user DB at user\comfyui_gpu2.db so the per-instance browser history
rem   and queue state don't fight the AMD instances.
rem
rem ==========================================================================

cd /d "%~dp0"

set CUDA_VISIBLE_DEVICES=0

rem sageattention + triton-windows need CUDA 12+ headers / lib / nvcc at
rem runtime to JIT-compile kernels. The system CUDA toolkit at
rem C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v11.8 is the wrong
rem version (Triton needs CUtensorMap symbols added in CUDA 12.0). We
rem installed the pip-distributed nvidia-cuda-{runtime,nvrtc,nvcc}-cu12
rem packages into venv-cuda; pointing CUDA_PATH at the cuda_runtime
rem package makes Triton find the right headers and cuda.lib without
rem touching the system 11.8 install used by other tools.
set "CUDA_PATH=%~dp0venv-cuda\Lib\site-packages\nvidia\cuda_runtime"
set "CUDA_HOME=%CUDA_PATH%"

rem 12 GB on the 3060 is tight for SDXL / Flux; reserve a small VRAM headroom
rem so allocator spikes don't OOM. Bump up if you regularly hit OOMs.
rem ComfyUI's allocator-config knob (NVIDIA-side it's CUDA, AMD-side it's HIP
rem but the var name is identical). Same shape used by the AMD launchers.
set PYTORCH_CUDA_ALLOC_CONF=garbage_collection_threshold:0.9,max_split_size_mb:512

rem Per-process temp dir so kernel-compile / autotune scratch never collides
rem with the AMD instances.
set "TMP=D:\AI\ComfyUI\tmp-gpu2"
set "TEMP=D:\AI\ComfyUI\tmp-gpu2"
if not exist "%TMP%" mkdir "%TMP%"
if not exist "D:\AI\ComfyUI\output\gpu2" mkdir "D:\AI\ComfyUI\output\gpu2"

echo === GPU2 instance (NVIDIA RTX 3060 12GB) ===
echo CUDA_VISIBLE_DEVICES = %CUDA_VISIBLE_DEVICES%
echo Port = 8189

if not exist "venv-cuda\Scripts\pythonw.exe" (
    echo.
    echo [ERROR] venv-cuda not found at D:\AI\ComfyUI\venv-cuda
    echo         Run the FIRST-TIME SETUP block at the top of this file.
    echo.
    pause
    exit /b 1
)

rem ==========================================================================
rem BACKGROUND LAUNCH
rem ==========================================================================
rem ComfyUI runs as a detached pythonw.exe (GUI-subsystem, no console). The
rem PowerShell Start-Process below gives us three things in one call:
rem
rem   1. True detachment from the parent cmd. pythonw has no console so
rem      closing the launching window can't deliver CTRL_CLOSE_EVENT to it.
rem      -WindowStyle Hidden plus Start-Process's process isolation means
rem      the python process keeps running for its natural lifetime.
rem
rem   2. stdout / stderr redirected to log files we can inspect when
rem      something goes wrong. Files are *overwritten* each launch (one
rem      run's worth of logs, bounded size).
rem
rem   3. The .bat returns immediately so the tray's launching cmd window
rem      auto-closes -- no orphan window to manage. The tray's
rem      show_console flag is set to False for this entry so no cmd
rem      window ever appears in the first place.
rem
rem Stop ComfyUI via the tray menu's "Stop (graceful)" or "Kill (force)".
rem Both walk the listener-on-port-8189 chain to find pythonw.
rem
rem Tail the log while ComfyUI is running:
rem   powershell -c "Get-Content '%~dp0comfyui-gpu2.log' -Wait -Tail 20"
rem
rem -- Native CUDA path. No ZLUDA wrapper, no --use-quad-cross-attention
rem (3060 has SDPA via cuDNN), no --disable-pinned-memory (pinned memory
rem speeds up CPU->GPU on NVIDIA), no --disable-async-offload. Same
rem --reserve-vram floor as the AMD launchers.
rem
rem -- --use-sage-attention routes ComfyUI's main attention path through
rem sageattention's INT8 QK kernel: ~2x faster than SDPA on this 3060,
rem ~1% relative error (visually imperceptible for diffusion). Custom
rem nodes that explicitly use sageattn (WanVideoWrapper, kijai nodes)
rem pick it up regardless of this flag. Drop the flag if sage ever
rem misbehaves on a specific workflow -- ComfyUI falls back to SDPA.
rem ==========================================================================

set "GPU2_LOG=%~dp0comfyui-gpu2.log"
set "GPU2_LOGERR=%~dp0comfyui-gpu2-err.log"

echo Launching pythonw in background. Log: %GPU2_LOG%

powershell -NoProfile -Command "Start-Process -FilePath '%~dp0venv-cuda\Scripts\pythonw.exe' -ArgumentList 'main.py','--use-sage-attention','--reserve-vram','0.3','--listen','127.0.0.1','--port','8189','--output-directory','%~dp0output\gpu2','--database-url','sqlite:///D:/AI/ComfyUI/user/comfyui_gpu2.db' -WorkingDirectory '%~dp0' -RedirectStandardOutput '%GPU2_LOG%' -RedirectStandardError '%GPU2_LOGERR%' -WindowStyle Hidden"

echo ComfyUI launched. ~45s for first-run Hunyuan3D + rembg warm-up.
echo Bar 3 turns green when port 8189 is listening.
