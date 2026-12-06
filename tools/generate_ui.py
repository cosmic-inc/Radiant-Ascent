#!/usr/bin/env python3
"""Procedural Dark-Fantasy UI Texture Generator for Radiant Ascent (cosmic.inc).

Generates textured stone/gold 9-slice panels, buttons, bars, touch controls,
crisp SVG-composited action icons, splash logo, and Android app icon into assets/ui/.
"""

import math
import os
import random
import cairosvg
from io import BytesIO
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "ui")
os.makedirs(OUT_DIR, exist_ok=True)


def make_stone_texture(w: int, h: int, base_rgb=(22, 26, 34), variance=12, seed=42) -> Image.Image:
    """Create a dark carved-stone texture with subtle grain and vertical weathering."""
    rng = random.Random(seed)
    img = Image.new("RGBA", (w, h), (*base_rgb, 255))
    px = img.load()
    for y in range(h):
        row_shift = rng.randint(-3, 3)
        for x in range(w):
            n = rng.randint(-variance, variance) + row_shift
            # Subtle horizontal strata
            strata = int(3 * math.sin(y * 0.17 + math.sin(x * 0.05)))
            r = max(0, min(255, base_rgb[0] + n + strata))
            g = max(0, min(255, base_rgb[1] + n + strata))
            b = max(0, min(255, base_rgb[2] + n + strata + 2))
            px[x, y] = (r, g, b, 255)
    return img.filter(ImageFilter.GaussianBlur(radius=0.6))


def draw_beveled_gold_frame(draw: ImageDraw.ImageDraw, w: int, h: int, thickness: int = 4,
                            light=(224, 184, 92, 255), mid=(164, 124, 48, 255), dark=(78, 56, 22, 255)):
    """Draw a metallic gold/bronze beveled border with corner accents."""
    for i in range(thickness):
        col = light if i < thickness // 2 else mid
        draw.rectangle([i, i, w - 1 - i, h - 1 - i], outline=col)
    # Bottom/right darker bevel
    for i in range(thickness):
        draw.line([(i, h - 1 - i), (w - 1 - i, h - 1 - i)], fill=dark)
        draw.line([(w - 1 - i, i), (w - 1 - i, h - 1 - i)], fill=dark)
    # Corner diamond rivets
    r = max(4, thickness + 2)
    corners = [(r + 4, r + 4), (w - r - 5, r + 4), (r + 4, h - r - 5), (w - r - 5, h - r - 5)]
    for cx, cy in corners:
        pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
        draw.polygon(pts, fill=light, outline=dark)


def render_svg_icon(svg_body: str, size: int) -> Image.Image:
    """Render an SVG string to an RGBA Pillow Image."""
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 128 128">{svg_body}</svg>'
    png_bytes = cairosvg.svg2png(bytestring=svg.encode("utf-8"), output_width=size, output_height=size)
    return Image.open(BytesIO(png_bytes)).convert("RGBA")


def load_font(size: int) -> ImageFont.ImageFont:
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def generate_panel_9slice():
    w, h = 256, 256
    img = make_stone_texture(w, h, base_rgb=(18, 22, 30), variance=10, seed=101)
    draw = ImageDraw.Draw(img)
    # Inner vignette
    for i in range(18):
        alpha = int(120 * (1.0 - i / 18.0))
        draw.rectangle([6 + i, 6 + i, w - 7 - i, h - 7 - i], outline=(6, 8, 12, alpha))
    draw_beveled_gold_frame(draw, w, h, thickness=5)
    # Subtle cyan inner hairline
    draw.rectangle([8, 8, w - 9, h - 9], outline=(64, 196, 212, 90))
    img.save(os.path.join(OUT_DIR, "panel_9slice.png"))


def generate_button(filename: str, w: int, h: int, pressed: bool = False):
    base = (14, 18, 24) if pressed else (26, 31, 42)
    img = make_stone_texture(w, h, base_rgb=base, variance=9, seed=202 if not pressed else 203)
    draw = ImageDraw.Draw(img)
    if pressed:
        draw_beveled_gold_frame(draw, w, h, thickness=4,
                                light=(120, 92, 36, 255), mid=(90, 68, 28, 255), dark=(210, 170, 84, 255))
        draw.rectangle([6, 6, w - 7, h - 7], outline=(56, 210, 230, 140))
    else:
        draw_beveled_gold_frame(draw, w, h, thickness=4)
        draw.rectangle([6, 6, w - 7, h - 7], outline=(90, 220, 235, 80))
    img.save(os.path.join(OUT_DIR, filename))


