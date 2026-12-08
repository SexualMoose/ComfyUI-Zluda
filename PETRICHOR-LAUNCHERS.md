# PETRICHOR launchers (local, not upstream)

Which launcher serves which port on PETRICHOR, and how the ROCm environment behind them was built.

| Launcher | Port | Card | Started by | Backend since 8 Dec 2026 | Rollback copy |
|---|---|---|---|---|---|
| `launch-gpu1-8190.bat` | 8190 | RX 6900 XT | tray service `comfyui_gpu1_8190`, through a Forge lease (Jarvis icons) | ROCm 10.2 PyTorch (`venv-rocm10`) | `launch-gpu1-8190-zluda.bat` |
| `launch-gpu0.bat` | 8188 | RX 6900 XT | tray service `comfyui_gpu0` ("6900 XT 16GB (8188)") | ROCm 10.2 PyTorch | `launch-gpu0-zluda.bat` |
| `launch-gpu1-8188.bat` | 8188 | RX 6900 XT | Jarvis "default" mode (`comfyui_gpu1_8188`) | ROCm 10.2 PyTorch | `launch-gpu1-8188-zluda.bat` |
| `launch-gpu2.bat` | 8189 | RTX 3060 | tray service `comfyui_gpu2` | unchanged (`venv-cuda`) | - |

Only one of the two :8188 launchers runs at a time. The `*-hidden.vbs` wrappers call the `.bat` files by name and did not change.

## Why ROCm

Measured 8 Dec 2026 on Jarvis's icon workflow (DreamShaper XL Turbo, 1024 x 1024, 10 steps) on the RX 6900 XT:
ZLUDA 12.34 s per icon, start-up 31.9 s; ROCm 10.2 10.16 s per icon (-18 %), start-up 12.2 s; same images
(mean pixel difference under 1 of 255). Details: `C:\Users\Tyler\petrichor-tests\gpu-boost\sw\REPORT.md`.

## Rollback (seconds, no reinstall)

For the launcher in question, with that instance stopped: rename `X.bat` to `X-rocm10.bat` and `X-zluda.bat` to `X.bat`.
The ZLUDA venv (`venv`), `zluda\` and the HIP 6.2 SDK were not touched.

## How `venv-rocm10` was built (it is git-ignored)

Python 3.11.9 venv, installed offline from verified files only (`--no-index`):
1. AMD stable channel (`https://stable.repo.amd.com/rocm/pytorch/whl-next/` and `/rocm/core/whl-next/`):
   `torch-2.15.0+rocm10.2.0` cp311, `amd_torch_device_gfx1030-2.15.0+rocm10.2.0`, `torchvision-0.29.2+rocm10.2.0`,
   `amd_torchvision_device_gfx1030-0.29.2+rocm10.2.0`, `torchaudio-2.11.1+rocm10.2.0`, `rocm-10.2.0` (sdist),
   `rocm_sdk_core-10.2.0`, `rocm_sdk_libraries-10.2.0`, `rocm_sdk_device_gfx1030-10.2.0`, `rocm_bootstrap-0.3.0`.
   AMD publishes no SHA-256; each file matched AMD's S3 ETag (list with hashes:
   `C:\Users\Tyler\petrichor-tests\gpu-boost\sw\results\SECURITY-CHECKS.md`).
2. `requirements.txt` without torch/torchvision/torchaudio, constrained to the ZLUDA venv's versions
   (`pip freeze` of `venv`), binary wheels only; every file's SHA-256 checked against PyPI.
3. `pip check`: no broken requirements.

Under ROCm 10.2, HIP device 0 is the RX 6900 XT (PCI bus 6); each launcher checks the name before starting and
refuses otherwise. MIOpen kernels are cached in `miopen-cache-rocm10-6900` (shared by the three launchers; the
ZLUDA caches `miopen-cache-gpu0/gpu1` are separate and untouched). `comfy/zluda.py` switches its ZLUDA patches off
by itself when the device name does not end in "[ZLUDA]".

Test-only overrides: `COMFY_PORT`, `COMFY_OUT`, `COMFY_DB` environment variables.
