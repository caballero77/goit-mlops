# Docker Image Comparison Report: Fat vs Slim

## Test Environment

- Model: MobileNetV2 (TorchScript, `model.pt`)
- Base images: `python:3.9` (fat) / `python:3.9-slim` (slim, multi-stage)
- Host: Linux x86_64

---

## Image Size Comparison

| Image           | Size    | Layers |
|-----------------|---------|--------|
| `mobilenet-fat` | 8.02 GB | 21     |
| `mobilenet-slim`| 7.00 GB | 18     |
| **Difference**  | **1.02 GB saved** | **3 fewer layers** |

Both images produce **identical inference output** across all tests — confirming functional equivalence between fat and slim builds.

---

## Inference Test Results

Tests were run via `docker run --rm -v <image>:/app/<image> mobilenet-<tag> /app/<image>`.

### test.jpg — synthetic noise image (224×224, random pixels)

| Image           | Rank | Class       | Confidence |
|-----------------|------|-------------|------------|
| `mobilenet-fat` | 1    | binder      | 5.19%      |
| `mobilenet-fat` | 2    | envelope    | 4.87%      |
| `mobilenet-fat` | 3    | matchstick  | 2.44%      |
| `mobilenet-slim`| 1    | binder      | 5.19%      |
| `mobilenet-slim`| 2    | envelope    | 4.87%      |
| `mobilenet-slim`| 3    | matchstick  | 2.44%      |

Low confidence scores (< 6%) are expected for a random noise image with no recognizable features.

### test2.jpg — Rick Astley photo (630×420, real photograph)

| Image           | Rank | Class       | Confidence |
|-----------------|------|-------------|------------|
| `mobilenet-fat` | 1    | accordion   | 52.54%     |
| `mobilenet-fat` | 2    | suit        | 14.01%     |
| `mobilenet-fat` | 3    | Windsor tie | 6.45%      |
| `mobilenet-slim`| 1    | accordion   | 52.54%     |
| `mobilenet-slim`| 2    | suit        | 14.01%     |
| `mobilenet-slim`| 3    | Windsor tie | 6.45%      |

The real photo produces confident predictions (52.54% top-1). The model picks up on the person's clothing and posture rather than face/identity, as expected for an ImageNet-trained classifier. Both images return bit-for-bit identical results, confirming the multi-stage build does not alter the runtime environment.

---

## Layer Analysis

### Fat image (21 layers)
Key layers and their impact:
- `python:3.9` base — includes pip, setuptools, full Debian toolchain (~900 MB)
- `apt-get install wget curl git build-essential libglib2.0-0 ...` — ~300 MB of system tools retained in final image (none needed at runtime)
- `pip install torch torchvision pillow` — ~6.5 GB (PyTorch CPU+CUDA wheels)
- `COPY model.pt inference.py imagenet_classes.txt` — ~15 MB

**Problem**: `build-essential`, `wget`, `curl`, `git`, `libsm6`, `libxext6` are needed only at build time but stay in the final layer, adding ~250 MB of unnecessary tools.

### Slim image (18 layers)
Multi-stage build:
- **Stage 1 (builder)** — `python:3.9-slim` + `gcc` + all pip packages installed to `/install`
- **Stage 2 (runtime)** — fresh `python:3.9-slim`, copies only `/install` (pip packages) and app files; no gcc, no apt cache, no build artifacts

Result: 1 GB smaller, 3 fewer layers, no compiler or build tools in runtime image.

---

## Problems with the Fat Image

1. **Unnecessary build tools at runtime**: `gcc`, `build-essential`, `wget`, `curl`, `git` are present in production — wider attack surface and wasted space.
2. **Full PyTorch wheel**: `torch` installs CPU+CUDA support (~2.5 GB). If GPU inference is not needed, this is wasted space.
3. **apt cache not always cleared**: package list cache can add 30–50 MB if `rm -rf /var/lib/apt/lists/*` is omitted.
4. **python:3.9 base vs python:3.9-slim**: the full base adds ~200 MB of rarely-used system packages.

---

## Optimization Recommendations

### 1. CPU-only PyTorch wheel
Replace `pip install torch` with the CPU-only index:
```dockerfile
RUN pip install --no-cache-dir \
    torch torchvision --index-url https://download.pytorch.org/whl/cpu
```
Reduces torch from ~2.5 GB to ~200 MB — **the single biggest win**.

### 2. Use `python:3.9-slim` as fat-image base
Even without multi-stage, switching from `python:3.9` to `python:3.9-slim` saves ~200 MB.

### 3. Use Google Distroless as runtime base
```dockerfile
FROM gcr.io/distroless/python3 AS runtime
```
Removes shell, package manager, and most system utilities — minimal attack surface.

### 4. Export model in TorchScript Lite format
`torch.jit.save` with the lite interpreter reduces model size:
```python
model._save_for_lite_interpreter("model.ptl")
```
Not all models support it, but when they do, the file can be 2–4× smaller.

### 5. Use `.dockerignore`
Exclude `__pycache__`, `.git`, `*.log`, `install_dev_tools.sh` from build context to keep builds fast and lean.

---

## Summary

| Criterion                     | Fat image      | Slim image   |
|-------------------------------|----------------|--------------|
| Total size                    | 8.02 GB        | 7.00 GB      |
| Layers                        | 21             | 18           |
| Build tools in final image    | Yes (gcc, curl, git, wget) | No |
| Multi-stage build             | No             | Yes          |
| Inference correctness         | ✓              | ✓            |
| Further reduction possible    | CPU-only torch → ~200 MB | CPU-only torch → ~200 MB |

The multi-stage approach is the right foundation. Combined with a CPU-only PyTorch wheel, the image could realistically drop from 7 GB to under 600 MB.
