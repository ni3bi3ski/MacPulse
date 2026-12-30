
from PIL import Image, ImageDraw, ImageFilter
import os
base = os.path.join(os.path.dirname(__file__), "..", "MacPulse", "Assets.xcassets", "AppIcon.appiconset")
os.makedirs(base, exist_ok=True)

def icon(size):
    s = 1024
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(s):
        t = y / (s - 1)
        d.line([(0, y), (s, y)], fill=(int(10 + 18 * t), int(26 + 45 * t), int(48 + 62 * t), 255))
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle([40, 40, 984, 984], radius=210, fill=255)
    img.putalpha(mask)
    d = ImageDraw.Draw(img)
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([560, -120, 1180, 500], fill=(0, 220, 255, 55))
    gd.ellipse([-150, 580, 420, 1150], fill=(170, 60, 255, 45))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(110)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([170, 190, 854, 834], radius=120, fill=(255, 255, 255, 18), outline=(255, 255, 255, 70), width=4)
    pts = [(210, 560), (330, 560), (390, 420), (470, 690), (550, 330), (630, 610), (700, 500), (820, 500)]
    d.line(pts, fill=(70, 235, 255, 255), width=38, joint="curve")
    for p in [(470, 690), (550, 330)]:
        d.ellipse([p[0] - 22, p[1] - 22, p[0] + 22, p[1] + 22], fill=(255, 255, 255, 230))
    return img.resize((size, size), Image.LANCZOS)

sizes = {"icon_16x16.png":16,"icon_16x16@2x.png":32,"icon_32x32.png":32,"icon_32x32@2x.png":64,"icon_128x128.png":128,"icon_128x128@2x.png":256,"icon_256x256.png":256,"icon_256x256@2x.png":512,"icon_512x512.png":512,"icon_512x512@2x.png":1024}
for name, size in sizes.items():
    icon(size).save(os.path.join(base, name))
