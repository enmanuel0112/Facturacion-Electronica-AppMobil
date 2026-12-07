"""Genera el icono Android de FACe. Requiere Pillow solo para regenerarlo."""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
SIZE = 1024
image = Image.new("RGB", (SIZE, SIZE), "#002852")
draw = ImageDraw.Draw(image)

# Comprobante simplificado: referencia a la facturación sin texto diminuto.
draw.rounded_rectangle((415, 108, 609, 302), radius=28, fill="#FFFFFF")
draw.rounded_rectangle((450, 152, 574, 167), radius=7, fill="#006A61")
draw.rounded_rectangle((450, 188, 574, 203), radius=7, fill="#006A61")
draw.rounded_rectangle((450, 224, 541, 239), radius=7, fill="#006A61")

# Cinco avatares simbólicos: no pretenden ser retratos de personas reales.
avatars = [
    (386, 390, "#D2F5F0", "#006A61"),
    (638, 390, "#FFFFFF", "#103B73"),
    (274, 620, "#FFFFFF", "#103B73"),
    (512, 620, "#D2F5F0", "#006A61"),
    (750, 620, "#FFFFFF", "#103B73"),
]
for x, y, background, foreground in avatars:
    radius = 103
    draw.ellipse((x-radius, y-radius, x+radius, y+radius), fill=background)
    draw.ellipse((x-32, y-57, x+32, y+7), fill=foreground)
    draw.rounded_rectangle((x-61, y+20, x+61, y+65), radius=23, fill=foreground)

destination = ROOT / "docs" / "design" / "icono" / "face-equipo.png"
image.save(destination, optimize=True)
for density, side in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
                      ("xxhdpi", 144), ("xxxhdpi", 192)):
    path = ROOT / "android" / "app" / "src" / "main" / "res" / f"mipmap-{density}" / "ic_launcher.png"
    image.resize((side, side), Image.Resampling.LANCZOS).save(path, optimize=True)
