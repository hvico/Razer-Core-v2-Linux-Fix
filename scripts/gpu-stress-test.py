#!/usr/bin/env python3
"""GPU stress test — high VRAM allocation + compute load."""
import torch
import time
import sys
import locale

# i18n
_lang = locale.getdefaultlocale()[0] or "en"
_es = _lang.startswith("es")

def t(en, es):
    return es if _es else en

device = torch.device("cuda")
props = torch.cuda.get_device_properties(0)
total_gb = props.total_memory / 1e9

print(f"GPU: {torch.cuda.get_device_name(0)}")
print(f"VRAM total: {total_gb:.1f} GB")

# Target ~85% VRAM usage with float32 tensors (256MB each)
target_gb = total_gb * 0.85
num_tensors = int(target_gb / 0.256)

print(f"\n--- {t('Allocating', 'Asignando')} ~{target_gb:.0f}GB VRAM ---")
tensors = []
for i in range(num_tensors):
    try:
        tensor = torch.randn(8192, 8192, device=device, dtype=torch.float32)
        tensors.append(tensor)
    except torch.OutOfMemoryError:
        break
    if (i + 1) % 20 == 0:
        alloc = torch.cuda.memory_allocated() / 1e9
        print(f"  {alloc:.1f} GB {t('allocated', 'asignados')}...")

allocated = torch.cuda.memory_allocated() / 1e9
print(f"VRAM {t('allocated', 'asignada')}: {allocated:.1f} GB")

# Compute stress: large FP16 matmuls
duration = int(sys.argv[1]) if len(sys.argv) > 1 else 30
print(f"\n--- {t('Running compute stress', 'Ejecutando estres de computo')} "
      f"(16384x16384 matmuls, {duration}s) ---")

try:
    a = torch.randn(16384, 16384, device=device, dtype=torch.float16)
    b = torch.randn(16384, 16384, device=device, dtype=torch.float16)
except torch.OutOfMemoryError:
    a = torch.randn(8192, 8192, device=device, dtype=torch.float16)
    b = torch.randn(8192, 8192, device=device, dtype=torch.float16)

print(f"VRAM {t('in use', 'en uso')}: {torch.cuda.memory_allocated() / 1e9:.1f} GB")

start = time.time()
iters = 0
while time.time() - start < duration:
    c = a @ b
    torch.cuda.synchronize()
    iters += 1
    if iters % 10 == 0:
        print(f"  iter {iters}, {time.time() - start:.1f}s {t('elapsed', 'transcurridos')}")

elapsed = time.time() - start
print(f"\n{t('Done', 'Listo')}: {iters} matmuls {t('in', 'en')} {elapsed:.1f}s "
      f"({iters/elapsed:.1f} iter/s)")
print(f"VRAM {t('peak', 'pico')}: {torch.cuda.max_memory_allocated() / 1e9:.1f} GB")
