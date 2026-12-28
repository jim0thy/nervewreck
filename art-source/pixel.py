"""Turns the renders into pixel art. Usage: python pixel.py RENDERS PROPS OUT_DIR

Every picture is shrunk to its real pixel size, snapped to one shared palette and given a dark outline.
Threats get four idle frames, side by side. The page shows each pixel as a whole number of screen pixels.
"""
import glob
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PALETTE = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in """
05080c 0b1219 142029 1f3140 2f4a58 47707c 6fa0a6 a5cfcd e4f6ee
140608 2e0a0c 570f10 8f1a14 cc2f1a f2562b ff8f52 ffc78f
2a1206 5a2a10 95491a cf7a24 f2ae38 ffde7a fff7d0
0a2420 14473d 23786a 46b096 93e6c4
170d2a 33184d 63277f a43fb4 e672d8 ffc0ee
1a1d40 343a78 5a66b4 95a2e6 d2dafc
0e4a6e 1b8dc0 4fd2f2 c2f8ff
""".split()]


def lab(c):
    c = np.asarray(c, float) / 255
    c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055)**2.4)
    m = c @ np.array([[.4122, .2119, .0883], [.5363, .6807, .2817], [.0514, .1074, .6300]])
    return np.cbrt(m) @ np.array([[.2105, 1.9780, .0259], [.7936, -2.4286, .7828], [-.0041, .4506, -.8087]])


LAB = lab(PALETTE)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47


# Which colours each figure may use: indexes into PALETTE. Fewer colours, cleaner shapes.
STEEL, RED, FIRE, GOLD, GREEN, PURPLE, BLUE, CYAN = [0, 2, 3, 4, 5, 6, 8], range(9, 14), range(14, 17), range(20, 24), range(24, 29), range(29, 35), range(35, 40), range(40, 44)
USES = {
    'stalker': [*STEEL, 13, *FIRE, 40, 41], 'screamer': [*STEEL, *CYAN], 'crawler': [*STEEL[:7], *RED, *FIRE, 17, 18, *GOLD[1:]],
    'bloom': [*STEEL[:7], *PURPLE], 'captain': [*STEEL, *GREEN, *GOLD, 40],
}
OWN = {'stalker': [15, 16], 'screamer': [*CYAN], 'crawler': [21, 22], 'bloom': [32, 33, 34], 'captain': [27, 28, 21]}   # the light it keeps when all else is red
# Eyes are painted on before shrinking, or they would be lost: across, up (in the model's units), size in pixels.
EYES = {
    'stalker': ('#fff7d0', [(.022, 1.463, 1.05), (.09, 1.463, 1.05)]),
    'screamer': ('#e4f6ee', [(.058, 1.358, 1.35), (-.058, 1.358, 1.35)]),
    'crawler': ('#ffde7a', [(.036, .42, 1.05), (-.036, .42, 1.05), (.092, .437, .8), (-.092, .437, .8), (0, .478, .75)]),
    'captain': ('#93e6c4', [(.04, 1.42, 1.25), (-.04, 1.42, 1.25)]),
}
# Small heads vanish at this size, so they are drawn larger: where the neck is, how wide to cut, how much bigger.
HEADS = {'stalker': (.045, 1.36, .3, 1.36), 'captain': (0, 1.355, .2, 1.2)}
# Symbols for what an attack does, each in its own colour.
MARKS = {
    'egg': ('#93e6c4', """
....###....
...#####...
..#######..
..##.####..
.##.######.
.#########.
.#########.
.#########.
..#######..
...#####...
..........."""),
    'hit': ('#ff8f52', """
..#...#...#
..#...#...#
.##..##..##
.#...#...#.
.#...#...#.
.#...#...#.
##..##..##.
#...#...#..
#...#...#..
...........
..........."""),
    'panic': ('#ffde7a', """
......##...
.....##....
....##.....
...##......
..#######..
.....###...
....###....
...###.....
...##......
..##.......
..#........"""),
    'shell': ('#a5cfcd', """
.....#.....
...#####...
.#########.
.#########.
.###...###.
.###...###.
.###...###.
..###.###..
..#######..
...#####...
.....#....."""),
    'choke': ('#4fd2f2', """
....###....
....###....
...#####...
..#######..
..#.....#..
..#######..
..#.....#..
..#######..
..#.....#..
..#######..
...#####..."""),
    'heal': ('#93e6c4', """
...........
....###....
....###....
....###....
.#########.
.#########.
.#########.
....###....
....###....
....###....
..........."""),
    'grow': ('#f2562b', """
.....#.....
....###....
...#####...
..#######..
.#########.
....###....
....###....
....###....
....###....
....###....
..........."""),
}
ICONS = {
    'fight': """
#...........#
.#...#...#.#.
.##..#...##..
..##.#.#.##..
..##.###.##..
...#######...
..#########..
..#.#####.#..
..#..###..#..
..####.####..
...##...##...
...#.....#...
.............""",
    'nest': """
.............
...#######...
..#########..
.###########.
.###########.
.#...###...#.
.#...###...#.
.#...###...#.
.#####.#####.
..####.####..
...#######...
...#.#.#.#...
...#.#.#.#...""",
    'salvage': """
.......####..
......###....
......##....#
......##...##
......#######
.....#######.
....######...
...####......
..####.......
.####........
###.#........
####.........
.##..........""",
    'airlock': """
....#####....
..#########..
.###..#..###.
.##...#...##.
##....#....##
##...###...##
#####.#.#####
##...###...##
##....#....##
.##...#...##.
.###..#..###.
..#########..
....#####....""",
    'shop': """
....#####....
..#########..
.###########.
.####...####.
####.....####
###.......###
###.......###
###.......###
####.....####
.####...####.
.###########.
..#########..
....#####....""",
    'signal': """
..#.......#..
.#..#...#..#.
#..#.....#..#
#.#..###..#.#
#.#..###..#.#
#..#.###.#..#
.#..#.#.#..#.
..#...#...#..
......#......
.....###.....
.....#.#.....
....##.##....
....#...#....""",
    'bridge': """
.............
....#####....
..####.####..
.####...####.
######.######
.###########.
.............
..#########..
.###########.
#############
...#######...
.............
.............""",
}


