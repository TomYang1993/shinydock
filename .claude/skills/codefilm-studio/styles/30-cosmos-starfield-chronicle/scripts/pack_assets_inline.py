#!/usr/bin/env python3
"""
Reusable zero-CORS image packer for grok-cosmos-chronicle-film.
Converts a JSON manifest of {key: filepath} into a single assets_inline.js
(window.GROK_ASSETS = { key: "data:image/jpeg;base64,..." }) so file:// WebGL2
textures never trigger SecurityError: Tainted canvases in headless Chrome CDP.
"""
import argparse, base64, io, json, os
from PIL import Image

def encode_image(path, max_w=1440, quality=82):
    im = Image.open(path).convert("RGB")
    if im.width > max_w:
        nh = int(round(im.height * max_w / im.width))
        im = im.resize((max_w, nh), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, format="JPEG", quality=quality)
    return "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode("ascii")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", required=True, help="JSON file mapping asset keys to image paths")
    ap.add_argument("--out", required=True, help="Output assets_inline.js path")
    ap.add_argument("--max-w", type=int, default=1440)
    ap.add_argument("--quality", type=int, default=82)
    args = ap.parse_args()

    with open(args.manifest, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    packed = {}
    for k, p in manifest.items():
        w_lim = 400 if "avatar" in k.lower() else args.max_w
        packed[k] = encode_image(p, max_w=w_lim, quality=args.quality)

    with open(args.out, "w", encoding="utf-8") as f:
        f.write("window.GROK_ASSETS = " + json.dumps(packed) + ";\n")
    print(f"Wrote {args.out}: {os.path.getsize(args.out)/1024:.1f} KB ({len(packed)} assets)")

if __name__ == "__main__":
    main()
