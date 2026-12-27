"""The corridor and the map of the deck. Usage: python places.py OUT_DIR [scale] [corridor|deck ...]"""
import os
import sys
import numpy as np
from sculpt import *


def corridor():
    wall = stuff('wall', '#5d737a', '#1a2529', rough=.5, metal=.55, bump=.35, grain=9, wear='#a9b9bb')
    rib = stuff('rib', '#3c4a50', '#0f1518', rough=.42, metal=.7, bump=.3, grain=12, wear='#93a3a6')
    floor = stuff('floor', '#3a474b', '#0c1113', rough=.2, metal=.6, bump=.5, grain=7, coat=.6)
    black = stuff('black', '#14191c', '#050708', rough=.45, bump=.2)
    amber = stuff('amber', '#c98a2a', '#3f2a0c', rough=.5, bump=.3, grain=20, wear='#d8d4c8')
    strip = stuff('strip', '#ffffff', bump=0, glow='#cdf4ff', power=7)
    seam = stuff('seam', '#ffffff', bump=0, glow='#d8f8ff', power=12)
    lamp = stuff('lamp', '#ffffff', bump=0, glow='#ff3a22', power=10)
    L, w, h = 15, 1.75, 3.7
    block((0, L / 2, -.1), (w + .5, L / 2 + 2, .06), black, 0)
    for i in range(-2, 16):                                   # floor plates with a grated channel
        for x in (-1, 1):
            block((x * 1.12, i + .5, -.03), (.63, .485, .03), floor, .015)
        for j in range(12):
            block((0, i + .04 + j / 12, -.03), (.43, .012, .022), rib, 0)
        for x in (-1, 1):
            block((x * .465, i + .5, -.01), (.02, .5, .025), amber if i % 3 == 0 else rib, .004)
    block((0, L / 2, -.075), (.4, L / 2, .005), stuff('under', '#ffffff', bump=0, glow='#4fc6d8', power=.5), 0)
    for i in range(-2, 15, 2):                                # one bay: frame, panels, pipes
        for x in (-1, 1):
            block((x * (w - .02), i, 1.35), (.14, .16, 1.35), rib, .04)
            block((x * (w - .32), i, 3.02), (.13, .16, .62), rib, .04, turn=(0, -x * 38, 0))
            block((x * (w - .09), i, .16), (.2, .22, .17), rib, .04)
            block((x * (w - .17), i - .165, 1.5), (.012, .006, .42), strip, 0)
            for z, a in ((.62, .5), (1.66, .48)):
                block((x * (w + .1), i + 1, z), (.07, .8, a), wall, .035)
                for y in (-.68, .68):
                    for q in (-.38, .38):
                        block((x * (w + .025), i + 1 + y, z + q), (.012, .022, .022), rib, .006)
            block((x * (w - .13), i + 1, 2.72), (.05, .82, .36), wall, .03, turn=(0, -x * 38, 0))
            block((x * (w + .02), i + 1.1, 1.2), (.05, .32, .1), black, .02)
            block((x * (w - .035), i + .95, 1.2), (.006, .05, .02), lamp if (i // 2 + (x > 0)) % 3 == 0 else strip, 0)
        block((0, i, 3.42), (1.15, .16, .13), rib, .04)
        block((0, i + 1, 3.6), (1.2, .85, .05), black, .02)
        block((0, i + 1, 3.46), (.34, .62, .05), rib, .03)
        block((0, i + 1, 3.405), (.2, .5, .01), strip, 0)
    for x, z, r, m in ((-1.52, 2.36, .055, amber), (-1.6, 2.2, .04, rib), (-1.42, 2.52, .035, rib), (1.52, 2.36, .075, rib), (1.42, 2.55, .04, amber), (.72, 3.3, .06, rib), (-.72, 3.3, .045, rib), (-.86, 3.27, .045, amber), (-1.62, .4, .05, rib), (1.62, .4, .05, rib)):
        pipe((x, -4, z), (x, L, z), r, m)
        for i in range(-3, 15):
            pipe((x, i + .5, z), (x, i + .58, z), r * 1.3, rib)
    cable = Sculpt((-1.3, 1.2, 2.2), (1.3, 5.2, 3.6), .014)   # loose cables hanging from the ceiling
    for a, b, d in (((-1.1, 1.6, 3.3), (.5, 2.6, 3.4), .55), ((1.15, 2.4, 3.2), (.3, 4.2, 3.4), .6), ((-.9, 3.2, 3.35), (-1.2, 4.8, 3.1), .5)):
        a, b = np.array(a), np.array(b)
        cable.tube([a, a * .75 + b * .25 - (0, 0, d * .75), (a + b) / 2 - (0, 0, d), a * .25 + b * .75 - (0, 0, d * .75), b], [.018] * 5, .004)
    cable.mesh(black, 'cable')
    # the door at the end
    y = 9.3
    for x in (-1, 1):
        block((x * .5, y, 1.25), (.485, .1, 1.25), wall, .04)
        block((x * .52, y - .1, 1.75), (.33, .03, .45), rib, .03)
        block((x * .52, y - .1, .7), (.33, .03, .4), rib, .03)
        block((x * .3, y - .13, 1.22), (.1, .03, .05), amber, .015)
        block((x * 1.42, y, 1.6), (.4, .25, 1.6), rib, .06)
        block((x * 1.03, y - .16, 1.3), (.02, .02, 1.2), strip, .0)
    block((0, y, 3.0), (1.9, .25, .5), rib, .06)
    block((0, y - .02, 1.25), (.012, .08, 1.25), seam, 0)
    block((0, y - .27, 2.78), (.42, .02, .09), black, .02)
    block((0, y - .3, 2.78), (.3, .01, .028), lamp, 0)


def lit(kind):
    for ob in [o for o in bpy.data.objects if o.type == 'LIGHT']:
        bpy.data.objects.remove(ob)
    cold = kind == 'cold'
    for m in bpy.data.materials:
        b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        if m.name in ('strip', 'under', 'seam'):
            b.inputs['Emission Color'].default_value = rgb({'strip': '#cdf4ff', 'under': '#4fc6d8', 'seam': '#d8f8ff'}[m.name] if cold else '#ff4a30')
    ambient('#5f8c98' if cold else '#6a1a14', .05)
    for i in range(0, 9, 2):
        light((0, i + 1, 3.36), (0, i + 1, 0), .8, 26 if cold else 30, '#bfeaf4' if cold else '#ff4630')
    light((0, 8.9, 2.3), (0, 0, .8), 1.2, 110 if cold else 130, '#a8e6f0' if cold else '#ff5030')
    light((0, -3.6, 2.4), (0, 4, 1), 2, 26 if cold else 20, '#ffd9b0' if cold else '#ff7050')


def deck():
    """Seen from above: rooms at the same spots the map uses (19, 50 and 81% across, seven rows)."""
    hull = stuff('hull', '#40525a', '#131b1f', rough=.5, metal=.6, bump=.35, grain=5, wear='#91a2a6')
    plate = stuff('plate', '#2c3a40', '#0d1316', rough=.55, metal=.5, bump=.4, grain=7, wear='#6d7f84')
    floor = stuff('floor', '#33454b', '#10181b', rough=.4, metal=.4, bump=.5, grain=9)
    hall = stuff('hall', '#202b30', '#0b1012', rough=.5, metal=.4, bump=.4, grain=9)
    strip = stuff('strip', '#ffffff', bump=0, glow='#6fdcec', power=2.2)
    warm = stuff('warm', '#ffffff', bump=0, glow='#ffb45a', power=2.5)
    red = stuff('red', '#ffffff', bump=0, glow='#ff3a22', power=5)
    A, B = 3.9, 5.6                                           # the frame, in units
    X = [(p - .5) * A for p in (.19, .5, .81)]
    Y = [((r + .5) / 7 - .5) * B for r in range(7)]
    side = [(0, B / 2 - .02), (.62, B / 2 - .1), (1.3, B / 2 - .5), (1.84, B / 2 - 1.15), (1.88, -B / 2 + .42), (1.5, -B / 2 + .1), (0, -B / 2 + .04)]
    ring = side + [(-x, y) for x, y in side[-2:0:-1]]

    def slab(scale, z0, z1, m, bevel):
        n = len(ring)
        v = [(x * scale[0], y * scale[1], z) for z in (z0, z1) for x, y in ring]
        ob = add_mesh(v, [list(range(n))] + [list(range(n, 2 * n))[::-1]] + [[i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)], m, smooth=False)
        q = ob.modifiers.new('b', 'BEVEL')
        q.width, q.segments = bevel, 2
        return ob
    slab((1, 1), -.4, 0, hull, .05)
    slab((.95, .965), -.1, .05, plate, .02)
    r = np.random.default_rng(8)
    for _ in range(190):                                      # plating and machinery between the rooms
        x, y = r.uniform(-1.58, 1.58), r.uniform(-B / 2 + .25, B / 2 - .35)
        if abs(x) > 1.62 * min(1, (B / 2 + .1 - y) / 1.25):
            continue
        a, b = r.uniform(.04, .2), r.uniform(.04, .2)
        block((x, y, .05), (a, b, r.uniform(.006, .035)), hull if r.random() < .4 else plate, .008)
    def way(x, y, x2, y2):
        d = np.array([x2 - x, y2 - y])
        n = np.linalg.norm(d)
        t = np.degrees(np.arctan2(d[1], d[0]))
        block(((x + x2) / 2, (y + y2) / 2, .085), (n / 2, .075, .03), hall, .004, turn=(0, 0, t))
        o = np.array([-d[1], d[0]]) / n * .085
        for s in (-1, 1):
            block(((x + x2) / 2 + s * o[0], (y + y2) / 2 + s * o[1], .1), (n / 2, .012, .035), hull, .004, turn=(0, 0, t))
    for k in range(6):
        for i in range(3):
            if k == 5:
                way(X[i], Y[5], X[1], Y[6])
                continue
            way(X[i], Y[k], X[i], Y[k + 1])
            for j in (i - 1, i + 1):
                if 0 <= j < 3:
                    way(X[i], Y[k], X[j], Y[k + 1])
    for k in range(7):
        for i in range(3):
            if k == 6 and i != 1:
                continue
            x, y, a = X[i], Y[k], .285 if k < 6 else .34
            block((x, y, .11), (a, a, .05), hull, .05)
            block((x, y, .15), (a - .05, a - .05, .02), floor, .03)
            for sx in (-1, 1):
                block((x + sx * (a - .02), y, .175), (.022, a - .07, .03), hull, .01)
                block((x, y + sx * (a - .02), .175), (a - .07, .022, .03), hull, .01)
    for x in (-1, 1):                                         # hull edge lights and engines
        for i in range(9):
            block((x * 1.835, -B / 2 + .75 + i * .4, .01), (.008, .06, .012), strip, 0)
        for i in range(2):
            pipe((x * (.55 + i * .55), -B / 2 + .02, -.05), (x * (.55 + i * .55), -B / 2 + .2, -.05), .17, plate)
    ambient('#54788a', .25)
    light((-3, 2.5, 3.2), (0, 0, 0), 1.6, 260, '#bfe6f0')
    light((3.2, -1.5, 1.6), (0, 0, 0), 1.2, 75, '#ffb070')


if __name__ == '__main__':
    out, scale = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 1
    os.makedirs(out, exist_ok=True)
    for name in sys.argv[3:] or ('corridor', 'deck'):
        if name == 'corridor':
            new_scene(int(1080 * scale), int(1100 * scale), 32 if scale < 1 else 56, clear=False)
            bpy.context.scene.view_layers[0].use_pass_mist = True
            corridor()
            camera((0, -3.7, 1.55), (0, 9, 1.4), lens=30)
            for kind in ('cold', 'alarm'):
                lit(kind)
                shoot(f'{out}/corridor-{kind}.png')
        else:
            new_scene(int(780 * scale), int(1120 * scale), 32 if scale < 1 else 40)
            deck()
            camera((0, 0, 8), (0, 0.0001, 0), ortho=5.6)
            shoot(f'{out}/deck.png')