def snap(rgb, dither=0., use=range(len(PALETTE))):
    q = lab(rgb)
    h, w = q.shape[:2]
    if dither:
        q[..., 0] += np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] * dither
    d = ((q[:, :, None] - LAB[list(use)]) * (1, 1.5, 1.5))**2
    return np.array(PALETTE, np.uint8)[list(use)][d.sum(-1).argmin(-1)]


def shrink(im, size, light=1.25, colour=1.25, contrast=1.15):
    """Down to pixel size, keeping edges and small lights."""
    a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255
    pre = Image.fromarray((np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1) * 255).astype(np.uint8))
    s = np.asarray(pre.resize(size, Image.BOX)).astype(np.float32) / 255
    al = s[..., 3:]
    c = s[..., :3] / np.maximum(al, 1e-3)
    img = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1, 90, 0))
    c = np.asarray(img).astype(np.float32) / 255
    g = c.mean(-1, keepdims=True)
    c = np.clip(g + (c - g) * colour, 0, 1)
    c = np.clip(c * light, 0, 1)
    c = np.clip((c - .3) * contrast + .3, 0, 1)
    return c * 255, al[..., 0]


def tidy(c, solid):
    """A pixel that matches none of its eight neighbours is noise: give it the colour beside it."""
    p = np.pad(c, ((1, 1), (1, 1), (0, 0)), mode='edge').astype(int)
    same = np.zeros(c.shape[:2], int)
    for y in (0, 1, 2):
        for x in (0, 1, 2):
            if (y, x) != (1, 1):
                same += (p[y:y + c.shape[0], x:x + c.shape[1]] == c).all(-1)
    lone = (same <= 1) & solid & np.roll(solid, 1, 1)
    c[lone] = np.roll(c, 1, 1)[lone]
    return c


