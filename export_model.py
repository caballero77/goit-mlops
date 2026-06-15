"""Export MobileNetV2 from torchvision as a TorchScript model."""
import torch
import torchvision.models as models
from pathlib import Path

OUTPUT_PATH = Path(__file__).parent / "model.pt"


def export():
    model = models.mobilenet_v2(weights=models.MobileNet_V2_Weights.IMAGENET1K_V1)
    model.eval()

    dummy_input = torch.zeros(1, 3, 224, 224)
    scripted = torch.jit.trace(model, dummy_input)
    scripted.save(str(OUTPUT_PATH))
    print(f"Model saved to {OUTPUT_PATH} ({OUTPUT_PATH.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    export()
