#!/usr/bin/env python3
"""
Prepares real GitHub repository media for deterministic 30fps HTML showcase films:
  1. Converts every .gif into a deterministic horizontal PNG sprite strip (*_strip.png)
     and a crisp static thumbnail (*_thumb.png), printing exact frame count & tile size.
  2. Extracts a hero thumbnail from any .mp4 demo clip (if present).
  3. Builds an _assets_sheet.png overview or a QA contact sheet from captured frames.
"""
import argparse
import glob
import os
import shutil
import subprocess
from PIL import Image, ImageDraw, ImageSequence


def gif_to_strip(gif_path, max_frames=18, tile_max=240):
    im = Image.open(gif_path)
    frames = []
    for fr in ImageSequence.Iterator(im):
        rgba = fr.convert("RGBA")
        # Composite onto clean warm paper white so transparent stickers look crisp
        bg = Image.new("RGBA", rgba.size, (245, 243, 237, 255))
        bg.paste(rgba, (0, 0), rgba)
        frames.append(bg.convert("RGB"))

    if not frames:
        return None

    # Uniformly subsample if GIF exceeds max_frames
    if len(frames) > max_frames:
        idxs = [int(round(i * (len(frames) - 1) / (max_frames - 1))) for i in range(max_frames)]
        frames = [frames[i] for i in idxs]

    ow, oh = frames[0].size
    scale = min(tile_max / max(ow, oh), 1.0)
    tw = max(16, int(round(ow * scale / 2)) * 2)
    th = max(16, int(round(oh * scale / 2)) * 2)

    resized = [f.resize((tw, th), Image.Resampling.LANCZOS) for f in frames]
    strip = Image.new("RGB", (tw * len(resized), th))
    for i, rf in enumerate(resized):
        strip.paste(rf, (i * tw, 0))

    stem = os.path.splitext(gif_path)[0]
    strip_path = f"{stem}_strip.png"
    thumb_path = f"{stem}_thumb.png"
    strip.save(strip_path, optimize=True)
    resized[len(resized) // 3].save(thumb_path, optimize=True)
    return {
        "name": os.path.basename(gif_path),
        "strip": os.path.basename(strip_path),
        "thumb": os.path.basename(thumb_path),
        "frames": len(resized),
        "w": tw,
        "h": th,
        "aspect": f"{tw}:{th}",
    }


def prep_dir(assets_dir, max_frames=18, tile_max=240):
    gifs = sorted(glob.glob(os.path.join(assets_dir, "*.gif")))
    mp4s = sorted(glob.glob(os.path.join(assets_dir, "*.mp4")))
    ffmpeg = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"

    thumbs = []
    if gifs:
        print("=== GIF SPRITE STRIPS (use exact frames & WxH in setSprite!) ===")
        for g in gifs:
            info = gif_to_strip(g, max_frames=max_frames, tile_max=tile_max)
            if info:
                print(f"  {info['strip']:34s}  frames={info['frames']:2d}  tile={info['w']}x{info['h']}")
                thumbs.append((os.path.join(assets_dir, info["thumb"]), f"{info['name']} ({info['frames']}f {info['w']}x{info['h']})"))

    if mp4s:
        print("=== MP4 DEMO STILLS ===")
        for m in mp4s:
            stem = os.path.splitext(m)[0]
            out_thumb = f"{stem}_thumb.png"
            subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-ss", "1.0", "-i", m, "-vframes", "1", out_thumb], check=False)
            if os.path.exists(out_thumb):
                im = Image.open(out_thumb)
                print(f"  {os.path.basename(out_thumb):34s}  size={im.size[0]}x{im.size[1]}")
                thumbs.append((out_thumb, os.path.basename(m)))

    # Also include existing non-strip, non-thumb PNG/JPG previews
    for ext in ("*.png", "*.jpg", "*.jpeg"):
        for p in sorted(glob.glob(os.path.join(assets_dir, ext))):
            bn = os.path.basename(p)
            if bn.startswith("_") or bn.endswith("_strip.png") or bn.endswith("_thumb.png"):
                continue
            im = Image.open(p)
            thumbs.append((p, f"{bn} ({im.size[0]}x{im.size[1]})"))

    if thumbs:
        cols = min(4, max(1, len(thumbs)))
        rows = (len(thumbs) + cols - 1) // cols
        tw, th, pad = 320, 240, 12
        sheet = Image.new("RGB", (cols * (tw + pad) + pad, rows * (th + pad) + pad), (24, 24, 26))
        draw = ImageDraw.Draw(sheet)
        for idx, (tp, lbl) in enumerate(thumbs):
            im = Image.open(tp).convert("RGB")
            im.thumbnail((tw, th), Image.Resampling.LANCZOS)
            c, r = idx % cols, idx // cols
            x, y = pad + c * (tw + pad), pad + r * (th + pad)
            ox = x + (tw - im.size[0]) // 2
            oy = y + (th - im.size[1]) // 2
            sheet.paste(im, (ox, oy))
            draw.rectangle([x + 4, y + 4, x + tw - 4, y + 24], fill=(12, 12, 15))
            draw.text((x + 8, y + 8), lbl[:38], fill=(255, 255, 255))
        out_p = os.path.join(assets_dir, "_assets_sheet.png")
        sheet.save(out_p)
        print(f"Saved asset overview -> {out_p}")


def make_sheet(frame_dir, out_path, cols=4, fps=30.0):
    files = sorted(glob.glob(os.path.join(frame_dir, "frame_*.*")))
    if not files:
        raise SystemExit(f"No frame_* files in {frame_dir}")
    n = len(files)
    cols = min(cols, n)
    rows = (n + cols - 1) // cols
    sample = Image.open(files[0])
    aspect = sample.size[0] / max(1, sample.size[1])
    tw = 480 if cols >= 3 else 540
    th = int(round(tw / aspect))
    pad = 12
    sheet = Image.new("RGB", (cols * (tw + pad) + pad, rows * (th + pad) + pad), (24, 24, 26))
    draw = ImageDraw.Draw(sheet)
    for idx, p in enumerate(files):
        bn = os.path.basename(p)
        num = int("".join(ch for ch in bn if ch.isdigit()) or "0")
        im = Image.open(p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        c, r = idx % cols, idx // cols
        x, y = pad + c * (tw + pad), pad + r * (th + pad)
        sheet.paste(im, (x, y))
        draw.rectangle([x + 6, y + 6, x + 128, y + 26], fill=(12, 12, 14))
        draw.text((x + 12, y + 10), f"f{num:03d} ({num / fps:.2f}s)", fill=(255, 255, 255))
    sheet.save(out_path)
    print(f"Saved QA contact sheet ({n} frames, {cols}x{rows}) -> {out_path}")


def main():
    ap = argparse.ArgumentParser(description="Convert repo GIFs to sprite strips & build QA contact sheets.")
    ap.add_argument("--dir", help="Assets folder containing downloaded repo GIFs/MP4s/images")
    ap.add_argument("--max-frames", type=int, default=18)
    ap.add_argument("--tile-size", type=int, default=240)
    ap.add_argument("--sheet", help="Captured frame folder to assemble into a QA contact sheet")
    ap.add_argument("--out", help="Output PNG path when using --sheet")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--fps", type=float, default=30.0)
    args = ap.parse_args()

    if args.dir:
        prep_dir(args.dir, max_frames=args.max_frames, tile_max=args.tile_size)
    if args.sheet:
        if not args.out:
            raise SystemExit("--out is required with --sheet")
        make_sheet(args.sheet, args.out, cols=args.cols, fps=args.fps)


if __name__ == "__main__":
    main()