def eyes(im, name):
    """A bright eye in a dark socket, sized so that it survives as whole pixels."""
    if name not in EYES:
        return im
    im, d = im.copy(), None
    d = ImageDraw.Draw(im)
    unit, px = im.height / 1.7, im.height / (144 if name == 'captain' else 119)
    colour, spots = EYES[name]
    if name == 'screamer':                              # a black mouth with the light deep inside it
        for w, h, fill in ((.092, .155, '#05080c'), (.05, .105, '#1b8dc0'), (.036, .088, '#c2f8ff')):
            cx, cy = im.width / 2, im.height - 1.17 * unit
            d.ellipse((cx - w * unit, cy - h * unit, cx + w * unit, cy + h * unit), fill=fill)
        for i in range(-3, 4):
            for up in (-1, 1):
                x, y = cx + i * 3.1 * px, cy + up * (.155 - .012 * i * i) * unit
                d.polygon([(x - px, y), (x + px, y), (x, y - up * 3.4 * px)], fill='#e4f6ee')
    if name == 'captain':                               # the shadow under the peak of the cap
        d.rectangle((im.width / 2 - .105 * unit, im.height - 1.465 * unit, im.width / 2 + .105 * unit, im.height - 1.375 * unit), fill='#05080c')
    for x, z, r in spots:
        cx, cy = im.width / 2 + x * unit, im.height - z * unit
        a = (r + 1) * px
        d.ellipse((cx - a, cy - a, cx + a, cy + a), fill='#05080c')
    for x, z, r in spots:
        cx, cy = im.width / 2 + x * unit, im.height - z * unit
        a = r * px
        if name == 'crawler':
            d.ellipse((cx - a, cy - a, cx + a, cy + a), fill=colour)
        else:                                           # slanted, so it glares
            out = 1 if x > (spots[0][0] + spots[1][0]) / 2 else -1
            d.polygon([(cx + out * a * 1.3, cy - a * 1.1), (cx + out * a * 1.3, cy + a * .5), (cx - out * a, cy + a * .8), (cx - out * a, cy - a * .1)], fill=colour)
    return im


def big_head(im, name):
    if name not in HEADS:
        return im
    x, z, wide, k = HEADS[name]
    unit = im.height / 1.7
    cx, cy, w = im.width / 2 + x * unit, im.height - z * unit, wide * unit
    head = im.crop((int(cx - w), 0, int(cx + w), int(cy)))
    head = head.resize((int(head.width * k), int(head.height * k)), Image.LANCZOS)
    clear = im.copy()
    clear.paste((0, 0, 0, 0), (int(cx - w), 0, int(cx + w), int(cy)))
    layer = Image.new('RGBA', im.size)
    layer.paste(head, (int(cx - head.width / 2), int(cy + 6 - head.height)))
    return Image.alpha_composite(clear, layer)


def sprite(im, size, line=(5, 8, 12), use=range(len(PALETTE)), **k):
    c, al = shrink(im, size, **k)
    solid = al > .45
    out = np.zeros((*al.shape, 4), np.uint8)
    out[..., :3] = tidy(snap(c, use=use), solid)
    out[..., 3] = solid * 255
    p = np.pad(solid, 1)
    edge = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~solid
    out[edge] = (*line, 255)
    return Image.fromarray(out)


def pose(im, t):
    """One idle frame: the figure breathes and leans, feet still."""
    a = np.asarray(im)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    up = 1 - y / h
    sx = x - np.sin(t) * w * .012 * up**1.5 * 1.5 - np.sin(t + up * 5) * w * .006 * up
    sy = h - (h - y) * (1 + .014 * np.cos(t))
    return Image.fromarray(a[np.clip(sy, 0, h - 1).astype(int), np.clip(sx, 0, w - 1).astype(int)])


# Stand-ins until these have models of their own: another creature in different colours.
STAND_INS = {
    'runner': ('crawler', (17, 18, 19, 20, 21, 22, 23)), 'matron': ('crawler', (24, 24, 25, 25, 26, 27, 28)),
    'choir': ('screamer', (29, 30, 30, 31, 32, 33, 34)), 'hatchling': ('crawler', (12, 13, 14, 14, 15, 16, 16)),
}
CARD_STAND_INS = {
    'magnet': 'battery', 'miser': 'tags', 'trophy': 'chorus', 'wedge': 'butt', 'primer': 'burst', 'lamp': 'flare',
    'plating': 'plate', 'flask': 'dress', 'tank': 'airline', 'vest': 'bulwark', 'hand': 'scan', 'drill': 'breach',
    'vault': 'shield', 'deal': 'quiet', 'bandage': 'dress', 'remove': 'wire',
}


def recolour(im, ramp):
    """Every bright pixel moves onto the ramp, so it keeps its colour in either light."""
    a = np.array(im.convert('RGBA'))
    colours = np.array([PALETTE[i] for i in ramp])
    body = (a[..., 3] > 0) & (a[..., :3].max(-1) > 70)
    level = a[..., :3].max(-1)[body].astype(float)
    a[body, :3] = colours[np.clip((level - 70) / 186 * 7.4, 0, 6).astype(int)]
    return Image.fromarray(a)


