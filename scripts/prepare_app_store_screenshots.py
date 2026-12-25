#!/usr/bin/env python3
"""Generate App Store Connect compliant RGB PNG screenshots (no alpha):
- iPhone 6.9" Display: 1290 x 2796
- iPad 13" Display: 2048 x 2732
"""

import glob
import os
from pathlib import Path
from PIL import Image


def build_canvas(img: Image.Image, tw: int, th: int) -> Image.Image:
    img = img.convert("RGB")
    sw, sh = img.size
    canvas = Image.new("RGB", (tw, th))

    if tw / th < sw / sh:
        # Taller target (iPhone 6.9"): fill full width, seamlessly extend top & bottom edges
        nw = tw
        nh = int(round(sh * (tw / sw)))
        resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
        top_pad = int((th - nh) * 0.42)
        bot_pad = th - nh - top_pad
        top_row = img.crop((0, 0, sw, 1)).resize((tw, 1), Image.Resampling.BILINEAR)
        bot_row = img.crop((0, sh - 1, sw, sh)).resize((tw, 1), Image.Resampling.BILINEAR)
        if top_pad > 0:
            canvas.paste(top_row.resize((tw, top_pad)), (0, 0))
        canvas.paste(resized, (0, top_pad))
        if bot_pad > 0:
            canvas.paste(bot_row.resize((tw, bot_pad)), (0, top_pad + nh))
    else:
        # Wider target (iPad 13"): seamless vertical background from left edge, centered phone showcase
        left_col = img.crop((0, 0, 1, sh)).resize((1, th), Image.Resampling.BILINEAR)
        canvas.paste(left_col.resize((tw, th)), (0, 0))
        nh = int(th * 0.96)
        nw = int(round(sw * (nh / sh)))
        resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
        x = (tw - nw) // 2
        y = (th - nh) // 2
        canvas.paste(resized, (x, y))

    return canvas


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    src_dir = root / "docs" / "play_store" / "metadata" / "ar" / "phoneScreenshots"
    out_dir = root / "docs" / "app_store" / "screenshots" / "ar"
    out_dir.mkdir(parents=True, exist_ok=True)

    for p in sorted(glob.glob(str(src_dir / "*.png"))):
        base = Path(p).stem
        im = Image.open(p)
        ip = build_canvas(im, 1290, 2796)
        ip.save(out_dir / f"iphone69_{base}.png", "PNG", optimize=True)
        pd = build_canvas(im, 2048, 2732)
        pd.save(out_dir / f"ipad13_{base}.png", "PNG", optimize=True)
        print(f"OK {base}: iPhone {ip.size}, iPad {pd.size}")


if __name__ == "__main__":
    main()
