#!/usr/bin/env python3
"""Contact sheets: many screenshots in one labelled image, so a whole sequence
(a reload, an inspect, every district of a map) is checked in one look.

    python3 tools/dev/sheet.py out.png a.png b.png c.png ...      # labels = file names
    python3 tools/dev/sheet.py out.png 'shots/*.png' --cols 3 --width 2400
    python3 tools/dev/sheet.py out.png shots/ --crop 0.25,0.4,0.75,1.0   # the same region of each (fractions)

--cols N (default: about square), --width W of the whole sheet in pixels
(default 2400: every tile stays big enough to judge), --crop x0,y0,x1,y1 crops
each image to that fraction of itself first (hands, a sight), --labels a,b,c.
Images keep their aspect; tiles are the size of the first image scaled to fit.
A sheet is for checking a sequence; judge fine detail on a full-size image.
"""
import argparse
import glob
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont


def files(args):
    out = []
    for a in args:
        if os.path.isdir(a):
            out += sorted(glob.glob(os.path.join(a, "*.png")) + glob.glob(os.path.join(a, "*.jpg")))
        elif any(ch in a for ch in "*?["):
            out += sorted(glob.glob(a))
        else:
            out.append(a)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("images", nargs="+")
    ap.add_argument("--cols", type=int, default=0)
    ap.add_argument("--width", type=int, default=2400)
    ap.add_argument("--crop", default="")
    ap.add_argument("--labels", default="")
    a = ap.parse_args()
    paths = [p for p in files(a.images) if os.path.abspath(p) != os.path.abspath(a.out)]
    if not paths:
        sys.exit("sheet: no images")
    ims = []
    for p in paths:
        im = Image.open(p).convert("RGB")
        if a.crop:
            x0, y0, x1, y1 = (float(v) for v in a.crop.split(","))
            im = im.crop((int(im.width * x0), int(im.height * y0), int(im.width * x1), int(im.height * y1)))
        ims.append(im)
    labels = a.labels.split(",") if a.labels else [os.path.splitext(os.path.basename(p))[0] for p in paths]
    cols = a.cols or max(1, math.ceil(math.sqrt(len(ims))))
    rows = math.ceil(len(ims) / cols)
    tw = a.width // cols
    th = int(tw * ims[0].height / ims[0].width)
    sheet = Image.new("RGB", (tw * cols, th * rows), (24, 20, 32))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", max(14, tw // 28))
    except OSError:
        font = ImageFont.load_default()
    for i, im in enumerate(ims):
        x, y = (i % cols) * tw, (i // cols) * th
        fit = im.copy()
        fit.thumbnail((tw, th), Image.LANCZOS)
        sheet.paste(fit, (x + (tw - fit.width) // 2, y + (th - fit.height) // 2))
        label = labels[i] if i < len(labels) else ""
        if label:
            box = draw.textbbox((0, 0), label, font=font)
            draw.rectangle((x, y, x + box[2] - box[0] + 12, y + box[3] - box[1] + 10), fill=(0, 0, 0))
            draw.text((x + 6, y + 4), label, fill=(255, 220, 90), font=font)
    sheet.save(a.out)
    print(f"sheet: {len(ims)} images, {cols}x{rows}, {sheet.width}x{sheet.height} -> {a.out}")


if __name__ == "__main__":
    main()
