#!/usr/bin/env python3
"""Build Google Play store assets for CountLens.

Outputs (all RGB unless noted):
  play_store/icon-512.png
  play_store/feature-graphic-1024x500.png
  play_store/screenshots/01..08-*.png   (1080x1920)

Sources are the real app screens in play_store/screens/ (captured from the
Android build) plus the app's own icon and fonts.
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent
SCREENS = ROOT / "screens"
OUT = ROOT / "screenshots"
OUT.mkdir(parents=True, exist_ok=True)

JAKARTA = REPO / "assets/fonts/PlusJakartaSans-Variable.ttf"
GROTESK = REPO / "assets/fonts/SpaceGrotesk-Variable.ttf"
ICON = REPO / "assets/branding/app_icon.png"

BG_TOP = (255, 255, 255)
BG_BOTTOM = (230, 240, 255)
WHITE = (9, 23, 48)
MUTED = (72, 91, 124)
ACCENT_A = (47, 107, 255)
ACCENT_B = (29, 78, 216)
PILL_BG = (47, 107, 255)
PILL_BORDER = (47, 107, 255)
PILL_TEXT = (255, 255, 255)
FEATURE_PILL_BG = (234, 242, 255)
FEATURE_PILL_BORDER = (186, 211, 255)
FEATURE_PILL_TEXT = (24, 70, 176)


def font(path: Path, size: int, weight: int) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(str(path), size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def vertical_gradient(size, top, bottom) -> Image.Image:
    w, h = size
    grad = Image.linear_gradient("L").resize((w, h), Image.LANCZOS)
    return ImageOps.colorize(grad, top, bottom).convert("RGBA")


_RADIAL_FALLOFF = None


def _radial_falloff() -> Image.Image:
    """White centre fading smoothly to black at the edge and corners."""
    global _RADIAL_FALLOFF
    if _RADIAL_FALLOFF is None:
        size = 256
        img = Image.new("L", (size, size), 0)
        px = img.load()
        for y in range(size):
            for x in range(size):
                dx = (x + 0.5) / size * 2 - 1
                dy = (y + 0.5) / size * 2 - 1
                d = min(1.0, math.hypot(dx, dy))
                v = 1.0 - d
                px[x, y] = int(255 * v * v * (3 - 2 * v))
        _RADIAL_FALLOFF = img
    return _RADIAL_FALLOFF


def add_glow(base: Image.Image, center, radius: int, color, max_alpha: int) -> None:
    g = _radial_falloff().resize((radius * 2, radius * 2), Image.LANCZOS)
    g = g.point(lambda p: int(p * max_alpha / 255))
    mask = Image.new("L", base.size, 0)
    mask.paste(g, (center[0] - radius, center[1] - radius))
    layer = Image.new("RGBA", base.size, color + (0,))
    layer.putalpha(mask)
    base.alpha_composite(layer)


def add_dots(base: Image.Image, step=46, r=1, alpha=22, color=(37, 99, 235)) -> None:
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = base.size
    for y in range(step, h, step):
        for x in range(step, w, step):
            d.ellipse((x - r, y - r, x + r, y + r), fill=color + (alpha,))
    base.alpha_composite(layer)


def add_rings(base: Image.Image, center, radii, alpha=20, color=(37, 99, 235)) -> None:
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for rad in radii:
        d.ellipse(
            (center[0] - rad, center[1] - rad, center[0] + rad, center[1] + rad),
            outline=color + (alpha,),
            width=2,
        )
    base.alpha_composite(layer)


def make_background(w: int, h: int) -> Image.Image:
    img = vertical_gradient((w, h), BG_TOP, BG_BOTTOM)
    add_glow(img, (w + 60, int(h * 0.05)), int(w * 0.55), (186, 214, 255), 190)
    add_glow(img, (-80, h - int(h * 0.15)), int(w * 0.55), (125, 211, 252), 85)
    add_glow(img, (w - 90, h - 80), int(w * 0.45), (191, 219, 254), 120)
    add_rings(img, (w - 60, 40), (300, 380, 470), alpha=24)
    add_rings(img, (70, h - 20), (270, 350), alpha=18)
    add_dots(img, step=46, r=1, alpha=18)
    return img


def rounded_mask(size, radius, ss=4) -> Image.Image:
    w, h = size
    big = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(big).rounded_rectangle(
        (0, 0, w * ss - 1, h * ss - 1), radius=radius * ss, fill=255
    )
    return big.resize((w, h), Image.LANCZOS)


def paste_rounded(base: Image.Image, src: Image.Image, xy, radius=None, mask=None) -> None:
    if mask is None:
        mask = rounded_mask(src.size, radius or 0)
    base.paste(src, xy, mask)


def gradient_line(img: Image.Image, x: float, y: float, text: str, fnt, c1, c2) -> None:
    """Draw text filled with a left-to-right gradient, anchored top-left."""
    l, t, r, b = ImageDraw.Draw(img).textbbox((0, 0), text, font=fnt)
    w, h = r - l, b - t
    pad = 12
    mask = Image.new("L", (w + pad * 2, h + pad * 2), 0)
    ImageDraw.Draw(mask).text((pad - l, pad - t), text, font=fnt, fill=255)
    strip = Image.new("L", (w + pad * 2, 1))
    strip.putdata([int(255 * i / (w + pad * 2 - 1)) for i in range(w + pad * 2)])
    grad = ImageOps.colorize(strip.resize((w + pad * 2, h + pad * 2)), c1, c2)
    img.paste(grad, (int(x + l - pad), int(y + t - pad)), mask)


def draw_brand_row(img: Image.Image, x: int, y: int, icon_size: int, title_size: int, pill=True) -> None:
    icon = Image.open(ICON).convert("RGBA").resize((icon_size, icon_size), Image.LANCZOS)
    img.alpha_composite(icon, (x, y))
    d = ImageDraw.Draw(img)
    title_font = font(JAKARTA, title_size, 700)
    d.text((x + icon_size + 16, y + icon_size // 2), "CountLens", font=title_font, fill=WHITE, anchor="lm")
    if not pill:
        return
    pill_font = font(GROTESK, 19, 600)
    label = "AI OBJECT COUNTER"
    tb = d.textbbox((0, 0), label, font=pill_font)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    pw, ph = tw + 44, 42
    px, py = img.width - 64 - pw, y + (icon_size - ph) // 2
    d.rounded_rectangle((px, py, px + pw, py + ph), radius=ph // 2, fill=PILL_BG, outline=PILL_BORDER, width=2)
    d.text((px + pw // 2, py + ph // 2 - 1), label, font=pill_font, fill=PILL_TEXT, anchor="mm")


def make_phone(screen_path: Path, raw=False) -> Image.Image:
    """Return a 644x1312 RGBA phone mockup with the app screen inside."""
    W, H = 644, 1312
    pad = 14
    iw, ih = W - pad * 2, H - pad * 2

    shot = Image.open(screen_path).convert("RGB")
    if raw or shot.size != (1080, 2400):
        # Fill the content area edge to edge (scale to cover, centre-crop).
        scale = max(iw / shot.width, ih / shot.height)
        nw, nh = round(shot.width * scale), round(shot.height * scale)
        shot = shot.resize((nw, nh), Image.LANCZOS)
        left, top = (nw - iw) // 2, (nh - ih) // 2
        content = shot.crop((left, top, left + iw, top + ih))
    else:
        # Trim the Android status bar and gesture bar so the UI fills the frame.
        shot = shot.crop((0, 96, 1080, 2346))
        content = shot.resize((iw, ih), Image.LANCZOS)

    ss = 2
    Wb, Hb = W * ss, H * ss
    big = Image.new("RGBA", (Wb, Hb), (0, 0, 0, 0))

    # Side buttons (behind the body).
    d = ImageDraw.Draw(big)
    d.rounded_rectangle((Wb - 5 * ss, 310 * ss, Wb + ss, 430 * ss), radius=3 * ss, fill=(46, 60, 86, 255))
    d.rounded_rectangle((-ss, 250 * ss, 5 * ss, 350 * ss), radius=3 * ss, fill=(46, 60, 86, 255))
    d.rounded_rectangle((-ss, 380 * ss, 5 * ss, 500 * ss), radius=3 * ss, fill=(46, 60, 86, 255))

    # Body: outer metallic rim, dark bezel.
    d.rounded_rectangle((0, 0, Wb - 1, Hb - 1), radius=64 * ss, fill=(30, 43, 66, 255))
    d.rounded_rectangle((3 * ss, 3 * ss, Wb - 3 * ss - 1, Hb - 3 * ss - 1), radius=61 * ss, fill=(7, 11, 20, 255))
    d.rounded_rectangle((8 * ss, 8 * ss, Wb - 8 * ss - 1, Hb - 8 * ss - 1), radius=56 * ss, fill=(2, 4, 9, 255))

    # Screen.
    screen_big = content.convert("RGBA").resize((iw * ss, ih * ss), Image.LANCZOS)
    screen_mask_big = Image.new("L", (iw * ss, ih * ss), 0)
    ImageDraw.Draw(screen_mask_big).rounded_rectangle(
        (0, 0, iw * ss - 1, ih * ss - 1), radius=47 * ss, fill=255
    )
    big.paste(screen_big, (pad * ss, pad * ss), screen_mask_big)

    # Thin inner highlight along the top edge of the glass.
    d.rounded_rectangle(
        (pad * ss, pad * ss, Wb - pad * ss - 1, Hb - pad * ss - 1),
        radius=47 * ss,
        outline=(115, 146, 196, 65),
        width=2 * ss,
    )

    # Camera punch-hole (skipped for the raw camera capture, whose header
    # already uses the top-centre space for the model selector).
    if not raw:
        cx, cy, cr = Wb // 2, (pad + 17) * ss, 7 * ss
        d.ellipse((cx - cr, cy - cr, cx + cr, cy + cr), fill=(0, 0, 0, 255))

    return big.resize((W, H), Image.LANCZOS)


def add_phone_shadow(base: Image.Image, xy, size=(644, 1312)) -> None:
    x, y = xy
    w, h = size
    # Soft ambient shadow.
    sh = Image.new("L", base.size, 0)
    ImageDraw.Draw(sh).rounded_rectangle((x, y + 24, x + w, y + h + 24), radius=70, fill=150)
    sh = sh.filter(ImageFilter.GaussianBlur(36))
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    layer.putalpha(sh)
    base.alpha_composite(layer)
    # Blue halo so the dark device lifts off the light background.
    add_glow(base, (base.width // 2, y + h // 2), 540, (37, 99, 235), 80)


SCREENSHOTS = [
    dict(
        out="01-count-objects-with-ai.png",
        src="result-blueberries.png",
        raw=False,
        line1="Count Objects",
        line2="With AI",
        sub="Real photo. Numbered markers. Instant total.",
    ),
    dict(
        out="02-count-pipes-bricks-more.png",
        src="result-steel-pipes.png",
        raw=False,
        line1="Count Pipes,",
        line2="Bricks & More",
        sub="Construction models built for real job sites.",
    ),
    dict(
        out="03-38-smart-counting-models.png",
        src="model-library.png",
        raw=False,
        line1="38 Smart",
        line2="Counting Models",
        sub="Seven categories. A tuned model for every job.",
    ),
    dict(
        out="04-snap-scan-count.png",
        src="live-camera.png",
        raw=True,
        line1="Snap. Scan.",
        line2="Count.",
        sub="Frame it, tap the shutter, get your total.",
    ),
    dict(
        out="05-see-every-detected-item.png",
        src="result-coins.png",
        raw=False,
        line1="See Every",
        line2="Detected Item",
        sub="Numbered markers make results easy to verify.",
    ),
    dict(
        out="06-built-for-everyday-counting.png",
        src="home.png",
        raw=False,
        line1="Built for",
        line2="Everyday Counting",
        sub="Pipes at work. Coins, produce and more at home.",
    ),
    dict(
        out="07-keep-track-of-your-counts.png",
        src="history.png",
        raw=False,
        line1="Keep Track of",
        line2="Your Counts",
        sub="Searchable history with every saved result.",
    ),
    dict(
        out="08-ai-vision-for-more-objects.png",
        src="ai-vision-settings.png",
        raw=False,
        line1="AI Vision for",
        line2="More Objects",
        sub="Bring your own Gemini key for unusual items.",
    ),
]


def build_screenshot(spec) -> Path:
    W, H = 1080, 1920
    img = make_background(W, H)

    draw_brand_row(img, x=64, y=58, icon_size=58, title_size=36)

    hf = font(JAKARTA, 84, 800)
    sf = font(JAKARTA, 30, 500)
    d = ImageDraw.Draw(img)
    d.text((62, 160), spec["line1"], font=hf, fill=WHITE)
    gradient_line(img, 62, 258, spec["line2"], hf, ACCENT_A, ACCENT_B)
    d.text((66, 394), spec["sub"], font=sf, fill=MUTED)

    phone = make_phone(SCREENS / spec["src"], raw=spec["raw"])
    px, py = (W - phone.width) // 2, 528
    add_phone_shadow(img, (px, py), phone.size)
    img.alpha_composite(phone, (px, py))

    out = OUT / spec["out"]
    img.convert("RGB").save(out, "PNG", optimize=True)
    return out


def build_feature_graphic() -> Path:
    W, H = 1024, 500
    img = make_background(W, H)
    # Brighter right-side glow behind the phone.
    add_glow(img, (842, 260), 310, (147, 197, 253), 170)
    d = ImageDraw.Draw(img)

    draw_brand_row(img, x=56, y=36, icon_size=54, title_size=32, pill=False)

    hf = font(JAKARTA, 58, 800)
    d.text((54, 112), "Count anything", font=hf, fill=WHITE)
    gradient_line(img, 54, 178, "in one shot.", hf, ACCENT_A, ACCENT_B)

    sf = font(JAKARTA, 21, 500)
    d.text((58, 260), "AI object counter for pipes, bricks, timber,", font=sf, fill=MUTED)
    d.text((58, 290), "inventory and everyday items.", font=sf, fill=MUTED)

    # Feature pills.
    pf = font(GROTESK, 17, 600)
    x = 56
    for label in ("38 COUNTING MODELS", "7 CATEGORIES", "AI VISION"):
        tb = d.textbbox((0, 0), label, font=pf)
        pw = (tb[2] - tb[0]) + 34
        d.rounded_rectangle(
            (x, 356, x + pw, 398),
            radius=21,
            fill=FEATURE_PILL_BG,
            outline=FEATURE_PILL_BORDER,
            width=2,
        )
        d.text((x + pw // 2, 376), label, font=pf, fill=FEATURE_PILL_TEXT, anchor="mm")
        x += pw + 10

    # Tilted phone with the real pipes result.
    phone = make_phone(SCREENS / "result-steel-pipes.png")
    phone = phone.resize((245, 500), Image.LANCZOS)
    rotated = phone.rotate(-7, resample=Image.BICUBIC, expand=True)
    add_phone_shadow(img, (870 - 160, 290 - 250), (320, 500))
    rw, rh = rotated.size
    img.alpha_composite(rotated, (866 - rw // 2, 250 - rh // 2))

    out = ROOT / "feature-graphic-1024x500.png"
    img.convert("RGB").save(out, "PNG", optimize=True)
    return out


def build_icon() -> Path:
    icon = Image.open(ICON).convert("RGBA").resize((512, 512), Image.LANCZOS)
    out = ROOT / "icon-512.png"
    icon.save(out, "PNG", optimize=True)
    return out


if __name__ == "__main__":
    print(build_icon())
    print(build_feature_graphic())
    for spec in SCREENSHOTS:
        print(build_screenshot(spec))
