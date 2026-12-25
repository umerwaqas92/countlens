#!/opt/homebrew/bin/python3.11
"""CountLens promo reel — 1080x1920, 30 fps, Google TTS narration.

Motion-graphics style follows the creator-reel look used for the Outpost
reel series: brand header + progress bar, big kinetic headlines, alternating
dark/light scenes, cards, chips, real app screens, scene captions and a
production end card.  Palette is CountLens (navy / electric blue / cyan).

Usage:
  python3.11 render_countlens.py --preview        # contact sheet + frames
  python3.11 render_countlens.py --render         # full silent visual mp4
  python3.11 render_countlens.py --at 12.5        # one frame to jpg
"""
from __future__ import annotations

import argparse
import bisect
import json
import math
import subprocess
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
ASSETS = HERE / "assets"
AUDIO = HERE / "audio"
SCREENS = REPO / "play_store" / "screens"
MODELS = REPO / "assets" / "models"
ICON_PATH = REPO / "assets" / "branding" / "app_icon.png"
FONT_J = REPO / "assets" / "fonts" / "PlusJakartaSans-Variable.ttf"
FONT_G = REPO / "assets" / "fonts" / "SpaceGrotesk-Variable.ttf"

W, H, FPS = 1080, 1920, 30
SCENES = json.loads((HERE / "narration.json").read_text())
CAPTIONS = [s["caption"] for s in SCENES]

INK = "#07152B"
NAVY = "#0B1D3C"
DEEP = "#061224"
ICE = "#F3F8FF"
WHITE = "#FFFFFF"
BLUE = "#2F6BFF"
SKY = "#4F8BFF"
CYAN = "#45D6FF"
AMBER = "#FFB020"
GREEN = "#18A56B"
RED = "#E24B4B"
MUTED_D = "#9DB4D8"
MUTED_L = "#51698F"
BORDER_D = "#244A80"
CARD_D = "#0C2244"
BORDER_L = "#CFE0F8"
PALE = "#EAF3FF"

LIGHT = [False, True, False, True, False, True, False, True, False, False]
FOOTERS = [
    "Manual counting? There's a faster way.",
    "Real result: 68 blueberries — counted on-device.",
    "CountLens  /  Count anything in one shot.",
    "Live camera  •  Gallery import  •  AI Vision",
    "Real result captured in CountLens.",
    "38 tuned models  •  7 categories  •  optional AI Vision",
    "You stay in control of every marker.",
    "Real results: 45 coins and 68 blueberries — counted in CountLens.",
    "No account needed. Your history stays on your device.",
    "Free  •  No sign-up  •  No ads",
]
LIGHT_FOOTER_COLOR = MUTED_L
DARK_FOOTER_COLOR = "#8FA8CF"

# Timeline constants: each scene = 0.10s lead-in + TTS line + short tail.
LEAD = 0.10
GAP = 0.32
LAST_HOLD = 1.25


def ensure_assets():
    ASSETS.mkdir(exist_ok=True)
    for name in ("result-steel-pipes", "result-coins", "result-blueberries"):
        out = ASSETS / f"{name}-crop.png"
        if not out.exists():
            shot = Image.open(SCREENS / f"{name}.png").convert("RGB")
            shot.crop((42, 748, 1038, 1498)).save(out)


def read_audio_dur(path: Path) -> float:
    with wave.open(str(path), "rb") as w:
        return w.getnframes() / w.getframerate()


def build_timeline(save=True):
    durs = [read_audio_dur(AUDIO / f"scene{i+1:02d}.wav") for i in range(len(SCENES))]
    starts, cur = [], 0.0
    for i, d in enumerate(durs):
        starts.append(cur)
        length = LEAD + d + (GAP - LEAD) + (LAST_HOLD if i == len(durs) - 1 else 0.0)
        cur += length
    ends = starts[1:] + [cur]
    data = {
        "duration": cur,
        "scenes": [
            {
                "id": i + 1,
                "start": round(starts[i], 4),
                "end": round(ends[i], 4),
                "audio_start": round(starts[i] + LEAD, 4),
                "audio_duration": round(durs[i], 4),
                "audio_file": f"scene{i+1:02d}.wav",
                "caption": CAPTIONS[i],
            }
            for i in range(len(SCENES))
        ],
    }
    if save:
        (HERE / "timeline.json").write_text(json.dumps(data, indent=2))
    return data


# ───────────────────────────── helpers ─────────────────────────────

def clamp(v):
    return max(0.0, min(1.0, v))


def ease(v):
    v = clamp(v)
    return 1 - (1 - v) ** 3


def smooth(v):
    v = clamp(v)
    return v * v * (3 - 2 * v)


def back(v):
    v = clamp(v)
    c1 = 1.70158
    c3 = c1 + 1
    return 1 + c3 * (v - 1) ** 3 + c1 * (v - 1) ** 2


@lru_cache(None)
def F(size: int, weight: int = 700, fam: str = "j") -> ImageFont.FreeTypeFont:
    path = FONT_J if fam == "j" else FONT_G
    f = ImageFont.truetype(str(path), int(size))
    try:
        f.set_variation_by_axes([int(weight)])
    except Exception:
        pass
    return f


def box(d, x, y, w, h, fill, outline=None, r=28, sw=2):
    d.rounded_rectangle(
        (round(x), round(y), round(x + w), round(y + h)),
        radius=int(r),
        fill=fill,
        outline=outline,
        width=int(sw),
    )


def text(d, x, y, s, size, color, weight=700, fam="j", anchor="lt"):
    d.text((round(x), round(y)), s, font=F(int(size), weight, fam), fill=color, anchor=anchor)


def tracked(im, x, y, s, size, color, weight=700, fam="g", anchor="l", spacing=1.4):
    d = ImageDraw.Draw(im)
    f = F(int(size), weight, fam)
    total = sum(d.textlength(ch, font=f) for ch in s) + spacing * max(0, len(s) - 1)
    if anchor == "m":
        x -= total / 2
    elif anchor == "r":
        x -= total
    cx = x
    for ch in s:
        d.text((cx, y), ch, font=f, fill=color, anchor="la")
        cx += d.textlength(ch, font=f) + spacing
    return total


def wrap_lines(d, s, fnt, maxw):
    words, lines, cur = s.split(), [], ""
    for w in words:
        test = (cur + " " + w).strip()
        if d.textlength(test, font=fnt) <= maxw or not cur:
            cur = test
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def fit_text(d, s, size, maxw, weight=700, fam="j", min_size=18):
    while size > min_size and d.textlength(s, font=F(size, weight, fam)) > maxw:
        size -= 1
    return size


@lru_cache(None)
def rmask(w, h, r):
    ss = 4
    big = Image.new("L", (int(w) * ss, int(h) * ss), 0)
    ImageDraw.Draw(big).rounded_rectangle(
        (0, 0, int(w) * ss - 1, int(h) * ss - 1), radius=int(r) * ss, fill=255
    )
    return big.resize((int(w), int(h)), Image.LANCZOS)


