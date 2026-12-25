#!/usr/bin/env python3
"""Generate the DevNode01 Plymouth splash from the repository's official logo."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math

root = Path(__file__).resolve().parents[2]
logo_path = root / "assets" / "devnode01-logo.webp"
out = Path("/usr/share/plymouth/themes/devnode01/splash.png")
out.parent.mkdir(parents=True, exist_ok=True)
W, H = 1920, 1080
im = Image.new("RGB", (W, H), (3, 12, 27))
px = im.load()
# Deep navy gradient with a subtle cyan-lit center.
for y in range(H):
    for x in range(W):
        glow = max(0.0, 1.0 - math.sqrt(((x-W*.52)/(W*.78))**2 + ((y-H*.42)/(H*.9))**2))
        px[x,y] = (3, int(10+8*glow), int(23+24*glow))
draw = ImageDraw.Draw(im, "RGBA")
# Low-contrast digital wave field along the lower third.
for row in range(13):
    y0 = 690 + row*23
    points=[]
    for x in range(-20, W+30, 12):
        y = y0 + 34*math.sin(x/210 + row*.22) + 10*math.sin(x/57 + row*.1)
        points.append((x, y))
    draw.line(points, fill=(0, 190, 235, max(20, 85-row*4)), width=2)
for x in range(20, W, 34):
    y = 735 + 42*math.sin(x/220) + 12*math.sin(x/55)
    draw.ellipse((x-2,y-2,x+2,y+2), fill=(0,210,245,105))
logo = Image.open(logo_path).convert("RGBA")
logo.thumbnail((1180, 360), Image.Resampling.LANCZOS)
# Center logo in upper-middle with a restrained cyan halo.
lx=(W-logo.width)//2; ly=250
halo=Image.new("RGBA", logo.size, (0,0,0,0))
alpha=logo.getchannel("A").filter(ImageFilter.GaussianBlur(24))
halo.putalpha(alpha.point(lambda v: int(v*.32)))
halo_draw=Image.new("RGBA", logo.size, (0,205,245,0)); halo_draw.putalpha(halo.getchannel("A"))
im=im.convert("RGBA")
im.alpha_composite(halo_draw,(lx,ly))
im.alpha_composite(logo,(lx,ly))
draw=ImageDraw.Draw(im, "RGBA")
font_paths=[
 "/usr/share/fonts/TTF/DejaVuSans.ttf",
 "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
]
font_path=next((p for p in font_paths if Path(p).exists()), None)
font=ImageFont.truetype(font_path, 34) if font_path else ImageFont.load_default()
label="DevNode01 OS Loading"
bbox=draw.textbbox((0,0),label,font=font,stroke_width=0)
tw=bbox[2]-bbox[0]
tx=(W-tw)//2; ty=690
draw.text((tx,ty),label,font=font,fill=(225,249,255,245))
# Cyan underline.
draw.rounded_rectangle((W//2-92, ty+58, W//2+92, ty+62), radius=2, fill=(0,220,245,210))
im.convert("RGB").save(out, "PNG", optimize=True)
