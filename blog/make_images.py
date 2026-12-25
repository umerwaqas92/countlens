#!/usr/bin/env python3
"""Generate inline diagrams for the CountLens blog articles.

Run from the repository root:
    /usr/bin/python3 blog/make_images.py
Outputs PNGs into blog/assets/ (and they get copied to the gh-pages landing assets).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = Path(__file__).resolve().parent / "assets"
OUT.mkdir(parents=True, exist_ok=True)

PJS = str(ROOT / "assets/fonts/PlusJakartaSans-Variable.ttf")
SG = str(ROOT / "assets/fonts/SpaceGrotesk-Variable.ttf")

INK = "#0B1220"
TEXT = "#33445E"
MUTED = "#5F708A"
LINE = "#DBE4F6"
SOFT = "#F4F8FF"
BLUE = "#2F6BFF"
BLUE_DARK = "#1D4ED8"
BLUE_SOFT = "#E8F0FF"
AMBER = "#FFB020"
AMBER_SOFT = "#FFF4DA"
GREEN = "#0E9F6E"
GREEN_SOFT = "#E3F7EF"
RED = "#D93036"
RED_SOFT = "#FDECEC"
WHITE = "#FFFFFF"

S = 2  # supersampling factor
W, H = 1200, 675

_font_cache = {}


def font(family, size, weight):
    key = (family, size, weight)
    if key not in _font_cache:
        f = ImageFont.truetype(family, size * S)
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
        _font_cache[key] = f
    return _font_cache[key]


def new_canvas(bg=WHITE):
    im = Image.new("RGB", (W * S, H * S), bg)
    return im, ImageDraw.Draw(im)


def rr(d, box, radius=18, fill=WHITE, outline=None, width=1.5):
    x0, y0, x1, y1 = [v * S for v in box]
    d.rounded_rectangle(
        (x0, y0, x1, y1),
        radius=radius * S,
        fill=fill,
        outline=outline,
        width=max(1, int(round(width * S))),
    )


def txt(d, xy, text, f, fill=INK, anchor="la", spacing=6):
    x, y = xy[0] * S, xy[1] * S
    d.multiline_text((x, y), text, font=f, fill=fill, anchor=anchor, spacing=spacing * S, align="left")


def wrap(d, text, f, max_w):
    max_px = max_w * S
    words = text.split()
    lines, cur = [], ""
    for w in words:
        test = (cur + " " + w).strip()
        if d.textlength(test, font=f) <= max_px or not cur:
            cur = test
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return "\n".join(lines)


def wrap_center(d, xy, text, f, max_w, fill=INK, line_h=None, anchor_x="center"):
    block = wrap(d, text, f, max_w)
    txt(d, xy, block, f, fill=fill, anchor=anchor_x, spacing=line_h or 4)


def arrow(d, x0, y0, x1, y1, color=BLUE, width=3.0, head=11):
    """Horizontal or vertical arrow in 1x coordinates."""
    d.line((x0 * S, y0 * S, x1 * S, y1 * S), fill=color, width=int(width * S))
    if abs(x1 - x0) >= abs(y1 - y0):
        sign = 1 if x1 > x0 else -1
        pts = [
            (x1 * S, y1 * S),
            ((x1 - sign * head) * S, (y1 - head * 0.62) * S),
            ((x1 - sign * head) * S, (y1 + head * 0.62) * S),
        ]
    else:
        sign = 1 if y1 > y0 else -1
        pts = [
            (x1 * S, y1 * S),
            ((x1 - head * 0.62) * S, (y1 - sign * head) * S),
            ((x1 + head * 0.62) * S, (y1 - sign * head) * S),
        ]
    d.polygon(pts, fill=color)


def dashed_round_rect(d, box, radius=18, outline=LINE, width=2, dash=12, gap=8):
    """Dashed rounded-ish rectangle (simple dashes along the four straight edges)."""
    x0, y0, x1, y1 = box
    r = radius
    col = outline
    wpx = max(1, int(round(width * S)))
    # top/bottom
    for y in (y0, y1):
        x = x0 + r
        while x < x1 - r:
            xe = min(x + dash, x1 - r)
            d.line((x * S, y * S, xe * S, y * S), fill=col, width=wpx)
            x += dash + gap
    # left/right
    for x in (x0, x1):
        y = y0 + r
        while y < y1 - r:
            ye = min(y + dash, y1 - r)
            d.line((x * S, y * S, x * S, ye * S), fill=col, width=wpx)
            y += dash + gap
    # corners
    d.arc(((x0) * S, (y0) * S, (x0 + 2 * r) * S, (y0 + 2 * r) * S), 180, 270, fill=col, width=wpx)
    d.arc(((x1 - 2 * r) * S, (y0) * S, (x1) * S, (y0 + 2 * r) * S), 270, 360, fill=col, width=wpx)
    d.arc(((x0) * S, (y1 - 2 * r) * S, (x0 + 2 * r) * S, (y1) * S), 90, 180, fill=col, width=wpx)
    d.arc(((x1 - 2 * r) * S, (y1 - 2 * r) * S, (x1) * S, (y1) * S), 0, 90, fill=col, width=wpx)


def pill(d, x, y, label, bg=BLUE_SOFT, fg=BLUE_DARK, size=15):
    f = font(PJS, size, 800)
    tw = d.textlength(label, font=f) / S
    pad_x, h = 14, size + 16
    rr(d, (x, y, x + tw + pad_x * 2, y + h), radius=h / 2, fill=bg)
    txt(d, (x + pad_x, y + h / 2 - 1.5), label, f, fill=fg, anchor="lm")
    return tw + pad_x * 2


def title_block(d, title, subtitle, badge=None):
    # soft background panel at the top
    if badge:
        bw = pill(d, 60, 40, badge)
        _ = bw
        ty = 78
    else:
        ty = 46
    txt(d, (60, ty), title, font(SG, 42, 700), fill=INK)
    txt(d, (60, ty + 60), subtitle, font(PJS, 19, 500), fill=MUTED)


def save(im, name):
    out = im.resize((W, H), Image.LANCZOS)
    path = OUT / name
    out.save(path, optimize=True)
    print("wrote", path.relative_to(ROOT), f"{path.stat().st_size // 1024} KB")


# ───────────────────────── 1. Smart Count pipeline ─────────────────────────
def smart_count_pipeline():
    im, d = new_canvas(SOFT)
    title_block(
        d,
        "How CountLens counts a photo",
        "One editable result, two engines. Smart Count runs on-device; Gemini AI Vision is optional.",
    )

    # Smart Count panel
    rr(d, (50, 138, 1150, 392), radius=22, fill=WHITE, outline=LINE, width=1.5)
    pill(d, 74, 158, "DEFAULT · ON-DEVICE", bg=BLUE_SOFT, fg=BLUE_DARK)

    # photo box
    rr(d, (74, 222, 258, 356), radius=16, fill=SOFT, outline=LINE, width=1.5)
    txt(d, (166, 250), "Camera or", font(PJS, 18, 800), fill=INK, anchor="ma")
    txt(d, (166, 276), "gallery photo", font(PJS, 18, 800), fill=INK, anchor="ma")
    txt(d, (166, 312), "any crop, any size", font(PJS, 14, 500), fill=MUTED, anchor="ma")

    # two strategy boxes
    rr(d, (318, 198, 670, 268), radius=14, fill=BLUE_SOFT, outline="#C7D9FF", width=1.4)
    txt(d, (336, 209), "Round objects  →  gradient Hough circles", font(PJS, 16, 800), fill=INK)
    txt(d, (336, 236), "pipe ends, coins, bottle caps, round timber", font(PJS, 14, 500), fill=TEXT)

    rr(d, (318, 292, 670, 362), radius=14, fill=GREEN_SOFT, outline="#BFE8D7", width=1.4)
    txt(d, (336, 303), "Scattered objects  →  Otsu + distance peaks", font(PJS, 16, 800), fill=INK)
    txt(d, (336, 330), "blueberries, tablets, beans, cardboard boxes", font(PJS, 14, 500), fill=TEXT)

    # arrows
    arrow(d, 262, 290, 312, 234)
    arrow(d, 262, 290, 312, 326)
    arrow(d, 674, 234, 742, 282)
    arrow(d, 674, 326, 742, 288)

    # result box
    rr(d, (748, 222, 1126, 356), radius=16, fill="#0B1220", outline="#0B1220")
    txt(d, (937, 246), "Numbered markers + total", font(PJS, 19, 800), fill=WHITE, anchor="ma")
    txt(d, (937, 284), "Edit by tap · zoom 5× · reset", font(PJS, 15, 500), fill="#C7D6F5", anchor="ma")
    txt(d, (937, 312), "up to 900 detections", font(PJS, 15, 700), fill="#8FB2FF", anchor="ma")

    txt(d, (82, 416), "No key, no account, no upload — works in airplane mode.", font(PJS, 14.5, 600), fill=MUTED)

    # Gemini panel
    dashed_round_rect(d, (50, 452, 1150, 618), radius=20, outline="#E3C98F", width=2)
    pill(d, 74, 470, "OPTIONAL · CLOUD", bg=AMBER_SOFT, fg="#8A5A00")
    txt(d, (76, 516), "AI Vision · Gemini", font(SG, 22, 700), fill=INK)
    txt(d, (76, 552), "Great for mixed or unusual objects", font(PJS, 15, 500), fill=MUTED)
    arrow(d, 372, 530, 430, 530, color="#D69A1E")
    rr(d, (438, 494, 822, 590), radius=14, fill="#FFFBF2", outline="#F0DDB4", width=1.4)
    txt(d, (630, 506), "Strict JSON markers, temperature 0", font(PJS, 15.5, 800), fill=INK, anchor="ma")
    txt(d, (630, 534), "gemini-2.5-flash → gemini-2.0-flash", font(PJS, 14, 500), fill=TEXT, anchor="ma")
    txt(d, (630, 558), "max 300 markers, own Google AI Studio key", font(PJS, 14, 500), fill=TEXT, anchor="ma")
    arrow(d, 826, 540, 876, 540, color="#D69A1E")
    txt(d, (900, 520), "Falls back to", font(PJS, 15, 800), fill=INK)
    txt(d, (900, 543), "Smart Count if the", font(PJS, 15, 600), fill=TEXT)
    txt(d, (900, 564), "key is missing or fails", font(PJS, 15, 600), fill=TEXT)

    txt(d, (60, 636), "Optional Gemini usage may add API costs on top of the CountLens purchase.", font(PJS, 13.5, 500), fill=MUTED)
    save(im, "smart-count-pipeline.png")


# ───────────────────────── 2. API key security ─────────────────────────
def api_key_security():
    im, d = new_canvas(SOFT)
    title_block(
        d,
        "Where the Gemini API key lives",
        "Stored in platform secure storage through flutter_secure_storage — never in SharedPreferences.",
    )

    # source box
    rr(d, (60, 176, 300, 336), radius=18, fill=WHITE, outline=LINE, width=1.5)
    pill(d, 82, 194, "SETTINGS", bg=BLUE_SOFT, fg=BLUE_DARK, size=13)
    txt(d, (82, 242), "Gemini API key", font(PJS, 21, 800), fill=INK)
    txt(d, (82, 276), "Pasted by the buyer.", font(PJS, 15, 500), fill=MUTED)
    txt(d, (82, 299), "Optional — Smart Count", font(PJS, 15, 500), fill=MUTED)
    txt(d, (82, 320), "works without it.", font(PJS, 15, 500), fill=MUTED)

    arrow(d, 306, 256, 356, 256, width=3.5)

    # secure store box
    rr(d, (364, 176, 704, 336), radius=18, fill=BLUE_DARK, outline=BLUE_DARK)
    txt(d, (534, 198), "SecureKeyStore", font(SG, 24, 700), fill=WHITE, anchor="ma")
    txt(d, (534, 236), "flutter_secure_storage", font(PJS, 17, 700), fill="#CFE0FF", anchor="ma")
    txt(d, (534, 270), "Key: countlens.geminiKey", font(PJS, 14.5, 500), fill="#DCE7FF", anchor="ma")
    txt(d, (534, 298), "Written only when the buyer saves a key", font(PJS, 13.5, 500), fill="#B8CDFF", anchor="ma")

    # platform targets
    arrow(d, 708, 226, 752, 206, width=3)
    arrow(d, 708, 286, 752, 306, width=3)

    rr(d, (760, 166, 1136, 244), radius=14, fill=WHITE, outline=LINE, width=1.5)
    txt(d, (782, 178), "Android  ·  Keystore", font(PJS, 17, 800), fill=INK)
    txt(d, (782, 204), "AES-GCM encryption, RSA-OAEP key wrap", font(PJS, 14.5, 500), fill=TEXT)

    rr(d, (760, 268, 1136, 346), radius=14, fill=WHITE, outline=LINE, width=1.5)
    txt(d, (782, 280), "iOS  ·  Keychain", font(PJS, 17, 800), fill=INK)
    txt(d, (782, 306), "first_unlock_this_device accessibility", font(PJS, 14.5, 500), fill=TEXT)

    # never panel
    rr(d, (60, 382, 1136, 500), radius=18, fill=RED_SOFT, outline="#F4C4C4", width=1.5)
    pill(d, 84, 402, "NEVER", bg=RED, fg=WHITE, size=13)
    txt(d, (178, 402), "SharedPreferences", font(PJS, 21, 800), fill=RED)
    txt(d, (84, 448), "No API key is saved here. On startup CountLens also removes any legacy plaintext copy older versions left behind.", font(PJS, 15.5, 600), fill="#6B2326")

    # footer note
    txt(d, (60, 532), "When AI Vision runs, the key is sent only to Google's Gemini API over HTTPS — not to the app author.", font(PJS, 16, 700), fill=INK)
    txt(d, (60, 570), "Unit test coverage: settings_controller_test.dart proves the key never lands in SharedPreferences.", font(PJS, 14.5, 500), fill=MUTED)
    save(im, "api-key-security.png")


# ───────────────────────── 3. Codebase map ─────────────────────────
def codebase_map():
    im, d = new_canvas(SOFT)
    title_block(
        d,
        "Inside the CountLens codebase",
        "Thin screens, focused controllers and pure-Dart services — easy to read and customize.",
    )

    cols = [
        (
            "SCREENS",
            "UI only",
            BLUE_SOFT,
            BLUE_DARK,
            ["Onboarding", "Home & category grid", "Model library / picker", "Camera (one-screen flow)", "Result editing", "History & search", "Settings"],
        ),
        (
            "CONTROLLERS",
            "Camera & count state",
            "#EAF0FF",
            BLUE_DARK,
            [
                "CameraSessionController",
                "  camera lifecycle",
                "  flash / torch modes",
                "  live-count loop",
                "CountSessionController",
                "  markers & manual edits",
                "  notes, save, share",
            ],
        ),
        (
            "SERVICES",
            "Engines & platform glue",
            GREEN_SOFT,
            "#0B7A55",
            [
                "CountingService",
                "  crop + exclude masks",
                "  engine choice / fallback",
                "LocalCountingEngine",
                "GeminiCountingEngine",
                "SettingsController",
                "SecureKeyStore",
                "HistoryController",
                "ImageUtils",
            ],
        ),
        (
            "MODELS & DATA",
            "Plain Dart types",
            AMBER_SOFT,
            "#8A5A00",
            [
                "CountModel",
                "  38 presets · 7 categories",
                "  strategy per preset",
                "Detection",
                "CountRecord",
                "MaskStroke",
                "CountNotesResult",
                "model_catalog.dart",
            ],
        ),
    ]

    x = 50
    cw, gap = 260, 18
    for head, sub, bg, fg, items in cols:
        rr(d, (x, 156, x + cw, 552), radius=18, fill=WHITE, outline=LINE, width=1.5)
        rr(d, (x, 156, x + cw, 212), radius=18, fill=bg)
        # square off bottom corners of the header strip
        d.rectangle((x * S, (212 - 18) * S, (x + cw) * S, 212 * S), fill=bg)
        txt(d, (x + 16, 168), head, font(PJS, 15, 800), fill=fg)
        txt(d, (x + 16, 189), sub, font(PJS, 12.5, 600), fill=TEXT)
        y = 228
        for it in items:
            is_child = it.startswith("  ")
            label = it.strip()
            if is_child:
                txt(d, (x + 32, y), "• " + label, font(PJS, 12.8, 500), fill=MUTED)
                y += 23
            else:
                fill = INK
                size = 14.2
                weight = 700
                # long parent names shrink slightly to fit
                fnt = font(PJS, size, weight)
                while d.textlength(label, font=fnt) / S > cw - 34 and size > 10:
                    size -= 0.5
                    fnt = font(PJS, size, weight)
                txt(d, (x + 16, y), label, fnt, fill=fill)
                y += 28
        x += cw + gap

    # footer chips
    chips = ["Android · iOS · Web", "Flutter 3.41+ / Dart 3.11", "8/8 tests passing", "flutter analyze: clean"]
    cx = 50
    for c in chips:
        w = pill(d, cx, 584, c, bg=WHITE, fg=TEXT, size=14.5)
        # outline pill
        cx += w + 10
    save(im, "countlens-codebase-map.png")


# ───────────────────────── 4. CodeCanyon timeline ─────────────────────────
def codecanyon_timeline():
    im, d = new_canvas(SOFT)
    title_block(
        d,
        "CountLens on CodeCanyon: submission → approval",
        "Submitted as v1.0.0, soft-rejected once, fixed and resubmitted as v1.0.1+2, approved 23 Dec 2026.",
    )

    steps = [
        (
            "1",
            "FIRST SUBMISSION",
            "v1.0.0",
            ["Working Flutter app", "8 preview slides at 1400×900", "Gemini key in SharedPreferences", "Title without “AI”"],
            BLUE_SOFT,
            BLUE_DARK,
        ),
        (
            "2",
            "SOFT REJECTED",
            "Reviewer feedback",
            ["Break up giant camera screen", "Move API key to secure storage", "Slides must be 1280×720", "Disclose optional Gemini costs", "Match title to AI features"],
            RED_SOFT,
            RED,
        ),
        (
            "3",
            "RESUBMITTED",
            "v1.0.1+2 · 21 Dec",
            ["Controllers + split widgets", "flutter_secure_storage", "8 slides at 1280×720", "Cost notice in description & app", "Title: CountLens | Flutter AI Object Counting App"],
            AMBER_SOFT,
            "#8A5A00",
        ),
        (
            "4",
            "APPROVED",
            "23 Dec 2026",
            ["Live on CodeCanyon", "Regular License $18", "Source + docs + slides in the ZIP", "All 14 screenshots in the listing"],
            GREEN_SOFT,
            "#0B7A55",
        ),
    ]

    # timeline spine
    d.line((92 * S, 236 * S, 92 * S, 560 * S), fill=LINE, width=5 * S)

    y = 150
    for num, head, sub, bullets, bg, fg in steps:
        # node
        d.ellipse(((92 - 21) * S, (y + 26) * S, (92 + 21) * S, (y + 68) * S), fill=fg)
        txt(d, (92, y + 46), num, font(SG, 21, 700), fill=WHITE, anchor="mm")
        # card
        rr(d, (136, y, 1150, y + 112), radius=16, fill=WHITE, outline=LINE, width=1.5)
        rr(d, (136, y, 350, y + 112), radius=16, fill=bg)
        d.rectangle((334 * S, y * S, 350 * S, (y + 112) * S), fill=bg)
        txt(d, (152, y + 18), head, font(PJS, 13, 800), fill=fg)
        txt(d, (152, y + 42), sub, font(SG, 20, 700), fill=INK)
        # bullets as two columns
        col_x = [372, 766]
        per_col = 3 if len(bullets) > 4 else 3
        for i, b in enumerate(bullets):
            col = i // per_col
            row = i % per_col
            bx = col_x[min(col, 1)]
            by = y + 16 + row * 29
            d.ellipse(((bx) * S, (by + 8) * S, (bx + 7) * S, (by + 15) * S), fill=fg)
            fnt = font(PJS, 14.2, 600 if col == 0 else 600)
            label = b
            while d.textlength(label, font=fnt) / S > 366 and len(label) > 8:
                label = label[:-2]
            txt(d, (bx + 14, by), label, fnt, fill=TEXT)
        y += 126

    save(im, "codecanyon-approval-timeline.png")


if __name__ == "__main__":
    smart_count_pipeline()
    api_key_security()
    codebase_map()
    codecanyon_timeline()
