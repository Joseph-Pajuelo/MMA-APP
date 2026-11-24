import argparse
import os
from pathlib import Path
from PIL import Image


def trim_alpha_bbox(img: Image.Image, pad: int = 6) -> Image.Image:
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    alpha = img.getchannel("A")
    # Threshold faint halo alpha <= 10 to zero before finding bbox
    mask = alpha.point(lambda a: 255 if a > 10 else 0)
    bbox = mask.getbbox()
    if not bbox:
        return img
    left = max(0, bbox[0] - pad)
    top = max(0, bbox[1] - pad)
    right = min(img.width, bbox[2] + pad)
    bottom = min(img.height, bbox[3] + pad)
    return img.crop((left, top, right, bottom))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--src", required=True)
    parser.add_argument("--dst", required=True)
    parser.add_argument("--max-height", type=int, default=380)
    parser.add_argument("--quality", type=int, default=82)
    args = parser.parse_args()

    src_dir = Path(args.src)
    dst_dir = Path(args.dst)
    dst_dir.mkdir(parents=True, exist_ok=True)

    processed = 0
    total_bytes = 0
    errors = 0

    for entry in sorted(src_dir.iterdir()):
        if not entry.is_file():
            continue
        stem = entry.stem
        out_path = dst_dir / f"{stem}.webp"
        try:
            with Image.open(entry) as raw:
                if raw.mode in ("RGBA", "LA", "PA") or (raw.mode == "P" and "transparency" in raw.info):
                    img = trim_alpha_bbox(raw.convert("RGBA"), pad=6)
                else:
                    img = raw.convert("RGB")

                w, h = img.size
                if h > args.max_height and h > 0:
                    new_w = max(1, round(w * (args.max_height / h)))
                    img = img.resize((new_w, args.max_height), Image.Resampling.LANCZOS)
                elif w > args.max_height and w > 0:
                    new_h = max(1, round(h * (args.max_height / w)))
                    img = img.resize((args.max_height, new_h), Image.Resampling.LANCZOS)

                img.save(out_path, format="WEBP", quality=args.quality, method=4)
                total_bytes += out_path.stat().st_size
                processed += 1
        except Exception as exc:
            print(f"! Failed optimizing {entry.name}: {exc}")
            errors += 1

    print(
        f"Optimized {processed} images -> {dst_dir} "
        f"({total_bytes / (1024 * 1024):.2f} MB total, {errors} errors)"
    )


if __name__ == "__main__":
    main()