def egg(alarm):
    """Four frames of an egg with something turning over inside it."""
    w, h = 112, 80
    a = np.zeros((h, w * 4, 4), np.uint8)
    y, x = np.mgrid[0:h, 0:w]
    ramp = np.array([(*PALETTE[i], 255) for i in ((9, 10, 11, 12, 13, 14, 15) if alarm else (24, 24, 25, 25, 26, 27, 28))])
    for f in range(4):
        r = ((x - 56) / (24 + (y - 40) * .16)) ** 2 + ((y - 46) / 32) ** 2
        lit = 5 - r * 3.4 - (x - 56) / 22 - (y - 40) / 30 + (((x * 7 + y * 13) % 5) - 2) * .22
        heart = (x - 56 - 5 * np.sin(f * np.pi / 2)) ** 2 + (y - 50 - 3 * np.cos(f * np.pi / 2)) ** 2
        lit = np.where(heart < 90, 0, np.where(heart < 130, 6, lit))
        a[:, f * w:(f + 1) * w][r < 1] = ramp[np.clip(lit, 0, 6).astype(int)][r < 1]
    return Image.fromarray(a)


def nine_rows(im):
    """The ship was drawn for seven rows of rooms. This clears its floor and lays out nine."""
    a = np.array(im.convert('RGBA'))
    dark, floor, seam, edge = [(*PALETTE[i], 255) for i in (0, 1, 2, 3)]
    a[22:270, 14:181] = floor
    a[22:270:16, 14:181] = a[22:270, 14:181:24] = dark
    for row in range(9):
        y = 280 - round((row + .5) / 9 * 280)
        for x in ([97] if row == 8 else [37, 97, 158]):
            a[y - 13:y + 13, x - 13:x + 13] = seam
            a[y - 13, x - 13:x + 13] = edge
            a[y + 12, x - 13:x + 13] = dark
    return Image.fromarray(a)


def main():
    renders, props, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    save = lambda im, name: im.save(f'{out}/{name}.png', optimize=True)
    for f in sorted(glob.glob(renders + '/*.png')):
        name = os.path.basename(f)[:-4]
        im = Image.open(f)
        kind = name.split('-')[-1]
        if name.startswith('corridor'):
            c, _ = shrink(im, (300, 306), 1.1, 1.2, 1.2)
            save(Image.fromarray(snap(c, .07)), name)
        elif name == 'deck':
            save(nine_rows(sprite(im, (195, 280), light=.95, colour=.45)), name)
        elif kind == 'glow':
            continue
        elif kind == 'front':
            save(sprite(im, (64, 60), light=1.35), name)
        elif im.height == 520:
            save(sprite(im, (56, 52), light=1.3), name)
        else:
            w, h = (136, 144) if name.startswith('captain') else (112, 119)
            who = name.split('-')[0]
            im = big_head(eyes(im.convert('RGBA'), who), who)
            use = USES[who] if kind == 'cold' else [*STEEL[:4], *RED, *FIRE, *OWN[who]]
            light = {'screamer': 1.15, 'bloom': 1.4}.get(who, 1.95) * ({'captain': 1.5}.get(who, 1.15) if kind == 'alarm' else 1)
            strip = Image.new('RGBA', (w * 4, h))
            for i in range(4):
                strip.paste(sprite(pose(im, i * np.pi / 2), (w, h), use=use, light=light), (i * w, 0))
            save(strip, name)
    for f in sorted(glob.glob(props + '/*.png')):
        save(sprite(Image.open(f), (40, 32), light=1.15, colour=1.2), 'card-' + os.path.basename(f)[:-4])
    for name, art in ICONS.items():
        rows = [[c == '#' for c in row] for row in art.split()]
        a = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
        a[np.array(rows)] = 255
        save(Image.fromarray(a), 'map-' + name)
    for name, (model, ramp) in STAND_INS.items():
        for light in ('cold', 'alarm'):
            if os.path.exists(f'{out}/{model}-{light}.png'):
                save(recolour(Image.open(f'{out}/{model}-{light}.png'), ramp), f'{name}-{light}')
    for light in ('cold', 'alarm'):
        save(egg(light == 'alarm'), 'egg-' + light)
    for name, model in CARD_STAND_INS.items():
        if os.path.exists(f'{out}/card-{model}.png'):
            save(recolour(Image.open(f'{out}/card-{model}.png'), (18, 19, 20, 21, 22, 22, 23)), 'card-' + name)
    for name, (colour, art) in MARKS.items():
        rows = np.array([[c == '#' for c in row] for row in art.split()])
        a = np.zeros((*rows.shape, 4), np.uint8)
        a[rows] = (*bytes.fromhex(colour[1:]), 255)
        save(Image.fromarray(a), 'mark-' + name)


if __name__ == '__main__':
    main()
