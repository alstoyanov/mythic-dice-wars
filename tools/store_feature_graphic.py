"""Makes the Google Play graphics in store/ from the key art.

    python tools/store_feature_graphic.py

store/feature_graphic_1024x500.png: assets/branding/key_art.jpg cut to 1024x500, the title in the starry
sky between Zeus and Odin, in the Greek realm's title font (Forum), gold on a soft dark glow.
store/icon_512.png: the app icon's painting (ICON_SOURCE, the generated key/icon.jpg) cut inside its painted
rounded square, full-square: Google Play rounds the corners itself. Without the painting, the rounded
assets/branding/icon.png is cut the same way.
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
OUT = os.path.join(ROOT, "store")
W, H = 1024, 500

os.makedirs(OUT, exist_ok=True)
art = Image.open(os.path.join(ROOT, "assets", "branding", "key_art.jpg")).convert("RGB")
crop_h = round(art.width * H / W)  # the full width, cut to the graphic's shape
top = 40
img = art.crop((0, top, art.width, top + crop_h)).resize((W, H), Image.LANCZOS)

font = ImageFont.truetype(os.path.join(ROOT, "assets", "themes", "greek", "Forum-Regular.ttf"), 74)
title = "Mythic Dice Wars"
box = ImageDraw.Draw(img).textbbox((0, 0), title, font=font)
x = (W - (box[2] - box[0])) // 2 - box[0]
y = 26 - box[1]
# a soft dark glow behind the letters, so they read over the sky
glow = Image.new("L", (W, H), 0)
ImageDraw.Draw(glow).text((x, y), title, font=font, fill=255, stroke_width=10, stroke_fill=255)
glow = glow.filter(ImageFilter.GaussianBlur(12))
img = Image.composite(Image.new("RGB", (W, H), (12, 8, 20)), img, glow.point(lambda v: int(v * 0.75)))
draw = ImageDraw.Draw(img)
draw.text((x + 3, y + 3), title, font=font, fill=(20, 12, 6))
draw.text((x, y), title, font=font, fill=(240, 200, 110), stroke_width=1, stroke_fill=(120, 80, 30))
img.save(os.path.join(OUT, "feature_graphic_1024x500.png"))

# The painted rounded square (tools/generated_art.py: "appicon:181,183,1867,1869,360"), cut clear of its corners
# as for the adaptive launcher icon (an inset of 0.32 × the corner radius).
ICON_SOURCE = "D:/assets/images/dice-wars/done/key/icon.jpg"
x0, y0, x1, y1, r = 181, 183, 1867, 1869, 360
inset = round(r * 0.32)
if os.path.exists(ICON_SOURCE):
    icon = Image.open(ICON_SOURCE).convert("RGB").crop((x0 + inset, y0 + inset, x1 - inset, y1 - inset))
else:
    small = Image.open(os.path.join(ROOT, "assets", "branding", "icon.png")).convert("RGB")
    k = small.width / (x1 - x0)
    icon = small.crop((round(inset * k), round(inset * k), small.width - round(inset * k), small.height - round(inset * k)))
icon.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "icon_512.png"), optimize=True)
print("store/feature_graphic_1024x500.png, store/icon_512.png")
