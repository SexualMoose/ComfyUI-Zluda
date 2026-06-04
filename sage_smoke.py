"""Smoke-test sageattention against torch SDPA.

Shapes chosen to roughly mirror what an SDXL UNet would push through
attention at 1024^2: batch=2 conditional+unconditional, 12 heads,
~4k tokens, head_dim=64.
"""
import time
import torch
import torch.nn.functional as F
from sageattention import sageattn

assert torch.cuda.is_available()
torch.cuda.set_device(0)
dev = torch.device("cuda:0")
dt = torch.float16

B, H, S, D = 2, 12, 4096, 64
print(f"shape: B={B} H={H} S={S} D={D}  ({(B*H*S*D*2)/1024/1024:.1f} MB per tensor in fp16)")

q = torch.randn(B, H, S, D, device=dev, dtype=dt)
k = torch.randn(B, H, S, D, device=dev, dtype=dt)
v = torch.randn(B, H, S, D, device=dev, dtype=dt)

# Warm-up: sage compiles its Triton kernels on first call, can take ~30s.
print("warm-up (compiling triton kernels)...")
t0 = time.time()
_ = sageattn(q, k, v, tensor_layout="HND")
torch.cuda.synchronize()
print(f"  first-call (incl compile): {time.time()-t0:.2f} s")

# Time sageattn
torch.cuda.synchronize()
t0 = time.time()
for _ in range(20):
    out_sage = sageattn(q, k, v, tensor_layout="HND")
torch.cuda.synchronize()
sage_ms = (time.time() - t0) * 1000 / 20

# Time SDPA (torch built-in, uses cuDNN/flash on Ampere)
torch.cuda.synchronize()
t0 = time.time()
for _ in range(20):
    out_sdpa = F.scaled_dot_product_attention(q, k, v)
torch.cuda.synchronize()
sdpa_ms = (time.time() - t0) * 1000 / 20

# Compare outputs
diff = (out_sage.float() - out_sdpa.float()).abs()
print()
print(f"sageattn:  {sage_ms:.2f} ms/iter")
print(f"SDPA:      {sdpa_ms:.2f} ms/iter")
print(f"speedup:   {sdpa_ms / sage_ms:.2f}x")
print()
print(f"output |diff|: mean={diff.mean().item():.5f}  max={diff.max().item():.5f}")
print(f"|sdpa|:        mean={out_sdpa.abs().mean().item():.5f}")
print(f"relative error: {(diff.mean() / out_sdpa.abs().mean()).item() * 100:.3f}%")

# VRAM used during the comparison
free, total = torch.cuda.mem_get_info()
print(f"\nVRAM: {(total-free)/1024/1024:.0f} MB used / {total/1024/1024:.0f} MB total")