@lru_cache(None)
def _radial():
    size = 256
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    dx = (xx + 0.5) / size * 2 - 1
    dy = (yy + 0.5) / size * 2 - 1
    d = np.clip(np.hypot(dx, dy), 0, 1)
    v = 1 - d
    return Image.fromarray((v * v * (3 - 2 * v) * 255).astype("uint8"), "L")


def add_glow(im, cx, cy, radius, color, alpha):
    g = _radial().resize((int(radius) * 2, int(radius) * 2), Image.LANCZOS)
    g = g.point(lambda p: int(p * alpha / 255))
    mask = Image.new("L", im.size, 0)
    mask.paste(g, (int(cx - radius), int(cy - radius)))
    layer = Image.new("RGBA", im.size, tuple(color) + (0,))
    layer.putalpha(mask)
    im.alpha_composite(layer)


@lru_cache(None)
def shadow_rgba(w, h, r, blur, alpha):
    pad = blur * 3
    sh = Image.new("RGBA", (int(w + 2 * pad), int(h + 2 * pad)), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        (pad, pad, pad + w, pad + h), radius=int(r), fill=(2, 8, 20, int(alpha))
    )
    return sh.filter(ImageFilter.GaussianBlur(blur))


def add_shadow(im, x, y, w, h, r=30, blur=18, alpha=60, dy=14):
    sh = shadow_rgba(int(w), int(h), int(r), int(blur), int(alpha))
    pad = int(blur) * 3
    comp(im, sh, int(x - pad), int(y - pad + dy))


def comp(im, src, x, y):
    """alpha-composite src at (x,y) with clipping (negative coords OK)."""
    x, y = int(round(x)), int(round(y))
    sx0, sy0 = max(0, -x), max(0, -y)
    dx0, dy0 = max(0, x), max(0, y)
    w = min(src.width - sx0, im.width - dx0)
    h = min(src.height - sy0, im.height - dy0)
    if w <= 0 or h <= 0:
        return
    im.alpha_composite(src, (dx0, dy0), (sx0, sy0, sx0 + w, sy0 + h))


@lru_cache(None)
def icon_img(size):
    return Image.open(ICON_PATH).convert("RGBA").resize((int(size), int(size)), Image.LANCZOS)


@lru_cache(None)
def photo_img(path_str, w, h, r, cx=0.5, cy=0.5):
    im = Image.open(path_str).convert("RGB")
    im = ImageOps.fit(im, (int(w), int(h)), Image.LANCZOS, centering=(cx, cy))
    out = im.convert("RGBA")
    out.putalpha(rmask(int(w), int(h), int(r)))
    return out


