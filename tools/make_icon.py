"""Renders the Broker Monitor app icon and writes every platform size.

Run from the project root:  python3 tools/make_icon.py
Outputs: macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_*.png,
windows/runner/resources/app_icon.ico, and tools/icon_preview.png.
"""
from PIL import Image, ImageDraw, ImageFilter

S = 4096                 # supersampled canvas; final master is 1024
pad = int(S * 100 / 1024)  # Apple grid: 824/1024 squircle inside 1024 canvas
box = (pad, pad, S - pad, S - pad)
radius = int((S - 2 * pad) * 0.2237)

# Monochrome: near-black tile, white mark. Reads on light and dark desktops.
TILE_TOP = (46, 46, 48)
TILE_BOTTOM = (10, 10, 12)
LINE = (255, 255, 255)
EDGE = (255, 255, 255, 46)   # hairline so the tile has an edge on dark backgrounds


def vertical_gradient(size, top, bottom):
    w, h = size
    grad = Image.new("RGB", (1, h))
    px = grad.load()
    for y in range(h):
        t = y / (h - 1)
        px[0, y] = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    return grad.resize((w, h))


img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

# Soft drop shadow under the tile (macOS icons carry their own shadow).
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shadow).rounded_rectangle(
    (box[0], box[1] + S // 96, box[2], box[3] + S // 96), radius=radius, fill=(0, 0, 0, 70)
)
shadow = shadow.filter(ImageFilter.GaussianBlur(S // 110))
img.alpha_composite(shadow)

# Gradient tile clipped to a squircle-ish rounded rectangle.
tile = vertical_gradient((S, S), TILE_TOP, TILE_BOTTOM).convert("RGBA")
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle(box, radius=radius, fill=255)
tile.putalpha(mask)
img.alpha_composite(tile)

# Faint upper highlight for depth: a wide, blurred lighter band near the top.
hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(hl).ellipse(
    (box[0] - S // 6, box[1] - S // 3, box[2] + S // 6, box[1] + S // 3), fill=(255, 255, 255, 18)
)
hl = hl.filter(ImageFilter.GaussianBlur(S // 22))
# Keep the blurred highlight only inside the tile: alpha = blurred alpha AND tile mask.
hl_alpha = Image.composite(hl.split()[3], Image.new("L", (S, S), 0), mask)
hl = Image.merge("RGBA", (*Image.new("RGB", (S, S), (255, 255, 255)).split(), hl_alpha))
img.alpha_composite(hl)

# Pulse line: baseline -> beat -> baseline -> flatline ending in a dot.
draw = ImageDraw.Draw(img)
cx = S / 2
cy = S / 2 + S * 0.03
u = (S - 2 * pad) / 24          # grid unit inside the tile
w = int(S * 0.058)              # stroke width
pts = [
    (pad + 3.2 * u, cy),
    (pad + 8.0 * u, cy),
    (pad + 9.6 * u, cy - 6.4 * u),
    (pad + 11.6 * u, cy + 5.2 * u),
    (pad + 13.2 * u, cy),
    (pad + 17.6 * u, cy),
]
draw.line(pts, fill=LINE, width=w, joint="curve")
for p in (pts[0],):
    draw.ellipse((p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2), fill=LINE)

# Terminal dot: the flatline event.
dot_r = int(S * 0.082)
dx, dy = pts[-1][0] + dot_r * 0.55, cy
draw.ellipse((dx - dot_r, dy - dot_r, dx + dot_r, dy + dot_r), fill=LINE)

# Hairline edge inside the tile so it does not merge with a dark desktop.
edge = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(edge).rounded_rectangle(box, radius=radius, outline=EDGE, width=int(S * 0.006))
img.alpha_composite(edge)

master = img.resize((1024, 1024), Image.LANCZOS)
master.save("tools/icon_master_1024.png")

# Flutter in-app asset (512x512)
master.resize((512, 512), Image.LANCZOS).save("assets/app_icon.png")

# macOS asset catalog sizes (filenames already referenced by Contents.json).
for n in (16, 32, 64, 128, 256, 512, 1024):
    master.resize((n, n), Image.LANCZOS).save(
        f"macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{n}.png"
    )

# Windows: full-bleed reads better in the taskbar, so crop the transparent margin.
win = master.crop((100, 100, 924, 924)).resize((256, 256), Image.LANCZOS)
win.save(
    "windows/runner/resources/app_icon.ico",
    sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
)

# Preview sheet: sizes side by side on light and dark backgrounds.
sheet = Image.new("RGBA", (1024 + 40, 560), (0, 0, 0, 0))
for row, bg in enumerate([(245, 245, 247, 255), (30, 30, 32, 255)]):
    band = Image.new("RGBA", (sheet.width, 280), bg)
    sheet.alpha_composite(band, (0, row * 280))
    x = 24
    for n in (256, 128, 64, 32, 16):
        ic = master.resize((n, n), Image.LANCZOS)
        sheet.alpha_composite(ic, (x, row * 280 + (280 - n) // 2))
        x += n + 40
sheet.save("tools/icon_preview.png")
print("wrote icon files")
