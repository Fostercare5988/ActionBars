"""The ActionBars minimap icon: three bars of buttons, the middle one lit (the profile in use).

Run from the addon folder: python -B .dev/make_icon.py media/ActionBars-Icon.tga [preview folder]
(Pillow). It writes a 64x64 32-bit TGA, as the 1.12 client reads; with a
preview folder, two enlarged PNGs to look at."""
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 256  # drawn at 4x, saved at 64x64
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# Dark round backdrop, so the icon reads on any minimap.
d.ellipse((6, 6, S - 6, S - 6), fill=(12, 10, 8, 235))

ORANGE, ORANGE_HI = (255, 158, 56), (255, 214, 150)
DIM, DIM_HI = (120, 92, 66), (170, 140, 110)
size, gap = 48, 10
total = 3 * size + 2 * gap
x0 = (S - total) // 2
for row in range(3):
    lit = row == 1
    y = (S - total) // 2 + row * (size + gap)
    for col in range(3):
        x = x0 + col * (size + gap)
        base, hi = (ORANGE, ORANGE_HI) if lit else (DIM, DIM_HI)
        d.rectangle((x - 3, y - 3, x + size + 3, y + size + 3), fill=(0, 0, 0, 255))  # button frame
        d.rectangle((x, y, x + size, y + size), fill=base)
        d.rectangle((x + 5, y + 5, x + size - 5, y + 14), fill=hi)  # top shine
        d.rectangle((x, y + size - 10, x + size, y + size), fill=tuple(int(c * 0.7) for c in base))

# A soft glow behind the lit bar.
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
y = (S - total) // 2 + size + gap
gd.rectangle((x0 - 14, y - 14, x0 + total + 14, y + size + 14), fill=(255, 158, 56, 110))
glow = glow.filter(ImageFilter.GaussianBlur(10))
out = Image.alpha_composite(glow, img)
# Keep the glow inside the round backdrop.
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).ellipse((6, 6, S - 6, S - 6), fill=255)
out.putalpha(Image.composite(out.getchannel("A"), Image.new("L", (S, S), 0), mask))

small = out.resize((64, 64), Image.LANCZOS)
small.save(sys.argv[1])
if len(sys.argv) < 3:
    sys.exit()
from pathlib import Path
out_dir = Path(sys.argv[2])
small.resize((256, 256), Image.NEAREST).save(out_dir / "preview_big.png")
# What the minimap shows: 20x20 on a grey map.
bg = Image.new("RGBA", (40, 40), (90, 110, 80, 255))
bg.alpha_composite(small.resize((20, 20), Image.LANCZOS), (10, 10))
bg.resize((160, 160), Image.NEAREST).save(out_dir / "preview_minimap.png")
