"""Draws the ILM launcher icon (Jugnu, idle pose) at every Android density.

Same shapes as JugnuPainter (mobile/lib/shared/widgets/jugnu.dart), drawn in
its 240-unit space. Run: python tools/gen_icon.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1] / "mobile" / "android" / "app" / "src" / "main" / "res"
SIZES = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}

CREAM = (255, 244, 222)
AUBERGINE = (43, 24, 56)
LAVENDER_LIGHT = (217, 201, 247)
LAVENDER_DEEP = (154, 128, 216)
MARIGOLD = (232, 154, 12)
BALL_LIGHT = (255, 214, 120)
ROSE = (214, 64, 110)
WHITE = (255, 255, 255)


def cubic(p0, p1, p2, p3, steps=24):
    return [
        (
            (1 - t) ** 3 * p0[0] + 3 * (1 - t) ** 2 * t * p1[0] + 3 * (1 - t) * t**2 * p2[0] + t**3 * p3[0],
            (1 - t) ** 3 * p0[1] + 3 * (1 - t) ** 2 * t * p1[1] + 3 * (1 - t) * t**2 * p2[1] + t**3 * p3[1],
        )
        for t in (i / steps for i in range(steps + 1))
    ]


def body_path():
    pts = []
    pts += cubic((120, 42), (178, 42), (202, 82), (202, 132))
    pts += [(202, 196)]
    pts += cubic((202, 196), (202, 210), (192, 216), (182, 216))
    pts += [(152, 216)]
    pts += cubic((152, 216), (146, 216), (144, 210), (140, 202))
    pts += cubic((140, 202), (136, 194), (128, 192), (120, 192))
    pts += cubic((120, 192), (112, 192), (104, 194), (100, 202))
    pts += cubic((100, 202), (96, 210), (94, 216), (88, 216))
    pts += [(58, 216)]
    pts += cubic((58, 216), (48, 216), (38, 210), (38, 196))
    pts += [(38, 132)]
    pts += cubic((38, 132), (38, 82), (62, 42), (120, 42))
    return pts


def render(size: int) -> Image.Image:
    s = 8  # supersampling
    big = size * s
    img = Image.new("RGBA", (big, big), CREAM + (255,))
    # Jugnu's 240-unit box, centred with a margin, a little lower so the
    # antenna fits.
    scale = big / 240 * 0.86
    ox = (big - 240 * scale) / 2
    oy = (big - 240 * scale) / 2 + big * 0.02

    def p(x, y):
        return (ox + x * scale, oy + y * scale)

    def oval(cx, cy, rx, ry, fill, d):
        d.ellipse([p(cx - rx, cy - ry), p(cx + rx, cy + ry)], fill=fill)

    # Antenna glow.
    glow = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    oval(129, 16, 30, 30, (255, 200, 80, 170), gd)
    glow = glow.filter(ImageFilter.GaussianBlur(big / 40))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.line([p(*q) for q in cubic((123, 46), (124, 34), (126, 26), (128, 20))], fill=LAVENDER_DEEP, width=int(8 * scale))
    oval(129, 16, 12, 12, MARIGOLD, d)
    oval(126, 12, 6, 6, BALL_LIGHT, d)

    # Body with a soft light from the top left.
    body = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.polygon([p(*q) for q in body_path()], fill=LAVENDER_DEEP)
    light = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    ld = ImageDraw.Draw(light)
    oval(100, 90, 95, 95, LAVENDER_LIGHT + (255,), ld)
    light = light.filter(ImageFilter.GaussianBlur(big / 14))
    mask = body.split()[3]
    shaded = Image.alpha_composite(body, Image.composite(light, Image.new("RGBA", (big, big)), mask))
    img.alpha_composite(shaded)

    d = ImageDraw.Draw(img)
    # Arms (idle: hanging at the sides).
    oval(44, 150, 17, 26, LAVENDER_DEEP, d)
    oval(196, 150, 17, 26, LAVENDER_DEEP, d)
    # Face window, eyes, smile, cheeks.
    oval(120, 116, 58, 42, CREAM, d)
    for x in (98, 142):
        oval(x, 112, 8.5, 11, AUBERGINE, d)
        oval(x + 3, 108, 3.2, 3.2, WHITE, d)
    smile = cubic((110, 132), (114, 140), (126, 140), (130, 132))
    d.line([p(*q) for q in smile], fill=AUBERGINE, width=int(5 * scale), joint="curve")
    oval(80, 132, 9, 5, ROSE + (90,), d)
    oval(160, 132, 9, 5, ROSE + (90,), d)
    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    for density, size in SIZES.items():
        out = ROOT / f"mipmap-{density}" / "ic_launcher.png"
        render(size).convert("RGB").save(out, optimize=True)
        print(out.relative_to(ROOT.parents[3]), size)
    preview = ROOT.parents[5] / "docs" / "content" / "app-icon.png"
    render(512).convert("RGB").save(preview, optimize=True)
    print("preview", preview.name)


if __name__ == "__main__":
    main()
