"""Compare six small CUDA matrix products with exact CPU reference values."""

import json
import math
import sys


def check(torch):
    if not torch.cuda.is_available():
        raise RuntimeError("A CUDA-enabled PyTorch installation and a visible GPU are required.")
    if not torch.cuda.is_bf16_supported():
        raise RuntimeError("The selected CUDA device does not support BF16.")

    torch.backends.cuda.matmul.allow_tf32 = False
    torch.backends.cuda.matmul.allow_fp16_reduced_precision_reduction = False
    torch.backends.cuda.matmul.allow_bf16_reduced_precision_reduction = False
    generator = torch.Generator().manual_seed(3080)
    cases = []
    for size in (64, 128):
        a, b = [
            torch.randint(-2, 3, (size, size), generator=generator, dtype=torch.int32)
            for _ in range(2)
        ]
        reference = a.double() @ b.double()
        # BF16 represents every integer in [-256, 256] exactly.
        if reference.abs().max().item() > 256:
            raise RuntimeError("Reference exceeds the exact BF16 integer range.")

        for dtype in (torch.float32, torch.float16, torch.bfloat16):
            output = a.to("cuda", dtype) @ b.to("cuda", dtype)
            error = (output.cpu().double() - reference).abs().max().item()
            cases.append({
                "size": size,
                "dtype": str(dtype),
                "max_abs_error": error if math.isfinite(error) else None,
                "passed": error == 0.0,
            })
    return cases


def main():
    try:
        import torch

        cases = check(torch)
    except (ImportError, OSError, RuntimeError) as exc:
        print(f"Cannot complete numerical checks: {exc}", file=sys.stderr)
        return 2

    passed = all(case["passed"] for case in cases)
    print(json.dumps({"cases": cases, "all_passed": passed}, indent=2, allow_nan=False))
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
