"""Run inference with a TorchScript MobileNetV2 model and print top-3 predictions."""
import argparse
import sys
from pathlib import Path

import torch
from PIL import Image
from torchvision import transforms

MODEL_PATH = Path(__file__).parent / "model.pt"
LABELS_PATH = Path(__file__).parent / "imagenet_classes.txt"

IMAGENET_MEAN = [0.485, 0.456, 0.406]
IMAGENET_STD = [0.229, 0.224, 0.225]

PREPROCESS = transforms.Compose([
    transforms.Resize(256),
    transforms.CenterCrop(224),
    transforms.ToTensor(),
    transforms.Normalize(mean=IMAGENET_MEAN, std=IMAGENET_STD),
])


def load_labels() -> list[str]:
    if LABELS_PATH.exists():
        return LABELS_PATH.read_text().strip().splitlines()
    # Fallback: download from PyTorch hub
    import urllib.request
    url = "https://raw.githubusercontent.com/pytorch/hub/master/imagenet_classes.txt"
    with urllib.request.urlopen(url) as r:
        labels = r.read().decode().strip().splitlines()
    LABELS_PATH.write_text("\n".join(labels))
    return labels


def predict(image_path: str, top_k: int = 3) -> list[tuple[str, float]]:
    model = torch.jit.load(str(MODEL_PATH), map_location="cpu")
    model.eval()

    img = Image.open(image_path).convert("RGB")
    tensor = PREPROCESS(img).unsqueeze(0)

    with torch.no_grad():
        logits = model(tensor)
        probs = torch.softmax(logits, dim=1)[0]

    top_probs, top_indices = torch.topk(probs, top_k)
    labels = load_labels()
    return [(labels[idx.item()], prob.item()) for idx, prob in zip(top_indices, top_probs)]


def main():
    parser = argparse.ArgumentParser(description="ImageNet inference with TorchScript MobileNetV2")
    parser.add_argument("image", help="Path to input image")
    parser.add_argument("--top", type=int, default=3, help="Number of top predictions (default: 3)")
    args = parser.parse_args()

    if not Path(args.image).exists():
        print(f"Error: image file '{args.image}' not found", file=sys.stderr)
        sys.exit(1)

    if not MODEL_PATH.exists():
        print(f"Error: model file '{MODEL_PATH}' not found. Run export_model.py first.", file=sys.stderr)
        sys.exit(1)

    results = predict(args.image, top_k=args.top)
    print(f"Top-{args.top} predictions for '{args.image}':")
    for rank, (label, prob) in enumerate(results, 1):
        print(f"  {rank}. {label:<40} {prob * 100:.2f}%")


if __name__ == "__main__":
    main()
