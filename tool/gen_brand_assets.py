#!/usr/bin/env python3
"""Generate Abode-branded favicon, PWA icons, and an Open Graph share image
from the real logo geometry (green rounded square + two white wave strokes),
matching lib/.../marketing_kit.dart _MarkPainter."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

GREEN = (0x22, 0xC5, 0x5E, 255)
DARK = (0x0C, 0x0C, 0x0E, 255)
SUB = (0x88, 0x88, 0x88, 255)
TEXT = (0xF0, 0xF0, 0xEE, 255)
WEB = os.path.join(os.path.dirname(__file__), "..", "web")

# Two wave cubics on a 48x48 grid: (P0, ctrl1, ctrl2, P3), alpha
WAVES = [
    ((14, 24), (14, 24), (24, 18), (34, 24), 1.0),
    ((14, 31), (14, 31), (24, 25), (34, 31), 0.45),
]


def _cubic(p0, p1, p2, p3, n=100):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        x = u * u * u * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t * t * t * p3[0]
        y = u * u * u * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t * t * t * p3[1]
        pts.append((x, y))
    return pts


def make_mark(size, transparent=False):
    """A standalone app-icon style mark: green rounded square + white waves."""
    ss = 4
    s = size * ss
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0) if transparent else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = int(0.28 * s)
    d.rounded_rectangle([0, 0, s - 1, s - 1], radius=r, fill=GREEN)
    f = s / 48.0
    sw = max(2, s * 0.055)
    for p0, p1, p2, p3, alpha in WAVES:
        pts = _cubic(tuple(c * f for c in p0), tuple(c * f for c in p1),
                     tuple(c * f for c in p2), tuple(c * f for c in p3))
        col = (255, 255, 255, int(255 * alpha))
        d.line(pts, fill=col, width=int(sw), joint="curve")
        rr = sw / 2
        for e in (pts[0], pts[-1]):
            d.ellipse([e[0] - rr, e[1] - rr, e[0] + rr, e[1] + rr], fill=col)
    return img.resize((size, size), Image.LANCZOS)


def _font(bold, px):
    candidates = (
        ["/System/Library/Fonts/Supplemental/Arial Bold.ttf",
         "/Library/Fonts/Arial Bold.ttf",
         "/System/Library/Fonts/HelveticaNeue.ttc"]
        if bold else
        ["/System/Library/Fonts/Supplemental/Arial.ttf",
         "/Library/Fonts/Arial.ttf",
         "/System/Library/Fonts/Helvetica.ttc"]
    )
    for p in candidates:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, px)
            except Exception:
                pass
    return ImageFont.load_default()


def make_og():
    W, H = 1200, 630
    img = Image.new("RGBA", (W, H), DARK)
    d = ImageDraw.Draw(img)
    # subtle green glow top-centre
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([W // 2 - 420, -320, W // 2 + 420, 300], fill=(0x22, 0xC5, 0x5E, 46))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    img.alpha_composite(glow)

    mark = make_mark(132)
    title_f = _font(True, 92)
    tag_f = _font(False, 36)

    title = "Abode"
    tag = "Property management for everyone."

    tb = d.textbbox((0, 0), title, font=title_f)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    gb = d.textbbox((0, 0), tag, font=tag_f)
    gw = gb[2] - gb[0]

    gap1, gap2 = 34, 26
    total_h = mark.height + gap1 + th + gap2 + (gb[3] - gb[1])
    y = (H - total_h) // 2

    img.alpha_composite(mark, ((W - mark.width) // 2, y))
    y += mark.height + gap1
    d.text(((W - tw) // 2 - tb[0], y - tb[1]), title, font=title_f, fill=TEXT)
    y += th + gap2
    d.text(((W - gw) // 2 - gb[0], y - gb[1]), tag, font=tag_f, fill=SUB)
    return img.convert("RGB")


def main():
    icons = os.path.join(WEB, "icons")
    os.makedirs(icons, exist_ok=True)

    make_mark(256).save(os.path.join(WEB, "favicon.png"))
    make_mark(192).save(os.path.join(icons, "Icon-192.png"))
    make_mark(512).save(os.path.join(icons, "Icon-512.png"))
    # Maskable: our icon is already a full-bleed coloured square — ideal.
    make_mark(192).save(os.path.join(icons, "Icon-maskable-192.png"))
    make_mark(512).save(os.path.join(icons, "Icon-maskable-512.png"))
    make_og().save(os.path.join(WEB, "og-image.png"), optimize=True)
    print("Wrote favicon.png, icons/Icon-*.png, og-image.png")


if __name__ == "__main__":
    main()
