#!/usr/bin/env python3
"""Run a small PyTorch CUDA training step on one visible device."""

import argparse
import sys


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--device", type=int, default=0, help="CUDA device index among visible GPUs")
    args = parser.parse_args()
    if args.device < 0:
        parser.error("--device must be non-negative")

    try:
        import torch
        import torchvision
    except Exception as error:
        print(f"FAIL: PyTorch/torchvision import failed ({type(error).__name__}).", file=sys.stderr)
        return 1

    print(f"PyTorch {torch.__version__}, torchvision {torchvision.__version__}, CUDA {torch.version.cuda}")
    try:
        if not torch.cuda.is_available():
            print("FAIL: CUDA unavailable.", file=sys.stderr)
            return 1
        if args.device >= torch.cuda.device_count():
            print("FAIL: CUDA device index is outside the visible range.", file=sys.stderr)
            return 1

        device = torch.device("cuda", args.device)
        print(f"Device {args.device}: {torch.cuda.get_device_name(device)}", flush=True)
        torch.manual_seed(0)
        model = torch.nn.Conv2d(3, 32, 3, padding=1).to(device)
        optimizer = torch.optim.AdamW(model.parameters())
        inputs = torch.randn(2, 3, 128, 128, device=device)
        initial_weight = model.weight.detach().clone()
        for step in range(5):
            optimizer.zero_grad()
            loss = model(inputs).square().mean()
            if not torch.isfinite(loss).item():
                print("FAIL: Non-finite training loss.", file=sys.stderr)
                return 1
            loss.backward()
            optimizer.step()
            print(f"Step {step + 1}: {loss.item():.6f}", flush=True)

        torch.cuda.synchronize(device)
        weight = model.weight.detach()
        if not torch.isfinite(weight).all().item() or torch.equal(initial_weight, weight):
            print("FAIL: Parameters did not receive a finite update.", file=sys.stderr)
            return 1
        peak_mib = torch.cuda.max_memory_allocated(device) / 2**20
    except Exception as error:
        print(f"FAIL: CUDA training step failed ({type(error).__name__}).", file=sys.stderr)
        return 1

    print(f"GPU_SMOKE_PASS (GPU {args.device}, peak PyTorch allocation {peak_mib:.1f} MiB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