def generate_bars():
    # Bar background
    w, h = 320, 36
    bg = make_stone_texture(w, h, base_rgb=(12, 14, 20), variance=6, seed=301)
    draw = ImageDraw.Draw(bg)
    draw_beveled_gold_frame(draw, w, h, thickness=3)
    bg.save(os.path.join(OUT_DIR, "bar_bg.png"))

    # Health fill (deep crimson with metallic sheen)
    fw, fh = 308, 24
    hp = Image.new("RGBA", (fw, fh))
    px = hp.load()
    for y in range(fh):
        sheen = 1.0 - abs((y / fh) - 0.35) * 1.1
        for x in range(fw):
            r = int(145 + 75 * sheen)
            g = int(22 + 28 * sheen)
            b = int(32 + 20 * sheen)
            px[x, y] = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255)
    hp.save(os.path.join(OUT_DIR, "bar_health_fill.png"))

    # Energy fill (radiant cyan-teal)
    en = Image.new("RGBA", (fw, fh))
    px = en.load()
    for y in range(fh):
        sheen = 1.0 - abs((y / fh) - 0.35) * 1.1
        for x in range(fw):
            r = int(28 + 45 * sheen)
            g = int(155 + 85 * sheen)
            b = int(185 + 65 * sheen)
            px[x, y] = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255)
    en.save(os.path.join(OUT_DIR, "bar_energy_fill.png"))


def generate_joystick():
    # Base 200x200
    s = 200
    base = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw = ImageDraw.Draw(base)
    draw.ellipse([6, 6, s - 7, s - 7], fill=(14, 18, 26, 155), outline=(180, 145, 68, 200), width=4)
    draw.ellipse([16, 16, s - 17, s - 17], outline=(70, 210, 225, 95), width=2)
    # Compass ticks
    cx, cy = s // 2, s // 2
    for deg in (0, 90, 180, 270):
        rad = math.radians(deg)
        x1 = cx + int(math.cos(rad) * 74)
        y1 = cy + int(math.sin(rad) * 74)
        x2 = cx + int(math.cos(rad) * 88)
        y2 = cy + int(math.sin(rad) * 88)
        draw.line([(x1, y1), (x2, y2)], fill=(224, 184, 92, 210), width=3)
    base.save(os.path.join(OUT_DIR, "joystick_base.png"))

    # Knob 96x96
    ks = 96
    knob = Image.new("RGBA", (ks, ks), (0, 0, 0, 0))
    kdraw = ImageDraw.Draw(knob)
    kdraw.ellipse([4, 4, ks - 5, ks - 5], fill=(32, 38, 50, 230), outline=(224, 184, 92, 240), width=4)
    kdraw.ellipse([18, 18, ks - 19, ks - 19], fill=(55, 210, 230, 140), outline=(140, 245, 255, 220), width=2)
    knob.save(os.path.join(OUT_DIR, "joystick_knob.png"))


def generate_action_icons():
    icons = {
        "icon_attack.png": '''
            <path d="M28 98 L42 84 L88 28 L100 28 L100 40 L44 86 L30 100 Z" fill="#64F0FF" stroke="#E0B85C" stroke-width="3"/>
            <path d="M32 74 L54 96 L46 102 L26 82 Z" fill="#E0B85C"/>
        ''',
        "icon_ranged.png": '''
            <path d="M22 64 Q64 20 106 64 Q64 52 22 64 Z" fill="#64F0FF" stroke="#E0B85C" stroke-width="3"/>
            <path d="M36 78 Q64 46 92 78 Q64 68 36 78 Z" fill="#A8F8FF" opacity="0.8"/>
        ''',
        "icon_jump.png": '''
            <path d="M64 24 L98 62 L78 62 L78 102 L50 102 L50 62 L30 62 Z" fill="#E0B85C" stroke="#64F0FF" stroke-width="3"/>
        ''',
        "icon_dash.png": '''
            <path d="M20 50 L74 50 L62 34 L106 64 L62 94 L74 78 L20 78 Z" fill="#64F0FF" stroke="#E0B85C" stroke-width="3"/>
        ''',
        "icon_pause.png": '''
            <rect x="38" y="32" width="18" height="64" rx="4" fill="#E0B85C" stroke="#64F0FF" stroke-width="2"/>
            <rect x="72" y="32" width="18" height="64" rx="4" fill="#E0B85C" stroke="#64F0FF" stroke-width="2"/>
        ''',
    }
    size = 128
    for fname, svg_body in icons.items():
        medallion = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(medallion)
        draw.ellipse([4, 4, size - 5, size - 5], fill=(18, 22, 30, 210), outline=(196, 156, 68, 235), width=4)
        draw.ellipse([11, 11, size - 12, size - 12], outline=(72, 212, 230, 120), width=2)
        fg = render_svg_icon(svg_body, size)
        medallion.alpha_composite(fg)
        medallion.save(os.path.join(OUT_DIR, fname))


