"""Item icons for the moat game prize and the walrus trade:
assets/props/pink_shell/icon_pink_shell.png (the gold shell icon, recoloured pink)
assets/props/snacks/jawbreaker.png (16 x 16, same size as the other snacks).
Run from the repo root: python3 tools/make_moat_icons.py"""
import colorsys, os
from PIL import Image

src = Image.open('assets/props/gold_shell/icon_gold_shell.png').convert('RGBA')
out = Image.new('RGBA', src.size)
for y in range(src.height):
    for x in range(src.width):
        r, g, b, a = src.getpixel((x, y))
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        r2, g2, b2 = colorsys.hls_to_rgb(0.95, min(1, l * 1.08 + 0.04), min(1, s * 0.75))
        out.putpixel((x, y), (int(r2 * 255), int(g2 * 255), int(b2 * 255), a))
os.makedirs('assets/props/pink_shell', exist_ok=True)
out.save('assets/props/pink_shell/icon_pink_shell.png')

# a big round jawbreaker: candy stripes, a highlight, a dark outline
J = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
cols = [(240, 80, 110), (255, 200, 70), (90, 190, 240), (130, 220, 120)]
for y in range(16):
    for x in range(16):
        dx, dy = x - 7.5, y - 7.5
        d = (dx * dx + dy * dy) ** 0.5
        if d > 7.2:
            continue
        if d > 6.2:
            J.putpixel((x, y), (70, 40, 60, 255))
            continue
        band = int((dx * 0.7 + dy * 0.7 + 12) / 3) % 4
        r, g, b = cols[band]
        if dx + dy > 4:   # shade the bottom right
            r, g, b = int(r * 0.78), int(g * 0.78), int(b * 0.78)
        J.putpixel((x, y), (r, g, b, 255))
for p in [(4, 4), (5, 4), (4, 5)]:
    J.putpixel(p, (255, 255, 255, 255))
J.save('assets/props/snacks/jawbreaker.png')
print('ok')
