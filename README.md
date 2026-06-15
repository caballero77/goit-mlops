# Lesson 3: ML Model Containerization

MobileNetV2 TorchScript inference service packaged as optimized Docker images.

## Files

```
lesson-3/
├── export_model.py       # Download and export MobileNetV2 as TorchScript
├── inference.py          # Run top-3 ImageNet inference on an image
├── model.pt              # Exported TorchScript model (generated)
├── imagenet_classes.txt  # ImageNet class labels
├── Dockerfile.fat        # Fat image (python:3.9, all deps)
├── Dockerfile.slim       # Slim image (multi-stage build)
├── install_dev_tools.sh  # Idempotent environment setup script
├── test.jpg              # Sample image for testing
└── report.md             # Image comparison and analysis
```

## Quick Start

### 1. Export the model (run once)

```bash
pip install torch torchvision pillow
python export_model.py
# → model.pt (~14 MB)
```

### 2. Run inference locally

```bash
python inference.py test.jpg
# Top-3 predictions for 'test.jpg':
#   1. <class>  XX.XX%
#   2. <class>  XX.XX%
#   3. <class>  XX.XX%
```

### 3. Build Docker images

```bash
# Fat image (~8 GB)
docker build -f Dockerfile.fat -t mobilenet-fat .

# Slim image (~7 GB, multi-stage)
docker build -f Dockerfile.slim -t mobilenet-slim .
```

### 4. Run inference in Docker

```bash
# Using fat image
docker run --rm -v $(pwd)/test.jpg:/app/test.jpg mobilenet-fat /app/test.jpg

# Using slim image
docker run --rm -v $(pwd)/test.jpg:/app/test.jpg mobilenet-slim /app/test.jpg
```

Pass any JPEG/PNG image by replacing `test.jpg` with your file path.

## Environment Setup

Run the idempotent setup script to install all system dependencies:

```bash
chmod +x install_dev_tools.sh
./install_dev_tools.sh
# Logs written to install.log
```

## Notes

- The fat image installs build tools (`gcc`, `curl`, `git`) that are not needed at runtime.
- The slim image uses a multi-stage build: build tools stay in the builder stage only.
- See `report.md` for a detailed size and layer comparison, and optimization recommendations.
