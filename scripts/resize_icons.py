#!/usr/bin/env python3
"""
Resize PNG icon packs (e.g. 26Home-Icons) for legacy iOS 9 iPads.
Preserves exact directory structure (Light, Dark, ClearLight, ClearDark, ...)
and exact filenames (bundleID.png, bundleID-large.png, etc.).

Usage:
  python3 scripts/resize_icons.py --input ./SolidGlass --output ./out/SolidGlass --size 152
  python3 scripts/resize_icons.py --input ./SolidGlass --output ./out/SolidGlass --size 152 --output-1x ./out_1x/SolidGlass
"""

import argparse
import os
import sys
from PIL import Image


def resize_tree(input_dir: str, output_dir: str, max_size: int) -> tuple[int, int, int, int]:
    resampling = getattr(Image, "Resampling", Image).LANCZOS
    processed = 0
    skipped = 0
    bytes_before = 0
    bytes_after = 0

    for root, _, files in os.walk(input_dir):
        rel_dir = os.path.relpath(root, input_dir)
        target_dir = output_dir if rel_dir == "." else os.path.join(output_dir, rel_dir)
        os.makedirs(target_dir, exist_ok=True)

        for filename in sorted(files):
            if not filename.lower().endswith(".png"):
                skipped += 1
                continue

            src_path = os.path.join(root, filename)
            dst_path = os.path.join(target_dir, filename)

            try:
                bytes_before += os.path.getsize(src_path)
                with Image.open(src_path) as img:
                    if img.mode != "RGBA":
                        img = img.convert("RGBA")
                    if img.width > max_size or img.height > max_size:
                        img.thumbnail((max_size, max_size), resampling)
                    img.save(dst_path, format="PNG", optimize=True)
                bytes_after += os.path.getsize(dst_path)
                processed += 1
            except Exception as exc:
                print(f"[WARN] Skipping {src_path}: {exc}", file=sys.stderr)
                skipped += 1

    return processed, skipped, bytes_before, bytes_after


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Downscale PNG icon pack for HomeGlass9 (iOS 9 iPads)."
    )
    parser.add_argument("--input", required=True, help="Path to extracted icon pack directory")
    parser.add_argument("--output", required=True, help="Output directory for resized pack")
    parser.add_argument("--size", type=int, default=152, help="Target max pixel size (default: 152 for @2x iPad)")
    parser.add_argument("--output-1x", default=None, help="Optional secondary output directory for 76px (@1x) pack")
    parser.add_argument("--size-1x", type=int, default=76, help="Optional 1x pixel size (default: 76)")
    args = parser.parse_args()

    if not os.path.isdir(args.input):
        print(f"[ERROR] Input directory does not exist: {args.input}", file=sys.stderr)
        return 1

    processed, skipped, before_b, after_b = resize_tree(args.input, args.output, args.size)
    print(
        f"[OK] Resized {processed} PNGs to <= {args.size}px (skipped {skipped}): "
        f"{before_b / 1024:.1f} KB -> {after_b / 1024:.1f} KB -> {args.output}"
    )

    if args.output_1x:
        p1, s1, b1, a1 = resize_tree(args.input, args.output_1x, args.size_1x)
        print(
            f"[OK] Resized {p1} PNGs to <= {args.size_1x}px (skipped {s1}): "
            f"{b1 / 1024:.1f} KB -> {a1 / 1024:.1f} KB -> {args.output_1x}"
        )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
