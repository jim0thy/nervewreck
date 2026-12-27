"""Turns the renders into the small WebP files the game loads. Usage: python pack.py RENDERS PROPS OUT_DIR"""
import glob
import os
import sys
import numpy as np
from PIL import Image, ImageFilter

renders, props, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)


def save(im, name, q=82):
    im.save(f'{out}/{name}.webp', quality=q, method=6, alpha_quality=85)


def halo(im, radius, gain, floor):
    """Let the bright parts bleed a little light into the air around them."""
    a = np.asarray(im).astype(np.float32) / 255
    c, al = a[..., :3], a[..., 3:]
    top = c.max(-1, keepdims=True)
    lit = c * al * np.clip((top - floor) / (1 - floor), 0, 1) * np.clip((top - c.min(-1, keepdims=True)) * 2.5 + .1, 0, 1)
    pad = Image.fromarray((lit * 255).astype(np.uint8))
    glow = np.asarray(pad.filter(ImageFilter.GaussianBlur(radius))).astype(np.float32) / 255 * gain
    na = np.clip(al + glow.max(-1, keepdims=True) * (1 - al), 0, 1)
    rgb = (c * al + glow) / np.maximum(na, 1e-3)
    return Image.fromarray((np.clip(np.concatenate([rgb, na], -1), 0, 1) * 255).astype(np.uint8), 'RGBA')


for f in sorted(glob.glob(renders + '/*.png')):
    name = os.path.basename(f)[:-4]
    im = Image.open(f)
    if name.startswith('corridor'):
        # Mist gathers towards the far door, so whatever stands in front of it reads clearly.
        a = np.asarray(im.convert('RGB')).astype(np.float32) / 255
        h, w = a.shape[:2]
        y, x = np.mgrid[0:h, 0:w]
        d = np.hypot((x / w - .5) / .42, (y / h - .5) / .36)
        mist = np.clip(1 - d, 0, 1)[..., None]**1.5 * .5
        tint = np.array([.36, .6, .66] if 'cold' in name else [.62, .13, .09])
        save(Image.fromarray(((a * (1 - mist) + tint * mist) * 255).astype(np.uint8)), name, 80)
    elif name == 'deck':
        save(im.convert('RGBA'), name, 80)
    elif name.endswith('-glow'):
        a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255
        c = a[..., :3] * a[..., 3:]
        img = Image.fromarray((c * 255).astype(np.uint8))
        c = np.clip(c + sum(np.asarray(img.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255 * g for r, g in ((8, .7), (30, .9))), 0, 1)
        al = c.max(-1, keepdims=True)
        im = Image.fromarray((np.concatenate([c / np.maximum(al, 1e-3), al], -1) * 255).astype(np.uint8), 'RGBA')
        save(im.resize((im.width // 2, im.height // 2), Image.LANCZOS), name, 75)
    else:
        im = im.convert('RGBA')
        if name == 'captain-alarm':                     # a dark coat in red light needs lifting off the dark behind it
            lut = [round(255 * (i / 255)**.68) for i in range(256)]
            im = im.point(lut * 3 + list(range(256)))
        save(im, name)
for f in sorted(glob.glob(props + '/*.png')):
    im = halo(Image.open(f).convert('RGBA'), 9, 1.1, .55)
    save(im.resize((240, 192), Image.LANCZOS), 'card-' + os.path.basename(f)[:-4])
print(sum(os.path.getsize(f) for f in glob.glob(out + '/*.webp')) // 1024, 'KB')
