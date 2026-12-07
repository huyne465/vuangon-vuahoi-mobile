"""Builds the 1024 px icon masters from the client's 512 px brand icon (LANCZOS upscale).

  python tool/make_brand_assets.py E:/vuangonvuare/screenshot-perfect/public/brand/icon-512.png

icon-1024.png        opaque, bag on #FFF0E6 (iOS icon, legacy Android)
icon-foreground.png  transparent, bag inside the adaptive-icon safe zone (Android foreground, splash)
Replace with the designer's 1024 px original before store submission.
"""
import sys
from PIL import Image

SOFT = (0xFF, 0xF0, 0xE6, 255)
SIZE = 1024


def bag_on(canvas, src, bag_height):
    bag = src.crop(src.getchannel('A').getbbox())
    w = round(bag.width * bag_height / bag.height)
    bag = bag.resize((w, bag_height), Image.LANCZOS)
    canvas.alpha_composite(bag, ((SIZE - w) // 2, (SIZE - bag_height) // 2))
    return canvas


src = Image.open(sys.argv[1]).convert('RGBA')
bag_on(Image.new('RGBA', (SIZE, SIZE), SOFT), src, 640).convert('RGB').save('assets/brand/icon-1024.png')
bag_on(Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0)), src, 520).save('assets/brand/icon-foreground.png')