def generate_splash_and_title():
    # Splash logo for cosmic.inc
    w, h = 640, 240
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    emblem = render_svg_icon('''
        <circle cx="64" cy="64" r="46" fill="none" stroke="#E0B85C" stroke-width="4"/>
        <polygon points="64,14 74,54 114,64 74,74 64,114 54,74 14,64 54,54" fill="#64F0FF" opacity="0.9"/>
        <circle cx="64" cy="64" r="10" fill="#FFF3D1"/>
    ''', 112)
    img.alpha_composite(emblem, (w // 2 - 56, 16))
    draw = ImageDraw.Draw(img)
    font = load_font(44)
    text = "cosmic.inc"
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    tx = (w - tw) // 2
    draw.text((tx + 2, 148), text, font=font, fill=(0, 0, 0, 200))
    draw.text((tx, 146), text, font=font, fill=(228, 198, 124, 255))
    img.save(os.path.join(OUT_DIR, "splash_logo.png"))

    # Title banner
    tw_img, th_img = 760, 170
    timg = Image.new("RGBA", (tw_img, th_img), (0, 0, 0, 0))
    tdraw = ImageDraw.Draw(timg)
    title_font = load_font(64)
    sub_font = load_font(22)
    title = "RADIANT ASCENT"
    tb = tdraw.textbbox((0, 0), title, font=title_font)
    ttx = (tw_img - (tb[2] - tb[0])) // 2
    tdraw.text((ttx + 3, 27), title, font=title_font, fill=(8, 12, 18, 220))
    tdraw.text((ttx, 24), title, font=title_font, fill=(232, 196, 108, 255))
    tdraw.line([(120, 112), (tw_img - 120, 112)], fill=(86, 224, 240, 200), width=3)
    sub = "STAGE I  •  THE LUMINOUS WILDS"
    sb = tdraw.textbbox((0, 0), sub, font=sub_font)
    stx = (tw_img - (sb[2] - sb[0])) // 2
    tdraw.text((stx, 124), sub, font=sub_font, fill=(140, 232, 245, 230))
    timg.save(os.path.join(OUT_DIR, "title_banner.png"))


def generate_app_icon():
    size = 512
    img = make_stone_texture(size, size, base_rgb=(10, 14, 22), variance=8, seed=777)
    draw = ImageDraw.Draw(img)
    draw_beveled_gold_frame(draw, size, size, thickness=12)
    svg = render_svg_icon('''
        <circle cx="64" cy="64" r="46" fill="#0B131E" stroke="#E0B85C" stroke-width="5"/>
        <path d="M64 18 L74 78 L64 96 L54 78 Z" fill="#64F0FF" stroke="#E0B85C" stroke-width="2.5"/>
        <rect x="44" y="78" width="40" height="8" rx="3" fill="#E0B85C"/>
        <rect x="59" y="86" width="10" height="22" rx="2" fill="#9A722A"/>
    ''', 440)
    img.alpha_composite(svg, (36, 36))
    img.save(os.path.join(OUT_DIR, "app_icon.png"))


def main():
    generate_panel_9slice()
    generate_button("btn_play_normal.png", 360, 96, pressed=False)
    generate_button("btn_play_pressed.png", 360, 96, pressed=True)
    generate_button("btn_small_normal.png", 240, 72, pressed=False)
    generate_button("btn_small_pressed.png", 240, 72, pressed=True)
    generate_bars()
    generate_joystick()
    generate_action_icons()
    generate_splash_and_title()
    generate_app_icon()
    print(f"Generated UI textures in {OUT_DIR}")


if __name__ == "__main__":
    main()
