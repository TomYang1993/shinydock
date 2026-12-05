#!/usr/bin/env python3
"""
Utility for Apple Commercial Launch Film pipeline:
  1. Extracts Renoise/studio MP4 clips into deterministic JPEG frame sequences (c1/, c2/, c3/)
  2. Samples exact top/bottom edge studio-white hex codes for zero-seam compositing
  3. Builds visual QA contact sheets (stills_qa.png, videos_qa.png, or any 4x4 frame folder sheet)
"""
import argparse
import glob
import os
import shutil
import subprocess
import numpy as np
from PIL import Image, ImageDraw


def sample_edge_hex(img_path):
    im = np.array(Image.open(img_path).convert("RGB"))
    top = im[:20, :, :].mean(axis=(0, 1))
    bot = im[-20:, :, :].mean(axis=(0, 1))
    th = f"#{int(top[0]):02x}{int(top[1]):02x}{int(top[2]):02x}"
    bh = f"#{int(bot[0]):02x}{int(bot[1]):02x}{int(bot[2]):02x}"
    return th, bh, im.shape[1], im.shape[0]


def prep_assets(assets_dir, clips, stills):
    ffmpeg = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"

    if stills:
        tw, th, pad = 640, 360, 12
        cols = 2
        rows = (len(stills) + 1) // 2
        sheet = Image.new("RGB", (cols * (tw + pad) + pad, rows * (th + pad) + pad), (20, 20, 22))
        draw = ImageDraw.Draw(sheet)
        print("=== STILLS EDGE-COLOR SAMPLING ===")
        for idx, fn in enumerate(stills):
            p = os.path.join(assets_dir, fn)
            top_h, bot_h, w, h = sample_edge_hex(p)
            print(f"  {fn:30s} {w}x{h}  top={top_h}  bot={bot_h}")
            im = Image.open(p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
            c, r = idx % cols, idx // cols
            x, y = pad + c * (tw + pad), pad + r * (th + pad)
            sheet.paste(im, (x, y))
            draw.rectangle([x + 8, y + 8, x + 280, y + 30], fill=(10, 10, 12))
            draw.text((x + 14, y + 13), f"{fn} ({top_h})", fill=(255, 255, 255))
        out_p = os.path.join(assets_dir, "stills_qa.png")
        sheet.save(out_p)
        print(f"Saved {out_p}")

    if clips:
        print("=== EXTRACTING VIDEO CLIPS ===")
        tw, th, pad = 320, 180, 10
        sheet = Image.new("RGB", (6 * (tw + pad) + pad, len(clips) * (th + pad) + pad), (20, 20, 22))
        draw = ImageDraw.Draw(sheet)
        for idx, fn in enumerate(clips):
            sub = os.path.join(assets_dir, f"c{idx + 1}")
            if os.path.exists(sub):
                shutil.rmtree(sub)
            os.makedirs(sub, exist_ok=True)
            src = os.path.join(assets_dir, fn)
            subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", src, "-q:v", "2", os.path.join(sub, "f%03d.jpg")], check=True)
            frames = sorted(glob.glob(os.path.join(sub, "f*.jpg")))
            n = len(frames)
            top_h, bot_h, w, h = sample_edge_hex(frames[min(9, n - 1)])
            print(f"  c{idx + 1} ({fn}): {n} frames ({w}x{h})  top={top_h}  bot={bot_h}")
            picks = np.linspace(0, n - 1, 6).astype(int)
            for c_i, fi in enumerate(picks):
                im = Image.open(frames[fi]).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
                x, y = pad + c_i * (tw + pad), pad + idx * (th + pad)
                sheet.paste(im, (x, y))
                draw.rectangle([x + 4, y + 4, x + 170, y + 22], fill=(10, 10, 12))
                draw.text((x + 8, y + 7), f"c{idx + 1} f{fi + 1:03d}/{n}", fill=(255, 255, 255))
        out_v = os.path.join(assets_dir, "videos_qa.png")
        sheet.save(out_v)
        print(f"Saved {out_v}")


def make_sheet(frame_dir, out_path, fps=60.0):
    files = sorted(glob.glob(os.path.join(frame_dir, "frame_*.*")))
    if not files:
        raise SystemExit(f"No frame_* files found in {frame_dir}")
    n = len(files)
    cols = 4 if n >= 8 else (2 if n >= 2 else 1)
    rows = (n + cols - 1) // cols
    tw, th, pad = 480, 270, 12
    sheet = Image.new("RGB", (cols * (tw + pad) + pad, rows * (th + pad) + pad), (20, 20, 22))
    draw = ImageDraw.Draw(sheet)
    for idx, p in enumerate(files):
        base = os.path.basename(p)
        num = int("".join(ch for ch in base if ch.isdigit()) or "0")
        im = Image.open(p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        c, r = idx % cols, idx // cols
        x, y = pad + c * (tw + pad), pad + r * (th + pad)
        sheet.paste(im, (x, y))
        draw.rectangle([x + 6, y + 6, x + 140, y + 26], fill=(10, 10, 12))
        draw.text((x + 12, y + 10), f"f{num:04d} ({num / fps:.2f}s)", fill=(255, 255, 255))
    sheet.save(out_path)
    print(f"Saved QA sheet ({n} frames, {cols}x{rows}) -> {out_path}")


def main():
    ap = argparse.ArgumentParser(description="Extract Renoise footage, sample studio white hex, and build QA contact sheets.")
    ap.add_argument("--assets", help="Assets directory containing downloaded stills & clips")
    ap.add_argument("--clips", default="", help="Comma-separated MP4 filenames inside --assets")
    ap.add_argument("--stills", default="", help="Comma-separated PNG/JPG filenames inside --assets")
    ap.add_argument("--sheet", help="Directory of captured frame_XXXX.png/jpg files to assemble into a QA sheet")
    ap.add_argument("--out", help="Output PNG path when using --sheet")
    ap.add_argument("--fps", type=float, default=60.0)
    args = ap.parse_args()

    if args.assets:
        clips = [x.strip() for x in args.clips.split(",") if x.strip()]
        stills = [x.strip() for x in args.stills.split(",") if x.strip()]
        prep_assets(args.assets, clips, stills)
    if args.sheet:
        if not args.out:
            raise SystemExit("--out is required with --sheet")
        make_sheet(args.sheet, args.out, args.fps)


if __name__ == "__main__":
    main()