@lru_cache(None)
def phone_img(path_str, height, raw=False):
    height = int(height)
    pad = 12
    inner_h = height - pad * 2
    inner_w = round(inner_h * 0.48)
    outer_w = inner_w + pad * 2
    shot = Image.open(path_str).convert("RGB")
    if not raw:
        shot = shot.crop((0, 96, 1080, 2346))
    shot = shot.resize((inner_w, inner_h), Image.LANCZOS)
    im = Image.new("RGBA", (outer_w, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rr = round(outer_w * 0.115)
    d.rounded_rectangle((0, 0, outer_w - 1, height - 1), radius=rr, fill="#223651")
    d.rounded_rectangle((3, 3, outer_w - 4, height - 4), radius=rr - 2, fill="#040913")
    ir = round(inner_w * 0.112)
    im.paste(shot, (pad, pad), rmask(inner_w, inner_h, ir))
    d.rounded_rectangle(
        (pad, pad, outer_w - pad - 1, height - pad - 1),
        radius=ir,
        outline=(140, 170, 225, 70),
        width=2,
    )
    return im


@lru_cache(None)
def photo_note(path_str, w, h, label, angle):
    """Tilted photo card with a label pill; angle positive = clockwise tilt."""
    base = Image.new("RGBA", (int(w), int(h)), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    box(d, 0, 0, w, h, "#F6FAFF", None, 30)
    ph = photo_img(path_str, int(w - 16), int(h - 16), 23, 0.5, 0.46)
    base.alpha_composite(ph, (8, 8))
    f = F(23, 700, "g")
    tw = d.textlength(label, font=f)
    pw, phh = tw + 36, 42
    box(d, 18, h - 58, pw, phh, "#0A1B36", None, 21)
    d.text((18 + pw / 2, h - 58 + phh / 2 - 1), label, font=f, fill="#F3F8FF", anchor="mm")
    return base.rotate(-angle, resample=Image.BICUBIC, expand=True)


@lru_cache(None)
def zoomed_pipes(w, h, zq):
    z = zq / 250.0
    src = Image.open(ASSETS / "result-steel-pipes-crop.png").convert("RGB")
    W0, H0 = src.size
    cw, ch = W0 / z, H0 / z
    cx, cy = W0 * 0.43, H0 * 0.46
    x0 = min(max(cx - cw / 2, 0), W0 - cw)
    y0 = min(max(cy - ch / 2, 0), H0 - ch)
    reg = src.crop((int(x0), int(y0), int(x0 + cw), int(y0 + ch))).resize((int(w), int(h)), Image.LANCZOS)
    out = reg.convert("RGBA")
    out.putalpha(rmask(int(w), int(h), 40))
    return out, x0, y0, cw, ch


# ───────────────────────────── drawing components ─────────────────────────────

def draw_icon(d, name, cx, cy, s, color, width=None):
    lw = width or max(4, int(s * 0.09))
    if name == "camera":
        box(d, cx - s * 0.56, cy - s * 0.30, s * 1.12, s * 0.74, None, color, s * 0.15, lw)
        d.ellipse((cx - s * 0.2, cy - s * 0.13, cx + s * 0.2, cy + s * 0.27), outline=color, width=lw)
        box(d, cx - s * 0.24, cy - s * 0.44, s * 0.34, s * 0.15, color, None, s * 0.05)
    elif name == "search":
        r = s * 0.30
        d.ellipse((cx - r - s * 0.1, cy - r - s * 0.1, cx + r - s * 0.1, cy + r - s * 0.1), outline=color, width=lw)
        d.line((cx + r * 0.5, cy + r * 0.5, cx + s * 0.46, cy + s * 0.46), fill=color, width=lw)
    elif name == "share":
        pts = [(cx + s * 0.32, cy - s * 0.32), (cx - s * 0.3, cy), (cx + s * 0.32, cy + s * 0.32)]
        for px, py in pts:
            d.ellipse((px - s * 0.14, py - s * 0.14, px + s * 0.14, py + s * 0.14), fill=color)
        d.line((pts[1][0], pts[1][1], pts[0][0], pts[0][1]), fill=color, width=lw)
        d.line((pts[1][0], pts[1][1], pts[2][0], pts[2][1]), fill=color, width=lw)
    elif name == "lock":
        box(d, cx - s * 0.34, cy - s * 0.12, s * 0.68, s * 0.56, None, color, s * 0.12, lw)
        d.arc((cx - s * 0.23, cy - s * 0.52, cx + s * 0.23, cy + s * 0.12), 180, 360, fill=color, width=lw)
        d.ellipse((cx - s * 0.07, cy + s * 0.08, cx + s * 0.07, cy + s * 0.22), fill=color)
        d.line((cx, cy + s * 0.2, cx, cy + s * 0.33), fill=color, width=max(3, lw - 2))
    elif name == "check":
        d.line((cx - s * 0.38, cy + s * 0.02, cx - s * 0.08, cy + s * 0.30), fill=color, width=lw)
        d.line((cx - s * 0.08, cy + s * 0.30, cx + s * 0.40, cy - s * 0.30), fill=color, width=lw)
    elif name == "sparkle":
        def star(x, y, r):
            pts = []
            for k in range(8):
                ang = math.pi / 4 * k
                rr = r if k % 2 == 0 else r * 0.3
                pts.append((x + rr * math.cos(ang), y + rr * math.sin(ang)))
            d.polygon(pts, fill=color)
        star(cx - s * 0.08, cy + s * 0.06, s * 0.42)
        star(cx + s * 0.34, cy - s * 0.32, s * 0.2)
    elif name == "pinch":
        for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            x1, y1 = cx + sx * s * 0.14, cy + sy * s * 0.14
            x2, y2 = cx + sx * s * 0.42, cy + sy * s * 0.42
            d.line((x1, y1, x2, y2), fill=color, width=lw)
            d.line((x2, y2, x2 - sx * s * 0.2, y2), fill=color, width=lw)
            d.line((x2, y2, x2, y2 - sy * s * 0.2), fill=color, width=lw)
    elif name == "grid":
        for gx in (-0.32, 0.08):
            for gy in (-0.32, 0.08):
                box(d, cx + gx * s, cy + gy * s, s * 0.24, s * 0.24, color, None, s * 0.05)
    elif name == "layers":
        for k in (-1, 0, 1):
            y0 = cy + k * s * 0.2
            d.line((cx - s * 0.4, y0, cx, y0 - s * 0.18, cx + s * 0.4, y0), fill=color, width=lw, joint="curve")
    elif name == "arrow":
        d.line((cx - s * 0.35, cy, cx + s * 0.35, cy), fill=color, width=lw)
        d.line((cx + s * 0.35, cy, cx + s * 0.08, cy - s * 0.27), fill=color, width=lw)
        d.line((cx + s * 0.35, cy, cx + s * 0.08, cy + s * 0.27), fill=color, width=lw)
    elif name == "plus":
        d.line((cx - s * 0.34, cy, cx + s * 0.34, cy), fill=color, width=lw)
        d.line((cx, cy - s * 0.34, cx, cy + s * 0.34), fill=color, width=lw)
    elif name == "minus":
        d.line((cx - s * 0.34, cy, cx + s * 0.34, cy), fill=color, width=lw)


def chip(im, x, y, label, size=25, fill=CARD_D, color=ICE, outline=None, icon=None,
         anchor="l", padx=22, h=None, weight=700, fam="g", sw=2, shadow_on=False):
    d = ImageDraw.Draw(im)
    f = F(int(size), weight, fam)
    tw = d.textlength(label, font=f)
    hh = h or round(size * 1.95)
    isz = round(size * 1.15)
    icon_space = (isz + 12) if icon else 0
    ww = round(tw + padx * 2 + icon_space)
    if anchor == "r":
        x -= ww
    elif anchor == "m":
        x -= ww / 2
    if shadow_on:
        add_shadow(im, x, y, ww, hh, hh // 2, 10, 55, 6)
    box(d, x, y, ww, hh, fill, outline, hh // 2, sw)
    if icon:
        draw_icon(d, icon, x + padx + isz / 2, y + hh / 2, isz, color)
    d.text((x + padx + icon_space, y + hh / 2 - 1), label, font=f, fill=color, anchor="lm")
    return ww


def chip_row(im, cx, y, items, gap=12, **kw):
    """Draw a row of chips centred on cx; items = [(label, extra_dict), ...]."""
    d = ImageDraw.Draw(im)
    size = kw.get("size", 24)
    padx = kw.get("padx", 22)
    f = F(int(size), 700, "g")
    isz = round(size * 1.15)
    widths = []
    for label, extra in items:
        tw = d.textlength(label, font=f)
        isp = (isz + 12) if extra.get("icon") else 0
        widths.append(round(tw + padx * 2 + isp))
    total = sum(widths) + gap * (len(items) - 1)
    x = cx - total / 2
    for (label, extra), ww in zip(items, widths):
        opts = dict(kw)
        opts.update(extra)
        opts["anchor"] = "l"
        chip(im, x, y, label, **opts)
        x += ww + gap


def title(im, lines, y=224, size=96, colors=None, weight=800, lh=1.1, maxw=952, fam="j"):
    d = ImageDraw.Draw(im)
    colors = colors or [ICE] * len(lines)
    s = size
    while s > 36:
        f = F(s, weight, fam)
        if all(d.textlength(line, font=f) <= maxw for line in lines):
            break
        s -= 2
    step = round(s * lh)
    for j, (line, col) in enumerate(zip(lines, colors)):
        d.text((W // 2, y + j * step), line, font=F(s, weight, fam), fill=col, anchor="mt")
    return y + len(lines) * step


def sub(im, y, s, size=38, color=None, weight=600, maxw=940, fam="j"):
    d = ImageDraw.Draw(im)
    size = fit_text(d, s, size, maxw, weight, fam)
    d.text((W // 2, y), s, font=F(size, weight, fam), fill=color or ICE, anchor="mt")
    return y + round(size * 1.25)


def header(im, t, D, i, light):
    ink = INK if light else ICE
    muted = MUTED_L if light else MUTED_D
    comp(im, icon_img(46), 82, 102)
    tracked(im, 140, 112, "COUNTLENS", 28, ink, 800, "j", "l", 0.6)
    tracked(im, 998, 118, "AI OBJECT COUNTER  /  01", 20, muted, 600, "g", "r", 1.1)
    tracked(im, 82, 190, "COUNT ANYTHING IN ONE SHOT", 17, muted, 600, "g", "l", 1.1)
    d = ImageDraw.Draw(im)
    box(d, 82, 172, 916, 6, "#D3E2F7" if light else "#1A3B69", None, 3)
    box(d, 82, 172, max(6, round(916 * clamp(t / D))), 6, BLUE if light else CYAN, None, 3)
    tracked(im, 998, 190, f"{i + 1:02d} / {len(SCENES):02d}", 20, muted, 600, "g", "r", 1.0)


def caption_bar(im, s, light):
    d = ImageDraw.Draw(im)
    x, y, w, h = 64, 1520, 952, 128
    box(d, x, y, w, h, "#081A34" if light else "#0B2145", None if light else "#2B4F86", 32, 2)
    maxw = w - 72
    size = 42
    while size >= 25:
        f = F(size, 700)
        lines = wrap_lines(d, s, f, maxw)
        if len(lines) <= 2 and all(d.textlength(l, font=f) <= maxw for l in lines):
            break
        size -= 1
    f = F(size, 700)
    lines = wrap_lines(d, s, f, maxw)[:2]
    lh = round(size * 1.2)
    oy = y + (h - len(lines) * lh) / 2 + round(size * 0.05)
    for j, line in enumerate(lines):
        d.text((W // 2, oy + j * lh), line, font=f, fill=ICE, anchor="mt")


def footer(im, s, light):
    d = ImageDraw.Draw(im)
    size = fit_text(d, s, 26, 900, 500, "j")
    d.text((W // 2, 1680), s, font=F(size, 500), fill=MUTED_L if light else DARK_FOOTER_COLOR, anchor="mt")
    tracked(im, 540, 1760, "COUNTLENS  /  AI OBJECT COUNTER", 15, (MUTED_L if light else "#6885B0"), 600, "g", "m", 1.5)


@lru_cache(None)
def make_bg(light):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    gy = yy / (H - 1)
    v = np.clip(1 - np.hypot((xx - 540) / 760, (yy - 900) / 1300), 0, 1)
    if light:
        top = np.array([247, 250, 255], np.float32)
        bot = np.array([226, 239, 255], np.float32)
        arr = top * (1 - gy[..., None]) + bot * gy[..., None] + v[..., None] * np.array([3, 4, 6], np.float32)
        gcol = (222, 234, 250)
    else:
        top = np.array([6, 17, 36], np.float32)
        bot = np.array([11, 33, 68], np.float32)
        arr = top * (1 - gy[..., None]) + bot * gy[..., None] + v[..., None] * np.array([4, 13, 28], np.float32)
        gcol = (17, 48, 88)
    im = Image.fromarray(np.clip(arr, 0, 255).astype("uint8"), "RGB")
    d = ImageDraw.Draw(im)
    for x in range(-H, W + H, 96):
        d.line((x, 0, x + 320, H), fill=gcol, width=1)
    return im.convert("RGBA")


BG_L = make_bg(True)
BG_D = make_bg(False)


def animated_arcs(im, t, light):
    d = ImageDraw.Draw(im)
    col = "#C5D9F6" if light else "#1A3D6E"
    dx = int(34 * math.sin(t * 1.5))
    d.arc((690 + dx, -240, 1650 + dx, 720), 25, 305, fill=col, width=5)
    d.arc((-470, 1050 + dx, 400, 1920 + dx), 235, 515, fill=col, width=4)


# ───────────────────────────── scenes ─────────────────────────────

def scene_1(im, t, p, light):
    """Hook: still counting by hand?"""
    y = title(im, ["STILL COUNTING", "BY HAND?"], 236, 98, [ICE, CYAN])
    sub(im, y + 4, "Pipes. Bricks. Stock. Coins.", 38, MUTED_D)
    add_glow(im, 540, 1050, 430, (37, 99, 235), 70)
    cards = [
        ("steel_pipes.jpg", 382, 252, -8, 298, 890, 0.00, "Steel Pipes"),
        ("bricks.jpg", 382, 252, 7, 782, 876, 0.07, "Bricks"),
        ("round_timber.jpg", 352, 238, 5, 290, 1158, 0.14, "Round Timber"),
        ("coins.jpg", 382, 252, -6, 788, 1152, 0.21, "Coins"),
    ]
    for idx, (fn, w, h, ang, cx, cy, delay, label) in enumerate(cards):
        q = back(clamp((p - delay) * 5.2))
        if q <= 0.01:
            continue
        card = photo_note(str(MODELS / fn), w, h, label, ang)
        yy = cy + (1 - q) * 230 + 7 * math.sin(t * 2.0 + idx)
        xx = cx + (1 - q) * (70 if idx % 2 else -70)
        comp(im, card, xx - card.width / 2, yy - card.height / 2)
    if p > 0.40:
        q = back(clamp((p - 0.40) * 4.6))
        rad = int(90 * q)
        if rad > 10:
            d = ImageDraw.Draw(im)
            add_glow(im, 540, 1018, 180, (255, 176, 32), 70)
            d.ellipse((540 - rad - 7, 1018 - rad - 7, 540 + rad + 7, 1018 + rad + 7),
                      fill="#0A1D3A", outline=AMBER, width=7)
            d.text((540, 1004), "?", font=F(int(rad * 1.15), 800), fill=AMBER, anchor="mm")


def scene_2(im, t, p, light):
    """Problem: one missed item makes the count wrong."""
    y = title(im, ["ONE MISSED ITEM.", "WRONG TOTAL."], 222, 88, [INK, RED])
    sub(im, y + 4, "By hand, it's slow — and easy to get wrong.", 36, MUTED_L)
    q = ease(clamp(p * 4.2))
    x, yy, w, h = 125, 560 + (1 - q) * 55, 830, 625
    add_shadow(im, x, yy, w, h, 34, 18, 58, 14)
    comp(im, photo_img(str(ASSETS / "result-blueberries-crop.png"), w, h, 34), x, yy)
    draw_pill = chip(im, x + 22, yy + 20, "BLUEBERRIES  ·  68 MARKERS", size=23, fill="#0A1B35",
                     color=ICE, outline="#2E5A9C", icon=None, padx=20)

    def compare_card(cx, cy, mode):
        d = ImageDraw.Draw(im)
        if mode == "manual":
            fill, outline = "#FFFFFF", "#F0C5BF"
            add_shadow(im, cx, cy, 430, 208, 28, 16, 45, 12)
            box(d, cx, cy, 430, 208, fill, outline, 28, 3)
            tracked(im, cx + 28, cy + 22, "BY HAND", 20, RED, 700, "g", "l", 0.8)
            d.text((cx + 64, cy + 122), "?", font=F(102, 800), fill=RED, anchor="mm")
            d.text((cx + 130, cy + 72), "Missed an item?", font=F(32, 800), fill=INK, anchor="lt")
            d.text((cx + 130, cy + 116), "Recount needed.", font=F(25, 500), fill=MUTED_L, anchor="lt")
        else:
            fill, outline = "#F8FBFF", "#B5D0FF"
            add_shadow(im, cx, cy, 430, 208, 28, 16, 45, 12)
            box(d, cx, cy, 430, 208, fill, outline, 28, 3)
            tracked(im, cx + 28, cy + 22, "COUNTLENS", 20, BLUE, 700, "g", "l", 0.8)
            d.text((cx + 58, cy + 124), "68", font=F(82, 800), fill=BLUE, anchor="mm")
            d.text((cx + 130, cy + 72), "Every item", font=F(32, 800), fill=INK, anchor="lt")
            d.text((cx + 130, cy + 110), "marked.", font=F(32, 800), fill=INK, anchor="lt")
            d.text((cx + 130, cy + 152), "Verified with markers.", font=F(24, 500), fill=MUTED_L, anchor="lt")
            d.ellipse((cx + 372, cy + 20, cx + 408, cy + 56), fill=GREEN)
            draw_icon(d, "check", cx + 390, cy + 38, 20, WHITE, 4)

    q1 = back(clamp((p - 0.28) * 5.2))
    if q1 > 0.01:
        compare_card(95, 1216 + (1 - q1) * 40, "manual")
    q2 = back(clamp((p - 0.46) * 5.2))
    if q2 > 0.01:
        compare_card(555, 1216 + (1 - q2) * 40, "app")


def scene_3(im, t, p, light):
    """Reveal: Meet CountLens."""
    y = title(im, ["MEET", "COUNTLENS."], 222, 108, [ICE, CYAN])
    sub(im, y + 2, "Count anything in one shot.", 40, ICE, 600)
    ph = phone_img(str(SCREENS / "result-steel-pipes.png"), 900)
    q = ease(clamp(p * 4.0))
    px, py = (W - ph.width) // 2, 604 + (1 - q) * 140
    add_glow(im, 540, py + ph.height // 2, 410, (37, 99, 235), 100)
    add_shadow(im, px, py, ph.width, ph.height, 56, 22, 85, 20)
    comp(im, ph, px, py)

    q1 = ease(clamp((p - 0.26) * 5))
    if q1 > 0.01:
        chip(im, 46 - (1 - q1) * 40, 752, "38 TUNED MODELS", size=24, fill=CARD_D,
             color=ICE, outline="#2F5DA0", icon="grid", shadow_on=True)
    q2 = ease(clamp((p - 0.36) * 5))
    if q2 > 0.01:
        chip(im, 1034 + (1 - q2) * 40, 886, "7 CATEGORIES", size=24, fill=CARD_D,
             color=ICE, outline="#2F5DA0", icon="layers", anchor="r", shadow_on=True)
    q3 = ease(clamp((p - 0.46) * 5))
    if q3 > 0.01:
        chip(im, 1034 + (1 - q3) * 40, 1240, "AI VISION", size=24, fill=CARD_D,
             color=CYAN, outline="#2F5DA0", icon="sparkle", anchor="r", shadow_on=True)
    q4 = ease(clamp((p - 0.52) * 5))
    if q4 > 0.01:
        chip(im, 46 - (1 - q4) * 40, 1248, "NO SIGN-UP", size=24, fill=CARD_D,
             color=ICE, outline="#2F5DA0", icon="check", shadow_on=True)
    qb = back(clamp((p - 0.48) * 5))
    if qb > 0.01:
        bx, by, bw, bh = 784, 1006 + (1 - qb) * 30, 254, 196
        add_shadow(im, bx, by, bw, bh, 34, 20, 80, 16)
        box(ImageDraw.Draw(im), bx, by, bw, bh, AMBER, None, 34)
        d = ImageDraw.Draw(im)
        d.text((bx + bw / 2, by + 76), "67", font=F(96, 800), fill=INK, anchor="mm")
        tracked(im, bx + bw / 2, by + 136, "ITEMS", 25, INK, 700, "g", "m", 2.0)


def scene_4(im, t, p, light):
    """How it works: 3 steps."""
    y = title(im, ["SNAP. SCAN.", "COUNT."], 222, 98, [INK, BLUE])
    sub(im, y + 4, "Three steps. Just seconds.", 38, MUTED_L)
    steps = [
        ("01", "Choose a model", "38 tuned models — or use AI Vision.", "model"),
        ("02", "Snap a photo", "Take a photo, or pick one from your gallery.", "camera"),
        ("03", "Review your count", "Edit markers. Save or share the result.", "total"),
    ]
    thresholds = [0.03, 0.26, 0.49]
    active_idx = 0 if p < 0.30 else (1 if p < 0.53 else 2)
    tops = [640, 850, 1060]
    h = 182
    d = ImageDraw.Draw(im)
    for j, (num, ttl, ds, ic) in enumerate(steps):
        q = back(clamp((p - thresholds[j]) * 5.2))
        if q <= 0.01:
            continue
        yy = tops[j] + (1 - q) * 55
        active = j == active_idx
        add_shadow(im, 76, yy, 928, h, 32, 18, 50, 12)
        box(d, 76, yy, 928, h, "#F3F8FF" if active else "#FFFFFF",
            BLUE if active else "#D6E4F9", 32, 4 if active else 2)
        d.ellipse((108, yy + 63, 164, yy + 119), fill=BLUE if active else "#DCE9FF")
        d.text((136, yy + 90), num, font=F(27, 800, "g"), fill=ICE if active else BLUE, anchor="mm")
        box(d, 194, yy + 36, 112, 112, "#EAF2FF", None, 25)
        if ic == "model":
            comp(im, photo_img(str(MODELS / "steel_pipes.jpg"), 96, 96, 20), 202, yy + 44)
        elif ic == "camera":
            draw_icon(d, "camera", 250, yy + 92, 68, BLUE)
        else:
            d.ellipse((220, yy + 58, 282, yy + 120), fill=AMBER, outline=INK, width=4)
            d.text((251, yy + 90), "67", font=F(26, 800, "g"), fill=INK, anchor="mm")
        d.text((336, yy + 42), ttl, font=F(44, 800), fill=INK, anchor="lt")
        d.text((336, yy + 108), ds, font=F(28, 500), fill=MUTED_L, anchor="lt")
        if active:
            d.ellipse((920, yy + 72, 964, yy + 116), fill=PALE)
            draw_icon(d, "check", 942, yy + 94, 24, BLUE, 5)
    qc = ease(clamp((p - 0.58) * 4))
    if qc > 0.01:
        chip_row(im, 540, 1314 + (1 - qc) * 25, [
            ("LIVE CAMERA", {"icon": "camera"}),
            ("GALLERY IMPORT", {"icon": "grid"}),
            ("EDITABLE MARKERS", {"icon": "check"}),
        ], gap=12, size=23, fill="#EAF3FF", color="#1746B0", outline="#C1D8FF", icon=None)


def scene_5(im, t, p, light):
    """Proof: 67 steel pipes."""
    y = title(im, ["67 STEEL", "PIPES."], 222, 104, [ICE, CYAN])
    sub(im, y + 4, "Counted in seconds. Every pipe end marked.", 38, MUTED_D)
    q = ease(clamp(p * 3.6))
    x, yy, w, h = 68, 604 + (1 - q) * 85, 944, 711
    add_glow(im, 540, yy + h / 2, 520, (37, 99, 235), 85)
    add_shadow(im, x, yy, w, h, 40, 22, 85, 18)
    comp(im, photo_img(str(ASSETS / "result-steel-pipes-crop.png"), w, h, 40, 0.5, 0.48), x, yy)
    # Scan line sweeping across the real result.
    sp = clamp((p - 0.03) / 0.50)
    if 0 < sp < 1:
        ly = int(yy + 14 + sp * (h - 28))
        ov = Image.new("RGBA", (w - 40, 22), (66, 208, 255, 62))
        comp(im, ov, x + 20, ly - 11)
        ImageDraw.Draw(im).line((x + 20, ly, x + w - 20, ly), fill=(200, 245, 255, 255), width=3)
    chip(im, x + 26, yy + 24, "STEEL PIPES  ·  REAL RESULT", size=23, fill="#0A1B35",
         color=ICE, outline="#2E5A9C", padx=20)
    qb = back(clamp((p - 0.30) * 5.2))
    if qb > 0.01:
        bw, bh = 270, 196
        bx, by = x + w - bw - 24, yy + 24 + (1 - qb) * 25
        add_shadow(im, bx, by, bw, bh, 34, 18, 80, 14)
        box(ImageDraw.Draw(im), bx, by, bw, bh, AMBER, None, 34)
        d = ImageDraw.Draw(im)
        d.text((bx + bw / 2, by + 76), "67", font=F(94, 800), fill=INK, anchor="mm")
        tracked(im, bx + bw / 2, by + 134, "ITEMS", 25, INK, 700, "g", "m", 2.0)
    chip(im, x + 26, yy + h - 72, "AI 67  ·  MANUAL 0", size=23, fill="#0A1B35",
         color="#FFE3A6", outline="#2E5A9C", icon="check", padx=20)
    qi = back(clamp((p - 0.48) * 5.2))
    if qi > 0.01:
        ix, iy, iw, ih = 84, 1342 + (1 - qi) * 30, 912, 92
        add_shadow(im, ix, iy, iw, ih, 26, 16, 65, 12)
        box(ImageDraw.Draw(im), ix, iy, iw, ih, CARD_D, "#2B4E82", 26, 2)
        tracked(im, ix + 28, iy + 34, "REAL RESULT", 21, AMBER, 700, "g", "l", 0.8)
        d = ImageDraw.Draw(im)
        d.text((ix + 224, iy + 45), "Every pipe end numbered.", font=F(32, 700), fill=ICE, anchor="lm")
        chip(im, ix + iw - 24, iy + 23, "ON-DEVICE", size=20, fill="#0F2A55",
             color=CYAN, outline="#2F5DA0", anchor="r", padx=16, h=44)


def scene_6(im, t, p, light):
    """Breadth: 38 models, 7 categories."""
    y = title(im, ["38 MODELS.", "7 CATEGORIES."], 218, 92, [INK, BLUE])
    sub(im, y + 4, "Tuned for real-world counting.", 36, MUTED_L)
    cards = [
        ("Steel Pipes", "steel_pipes.jpg"), ("PVC Pipes", "pvc_pipes.jpg"),
        ("Round Timber", "round_timber.jpg"), ("Rebar Bundles", "rebar_bundles.jpg"),
        ("Square Tubes", "square_tubes.jpg"), ("Scaffold Frames", "scaffold_frames.jpg"),
        ("Bricks", "bricks.jpg"), ("Concrete Piles", "concrete_piles.jpg"),
    ]
    d = ImageDraw.Draw(im)
    x0, y0, cw, ch, gap, rgap = 64, 546, 226, 210, 16, 18
    for j, (name, fn) in enumerate(cards):
        r, c = divmod(j, 4)
        q = back(clamp((p - 0.035 - j * 0.045) * 5.5))
        if q <= 0.01:
            continue
        x = x0 + c * (cw + gap)
        yy = y0 + r * (ch + rgap) + (1 - q) * 65
        add_shadow(im, x, yy, cw, ch, 26, 14, 45, 10)
        box(d, x, yy, cw, ch, "#FFFFFF", "#D7E5FB", 26, 2)
        comp(im, photo_img(str(MODELS / fn), cw - 16, 134, 19, 0.5, 0.42), x + 8, yy + 8)
        fs = fit_text(d, name, 24, cw - 28, 700)
        d.text((x + 15, yy + 154), name, font=F(fs, 700), fill=INK, anchor="lt")
    # Category chips (2 rows).
    cats = ["CONSTRUCTION", "EVERYDAY", "FOOD & PRODUCE", "INDUSTRIAL",
            "MEDICAL & LAB", "NATURE & GARDEN", "GENERIC"]
    qc = ease(clamp((p - 0.44) * 4.5))
    if qc > 0.01:
        rows = [cats[:4], cats[4:]]
        for ri, row in enumerate(rows):
            yy = 1030 + ri * 62 + (1 - qc) * 25
            x = 64
            for k, cat in enumerate(row):
                idx = ri * 4 + k
                active = idx == 0
                fill_c, col, out = (BLUE, ICE, None) if active else ("#EAF3FF", "#1746B0", "#C1D8FF")
                ff = F(22, 700, "g")
                ww = round(d.textlength(cat, font=ff) + 40)
                box(d, x, yy, ww, 48, fill_c, out, 24, 2)
                d.text((x + ww / 2, yy + 23), cat, font=ff, fill=col, anchor="mm")
                x += ww + 10
    # AI Vision teaser card.
    qt = back(clamp((p - 0.70) * 5.0))
    if qt > 0.01:
        tx, ty, tw, th = 64, 1218 + (1 - qt) * 45, 952, 176
        add_shadow(im, tx, ty, tw, th, 32, 20, 75, 16)
        box(ImageDraw.Draw(im), tx, ty, tw, th, "#0A1D3C", "#2D5AA6", 32, 2)
        box(ImageDraw.Draw(im), tx + 28, ty + 38, 96, 96, "#143A78", None, 24)
        draw_icon(ImageDraw.Draw(im), "sparkle", tx + 76, ty + 86, 54, CYAN)
        tracked(im, tx + 150, ty + 28, "AI VISION  ·  GEMINI", 22, CYAN, 700, "g", "l", 0.8)
        d = ImageDraw.Draw(im)
        d.text((tx + 150, ty + 62), "For anything not in the 38 models.", font=F(36, 800), fill=ICE, anchor="lt")
        d.text((tx + 150, ty + 112), "Optional. Bring your own Gemini API key.", font=F(26, 500), fill="#A9BFE5", anchor="lt")


def scene_7(im, t, p, light):
    """Verify: zoom, add/remove markers."""
    y = title(im, ["VERIFY EVERY", "ITEM."], 222, 100, [ICE, CYAN])
    sub(im, y + 4, "Zoom in. Add or remove markers.", 38, MUTED_D)
    q = ease(clamp(p * 4.0))
    x, yy, w, h = 64, 580 + (1 - q) * 55, 952, 717
    z = 1.0 + 0.30 * smooth(clamp((p - 0.24) / 0.36))
    zq = int(round(z * 250))
    zf = z / 250.0
    add_glow(im, 540, yy + h / 2, 520, (37, 99, 235), 80)
    add_shadow(im, x, yy, w, h, 40, 22, 85, 18)
    img, x0, y0, cw, ch = zoomed_pipes(w, h, zq)
    comp(im, img, x, yy)
    # Tap ripple on a marker in the photo.
    if p > 0.36:
        mx, my = 385.0, 305.0  # marker near the cluster centre (crop pixels)
        px = x + (mx - x0) * w / cw
        py = yy + (my - y0) * h / ch
        for k in range(2):
            tt = ((t * 1.35 + k * 0.5) % 1.0)
            rr = 20 + tt * 46
            a = int(220 * (1 - tt))
            ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
            ImageDraw.Draw(ov).ellipse((px - rr, py - rr, px + rr, py + rr),
                                       outline=(69, 214, 255, a), width=5)
            im.alpha_composite(ov)
        d = ImageDraw.Draw(im)
        d.ellipse((px - 9, py - 9, px + 9, py + 9), fill=CYAN, outline=WHITE, width=3)
    chip(im, x + 24, yy + 24, "PINCH TO ZOOM", size=23, fill="#0A1B35",
         color=ICE, outline="#2E5A9C", icon="pinch", padx=18)
    qr = back(clamp((p - 0.60) * 5.0))
    if qr > 0.01:
        chip(im, x + w - 24, yy + 24, "EDITABLE MARKERS", size=23, fill="#0A1B35",
             color="#FFE3A6", outline="#2E5A9C", icon="check", anchor="r", padx=18)
    qp = ease(clamp((p - 0.48) * 4))
    if qp > 0.01:
        chip_row(im, 540, 1334 + (1 - qp) * 25, [
            ("TAP TO ADD", {"icon": "plus"}),
            ("TAP TO REMOVE", {"icon": "minus"}),
            ("PINCH TO ZOOM", {"icon": "pinch"}),
        ], gap=12, size=23, fill=CARD_D, color=ICE, outline="#2F5DA0")


def scene_8(im, t, p, light):
    """Everyday + optional AI Vision."""
    y = title(im, ["FOR WORK.", "FOR EVERYDAY."], 222, 92, [INK, BLUE])
    sub(im, y + 4, "Coins, produce, stock and more.", 38, MUTED_L)
    cards = [
        (64, "result-coins-crop.png", "45 coins", 0.00),
        (560, "result-blueberries-crop.png", "68 berries", 0.09),
    ]
    for j, (x, fn, label, delay) in enumerate(cards):
        q = back(clamp((p - 0.02 - delay) * 5.2))
        if q <= 0.01:
            continue
        cw, ch = 456, 343
        yy = 566 + (1 - q) * 55
        add_shadow(im, x, yy, cw, ch, 32, 18, 55, 14)
        comp(im, photo_img(str(ASSETS / fn), cw, ch, 32, 0.5, 0.46), x, yy)
        chip(im, x + 20, yy + ch - 64, label, size=27, fill="#0A1B35", color=ICE,
             outline="#2E5A9C", padx=22, h=50)
    q = back(clamp((p - 0.40) * 5.2))
    if q > 0.01:
        x, yy, w, h = 64, 962 + (1 - q) * 55, 952, 276
        add_shadow(im, x, yy, w, h, 34, 20, 75, 16)
        box(ImageDraw.Draw(im), x, yy, w, h, "#0A1D3C", "#2D5AA6", 34, 2)
        box(ImageDraw.Draw(im), x + 36, yy + 42, 104, 104, "#143A78", None, 26)
        draw_icon(ImageDraw.Draw(im), "sparkle", x + 88, yy + 94, 58, CYAN)
        tracked(im, x + 166, yy + 36, "AI VISION  ·  GEMINI", 24, CYAN, 700, "g", "l", 0.8)
        d = ImageDraw.Draw(im)
        d.text((x + 166, yy + 74), "Count almost anything else.", font=F(42, 800), fill=ICE, anchor="lt")
        d.text((x + 166, yy + 134), "Optional. Add your own Gemini API key", font=F(27, 500), fill="#A9BFE5", anchor="lt")
        d.text((x + 166, yy + 169), "in Settings — the photo goes to Google.", font=F(27, 500), fill="#A9BFE5", anchor="lt")
        d.ellipse((x + w - 98, yy + h - 86, x + w - 36, yy + h - 24), fill=BLUE)
        draw_icon(d, "arrow", x + w - 67, yy + h - 55, 28, ICE)
    qc = ease(clamp((p - 0.58) * 4))
    if qc > 0.01:
        chip_row(im, 540, 1280 + (1 - qc) * 25, [
            ("SMART COUNT ON-DEVICE", {"icon": "check"}),
            ("AI VISION OPTIONAL", {"icon": "sparkle"}),
            ("NO SIGN-UP", {"icon": "check"}),
        ], gap=10, size=22, fill="#EAF3FF", color="#1746B0", outline="#C1D8FF")
        d = ImageDraw.Draw(im)
        d.text((W // 2, 1360), "Smart Count works offline. AI Vision is optional.",
               font=F(28, 500), fill=MUTED_L, anchor="mt")


def scene_9(im, t, p, light):
    """History: saved, searchable, shareable."""
    y = title(im, ["KEEP EVERY", "COUNT."], 222, 102, [ICE, CYAN])
    sub(im, y + 4, "Saved. Searchable. Ready to share.", 38, MUTED_D)
    q = ease(clamp(p * 4.0))
    ph = phone_img(str(SCREENS / "history.png"), 880)
    px, py = 70, 592 + (1 - q) * 115
    add_glow(im, px + ph.width // 2, py + ph.height // 2, 380, (37, 99, 235), 88)
    add_shadow(im, px, py, ph.width, ph.height, 56, 22, 85, 20)
    comp(im, ph, px, py)
    cards = [
        ("lock", "ON-DEVICE", "Counts and reports stay on your device."),
        ("search", "SEARCHABLE", "Find any count by model, note or batch."),
        ("share", "SHARE", "Export a clean annotated PNG report."),
    ]
    x, w, h, y0 = 566, 450, 176, 636
    for j, (ic, ttl, ds) in enumerate(cards):
        qq = back(clamp((p - 0.14 - j * 0.07) * 5.2))
        if qq <= 0.01:
            continue
        yy = y0 + j * (h + 22) + (1 - qq) * 30
        xx = x + (1 - qq) * 45
        add_shadow(im, xx, yy, w, h, 26, 14, 65, 12)
        box(ImageDraw.Draw(im), xx, yy, w, h, CARD_D, "#2B4F86", 26, 2)
        box(ImageDraw.Draw(im), xx + 22, yy + 42, 82, 82, "#15386E", None, 22)
        draw_icon(ImageDraw.Draw(im), ic, xx + 63, yy + 83, 43, CYAN)
        tracked(im, xx + 124, yy + 32, ttl, 23, CYAN, 700, "g", "l", 0.8)
        d = ImageDraw.Draw(im)
        fs = F(26, 500)
        for li, line in enumerate(wrap_lines(d, ds, fs, w - 148)[:2]):
            d.text((xx + 124, yy + 70 + li * 34), line, font=fs, fill="#DCE8FB", anchor="lt")
    qs = back(clamp((p - 0.46) * 5.0))
    if qs > 0.01:
        chip(im, 566 + (1 - qs) * 40, 1256, "3 saved counts  ·  180 items", size=24,
             fill="#0E2445", color=ICE, outline="#2F5A9D", icon="check", padx=20, shadow_on=True)
        d = ImageDraw.Draw(im)
        d.text((572, 1330), "Stored locally. No account needed.", font=F(26, 500), fill=MUTED_D, anchor="lt")


def scene_10(im, t, p, light):
    """End card + CTA."""
    add_glow(im, 540, 430, 640, (37, 99, 235), 155)
    add_glow(im, 540, 1120, 620, (69, 214, 255), 50)
    d = ImageDraw.Draw(im)
    qi = back(clamp(p * 4.2))
    iy = 300 - (1 - clamp(qi)) * 50
    add_glow(im, 540, iy + 110, 330, (69, 214, 255), 70)
    add_shadow(im, 430, iy, 220, 220, 52, 22, 100, 18)
    comp(im, icon_img(220), 430, iy)
    qw = ease(clamp((p - 0.07) * 4.5))
    wy = 552 + (1 - qw) * 30
    fw = F(104, 800)
    wc, wl = d.textlength("Count", font=fw), d.textlength("Lens", font=fw)
    x0 = 540 - (wc + wl) / 2
    d.text((x0, wy), "Count", font=fw, fill=ICE, anchor="lt")
    d.text((x0 + wc, wy), "Lens", font=fw, fill=CYAN, anchor="lt")
    tracked(im, 540, 688, "AI OBJECT COUNTER", 25, "#B8D1FF", 700, "g", "m", 2.6)
    qh = ease(clamp((p - 0.14) * 4.5))
    hy = (770 + (1 - qh) * 30)
    d.text((540, hy), "COUNT ANYTHING", font=F(68, 800), fill=ICE, anchor="mt")
    d.text((540, hy + 82), "IN ONE SHOT.", font=F(68, 800), fill=CYAN, anchor="mt")
    qc = back(clamp((p - 0.24) * 4.8))
    if qc > 0.01:
        bw, bh = 760, 124
        bx, by = (W - bw) / 2, 1002 + (1 - qc) * 45
        add_glow(im, 540, by + bh / 2, 400, (69, 214, 255), 45 + int(18 * math.sin(t * 3.2)))
        add_shadow(im, bx, by, bw, bh, bh / 2, 18, 110, 14)
        box(d, bx, by, bw, bh, CYAN, None, bh / 2)
        d.text((540, by + bh / 2 - 2), "Download free on Google Play", font=F(40, 800), fill=INK, anchor="mm")
    qn = ease(clamp((p - 0.32) * 4.5))
    if qn > 0.01:
        d.text((540, 1152 + (1 - qn) * 20), "Free  •  No sign-up  •  No ads",
               font=F(30, 600), fill="#C7DAF7", anchor="mt")
    qp = ease(clamp((p - 0.38) * 4.5))
    if qp > 0.01:
        chip_row(im, 540, 1244 + (1 - qp) * 25, [
            ("38 MODELS", {}), ("7 CATEGORIES", {}), ("AI VISION", {}),
        ], gap=12, size=25, fill="#0F2A55", color="#DCE9FF", outline="#3B6FC7")
    qs = ease(clamp((p - 0.44) * 4.5))
    if qs > 0.01:
        chip_row(im, 540, 1332 + (1 - qs) * 25, [
            ("67 pipes", {}), ("45 coins", {}), ("68 berries", {}),
        ], gap=12, size=24, fill="#0C2144", color="#FFE3A6", outline="#2B4F86")


SCENE_FUNCS = [scene_1, scene_2, scene_3, scene_4, scene_5,
               scene_6, scene_7, scene_8, scene_9, scene_10]


# ───────────────────────────── frame assembly ─────────────────────────────

TL = None
TIMES = None
DURATION = None


def init_timeline():
    global TL, TIMES, DURATION
    if TL is None:
        TL = build_timeline(save=True)
        TIMES = [s["start"] for s in TL["scenes"]] + [TL["duration"]]
        DURATION = TL["duration"]


def frame(t, with_progress=True):
    init_timeline()
    i = min(len(SCENES) - 1, bisect.bisect_right(TIMES, t) - 1)
    start, end = TIMES[i], TIMES[i + 1]
    p = clamp((t - start) / (end - start))
    light = LIGHT[i]
    im = (BG_L if light else BG_D).copy()
    animated_arcs(im, t, light)
    header(im, t, DURATION, i, light)
    SCENE_FUNCS[i](im, t, p, light)
    caption_bar(im, CAPTIONS[i], light)
    footer(im, FOOTERS[i], light)
    # Kinetic edge wipe on scene cuts.
    if i > 0 and p < 0.075:
        ww = round(150 * (1 - smooth(p / 0.075)))
        d = ImageDraw.Draw(im)
        d.rectangle((0, 0, ww, H), fill=BLUE if light else CYAN)
    im = im.convert("RGB")
    if not with_progress:
        return im
    # Soft top/bottom scrim keeps status/Shorts UI legible over bright scenes.
    return im


def preview():
    init_timeline()
    sheet = Image.new("RGB", (270 * 5, 480 * 2), "#0a1730")
    for i in range(len(SCENES)):
        mid = (TIMES[i] + TIMES[i + 1]) / 2
        im = frame(mid)
        im.thumbnail((270, 480), Image.LANCZOS)
        sheet.paste(im, ((i % 5) * 270, (i // 5) * 480))
    out = HERE / "preview-contact-sheet.jpg"
    sheet.save(out, quality=92)
    print(out)


def render(out_path=None):
    init_timeline()
    out_path = Path(out_path) if out_path else HERE / "countlens-visual.mp4"
    n = round(DURATION * FPS)
    proc = subprocess.Popen([
        "/opt/homebrew/bin/ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
        "-i", "pipe:0", "-an", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20",
        "-pix_fmt", "yuv420p", "-threads", "4", "-movflags", "+faststart", str(out_path),
    ], stdin=subprocess.PIPE)
    try:
        for f in range(n):
            proc.stdin.write(frame(f / FPS).tobytes())
            if f % 150 == 0:
                print(f"frames {f}/{n}", flush=True)
    finally:
        proc.stdin.close()
    if proc.wait() != 0:
        raise RuntimeError("ffmpeg failed")
    print(out_path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", action="store_true")
    ap.add_argument("--render", action="store_true")
    ap.add_argument("--at", type=float, default=None)
    args = ap.parse_args()
    ensure_assets()
    if args.preview:
        preview()
    if args.at is not None:
        init_timeline()
        im = frame(args.at)
        out = HERE / f"frame-{args.at:.1f}.jpg"
        im.save(out, quality=92)
        print(out)
    if args.render:
        render()


if __name__ == "__main__":
    main()
