#!/usr/bin/env python3
"""Build a full-screen Plymouth splash from the exact DevNode01 branding artwork."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

source = Path("/usr/share/plymouth/themes/devnode01/devnode01-boot-branding.webp")
output = Path("/usr/share/plymouth/themes/devnode01/splash.png")
output.parent.mkdir(parents=True, exist_ok=True)
size = (1920, 1080)
with Image.open(source) as original:
    artwork = ImageOps.fit(original.convert("RGB"), size, method=Image.Resampling.LANCZOS, centering=(0.5, 0.5))
image = artwork.convert("RGBA")
draw = ImageDraw.Draw(image, "RGBA")
font_candidates = (
    "/usr/share/fonts/TTF/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
)
font_path = next((p for p in font_candidates if Path(p).is_file()), None)
font = ImageFont.truetype(font_path, 34) if font_path else ImageFont.load_default()
label = "DevNode01 OS Loading"
box = draw.textbbox((0, 0), label, font=font)
x = (size[0] - (box[2] - box[0])) // 2
y = 900
# Subtle dark backing keeps the loading label legible over the artwork's wave.
draw.rounded_rectangle((x-34, y-18, x+(box[2]-box[0])+34, y+58), radius=16, fill=(2, 12, 28, 155), outline=(0, 205, 235, 105), width=1)
draw.text((x, y), label, font=font, fill=(235, 251, 255, 255), stroke_width=1, stroke_fill=(0, 15, 30, 180))
draw.rounded_rectangle((size[0]//2-76, y+52, size[0]//2+76, y+56), radius=2, fill=(0, 220, 245, 230))
image.convert("RGB").save(output, "PNG", optimize=True)
