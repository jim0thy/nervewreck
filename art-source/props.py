"""One object per card, relic and rest choice, named by its id in engine.js. Usage: python props.py OUT_DIR [scale] [name ...]"""
import os
import sys
import numpy as np
from sculpt import *

W, H = 300, 240


def kit():
    """The materials every object shares."""
    global steel, dark, orange, mint, yellow, lilac, rubber, brass, white, red, hot, cyan, blue, green, glass, ice, cloth, rose, shell
    steel = stuff('steel', '#c3ced2', '#68757b', rough=.34, metal=.45, bump=.2, grain=8, wear='#e8eeee')
    dark = stuff('dark', '#434c52', '#14181b', rough=.42, metal=.5, bump=.2, grain=10, wear='#9aa5aa')
    orange = stuff('orange', '#cf6231', '#6a2a12', rough=.42, bump=.2, grain=8, wear='#d8d4c8', coat=.3)
    shell = stuff('shell', '#c24a22', rough=.4, bump=.1, coat=.4)
    mint = stuff('mint', '#b4ddd3', '#55857c', rough=.38, bump=.12, grain=8, coat=.4)
    yellow = stuff('yellow', '#e6ad30', '#7d5510', rough=.42, bump=.2, grain=8, wear='#d8d4c8', coat=.3)
    lilac = stuff('lilac', '#a0a6cc', '#474c74', rough=.35, metal=.35, bump=.12, grain=8, wear='#dfe2f4', coat=.4)
    rubber = stuff('rubber', '#22272b', '#0a0c0e', rough=.7, bump=.2)
    brass = stuff('brass', '#e0b45c', '#74501c', rough=.28, metal=1, bump=.1, grain=10)
    white = stuff('white', '#eef0ea', '#a3aaa4', rough=.6, bump=.25, grain=25)
    cloth = stuff('cloth', '#b9a98a', '#5c4f3a', rough=.9, bump=.6, grain=26)
    rose = stuff('rose', '#d8606a', '#6a1a28', rough=.3, coat=.7, sss=.5, sss_color='#ff5040', bump=.3, grain=8)
    red = stuff('red', '#5a0a04', bump=0, rough=.6, glow='#ff2a16', power=1.3)
    hot = stuff('hot', '#5a2002', bump=0, rough=.6, glow='#ff7a14', power=1.5)
    cyan = stuff('cyan', '#083a4c', bump=0, rough=.6, glow='#2ccaff', power=1.3)
    blue = stuff('blue', '#0a2050', bump=0, rough=.6, glow='#3f86ff', power=1.1)
    green = stuff('green', '#08402a', bump=0, rough=.6, glow='#2cf098', power=1.1)
    glass = stuff('glass', '#10242c', rough=.05, coat=1, bump=0)
    ice = stuff('ice', '#cdf2fb', '#7fc4dc', rough=.12, coat=1, sss=.8, sss_color='#a0e8ff', bump=.35, grain=5, cells=4, glow='#5fd0f0', power=.12)


def clay(m, *calls, lo=(-1.3, -.7, -1.1), hi=(1.3, .7, 1.1), rough=0, step=.0155):
    s = Sculpt(lo, hi, step)
    for name, *a in calls:
        o = a.pop() if isinstance(a[-1], dict) else {}
        getattr(s, name)(*a, **o)
    if rough:
        s.rough(.2, rough)
    return s.mesh(m)


def flame(x, z, size, m=None):
    clay(m or hot, ('tube', [(x, 0, z), (x - .1 * size, 0, z + .3 * size), (x + .04 * size, 0, z + .6 * size), (x + .02 * size, 0, z + .95 * size)], [.13 * size, .2 * size, .11 * size, .01], .08),
         ('tube', [(x + .08 * size, .05, z + .1 * size), (x + .22 * size, .05, z + .35 * size), (x + .2 * size, .05, z + .62 * size)], [.1 * size, .09 * size, .01], .08))


def bolt(points, r, m):
    clay(m, ('tube', points, [r, r * .8, r * .2], .01, {'n': 1}))


def rifle(m, tip=None, z=0):
    clay(m, ('box', (.05, 0, z + .06), (.5, .1, .15), .05), ('box', (-.72, 0, z - .06), (.32, .08, .16), .05, .05, (0, 12, 0)), ('tube', [(.5, 0, z + .1), (1.0, 0, z + .1)], [.09, .09], .02))
    clay(dark, ('tube', [(.4, 0, z + .1), (1.2, 0, z + .1)], [.05, .05], .01), ('box', (-.2, 0, z - .24), (.08, .07, .2), .03, .02, (0, 18, 0)), ('box', (.2, 0, z - .24), (.1, .06, .22), .03, .02, (0, -12, 0)),
         ('box', (.0, 0, z + .27), (.26, .05, .05), .02), ('box', (1.08, 0, z + .1), (.12, .075, .075), .02), ('box', (-1.03, 0, z - .13), (.04, .09, .18), .03, .02, (0, 12, 0)))
    if tip:
        clay(tip, ('ball', (1.24, 0, z + .1), (.1, .06, .06), .05))


def syringe(fluid, m=None):
    m = m or steel
    o = [pipe((-.35, 0, -.35), (.35, 0, .35), .2, fluid), pipe((-.42, 0, -.42), (-.35, 0, -.35), .26, m), pipe((.33, 0, .33), (.41, 0, .41), .26, m),
         pipe((.4, 0, .4), (.72, 0, .72), .05, m), pipe((.7, 0, .7), (.76, 0, .76), .2, m), pipe((-.42, 0, -.42), (-.54, 0, -.54), .09, m), pipe((-.54, 0, -.54), (-.92, 0, -.92), .017, m)]
    for t in (-.2, -.05, .1, .25):
        pipe((t, 0, t), (t + .02, 0, t + .02), .212, white)
    return o


def turret(m, eye):
    clay(m, ('box', (0, 0, .3), (.42, .32, .25), .1), ('box', (-.1, 0, .56), (.2, .16, .07), .04))
    clay(dark, ('tube', [(.3, -.14, .33), (1.15, -.14, .33)], [.085, .085], .01), ('tube', [(.3, .14, .33), (1.15, .14, .33)], [.085, .085], .01), ('box', (1.05, 0, .33), (.08, .27, .12), .03),
         ('ball', (0, 0, -.02), (.24, .24, .16), .03), ('tube', [(0, 0, -.05), (-.55, -.35, -.75)], [.09, .06], .04), ('tube', [(0, 0, -.05), (.55, -.35, -.75)], [.09, .06], .04), ('tube', [(0, 0, -.05), (0, .5, -.7)], [.09, .06], .04))
    bead((.12, -.33, .36), (.09, .05, .09), eye)


def shield(m, trim, z=0, x=0, y=0, k=1):
    clay(m, ('ball', (x, y + .25, z + .1), (.68 * k, .42, .75 * k), .05), ('ball', (x, y + .62, z + .1), (.9 * k, .5, 1 * k), .02, {'cut': True}), ('box', (x, y, z + 1.02 * k), (1, .8, .28 * k), .02, .03, {'cut': True}),
         ('box', (x, y - .16, z + .1), (.05, .1, .6 * k), .03, .03))
    clay(trim, ('box', (x, y - .2, z + .3 * k), (.24 * k, .035, .06), .02), ('box', (x, y - .19, z + .08 * k), (.24 * k, .035, .06), .02))


def dial(m, needle, turn, cells=9):
    clay(m, ('ring', (0, 0, 0), .72, .13, .02, (90, 0, 0)), ('ball', (0, .08, 0), (.72, .1, .72), .02))
    for i in range(cells):
        a = np.radians(215 - i * 250 / (cells - 1))
        block((np.cos(a) * .53, -.06, np.sin(a) * .53), (.035, .03, .1), needle if i >= cells - 3 else white, .01, (0, 90 - np.degrees(a), 0))
    a = np.radians(turn)
    pipe((-np.cos(a) * .12, -.1, -np.sin(a) * .12), (np.cos(a) * .48, -.1, np.sin(a) * .48), .035, needle)
    bead((0, -.1, 0), (.1, .06, .1), dark)


def tank(m, band, z=0, x=0, r=.3):
    clay(m, ('tube', [(x, 0, z - .5), (x, 0, z + .35)], [r, r], .02), ('ring', (x, 0, z + .1), r, .02, .02), ('ring', (x, 0, z - .35), r, .02, .02))
    pipe((x, 0, z + .55), (x, 0, z + .8), .09, brass)
    pipe((x - .14, 0, z + .8), (x + .14, 0, z + .8), .05, dark)
    pipe((x, 0, z - .22), (x, 0, z - .04), r + .008, band)


def fan(m, blade):
    clay(m, ('box', (0, .05, 0), (.8, .2, .8), .1), ('ball', (0, -.15, 0), (.62, .3, .62), .03, {'cut': True}), ('ring', (0, -.13, 0), .63, .05, .02, (90, 0, 0)))
    for i in range(6):
        a = np.radians(i * 60 + 12)
        clay(blade, ('ball', (np.cos(a) * .32, -.04, np.sin(a) * .32), (.3, .03, .13), .02, (35, -np.degrees(a), 0)))
    bead((0, -.1, 0), (.13, .1, .13), dark)
    for x in (-1, 1):
        for z in (-1, 1):
            bead((x * .68, -.15, z * .68), (.05, .03, .05), steel)


def plate(m, x=0, z=0, y=0, k=1):
    clay(m, ('box', (x, y, z), (.72 * k, .09, .6 * k), .05), ('box', (x, y - .1, z), (.46 * k, .05, .34 * k), .04, .02))
    for a in (-1, 1):
        for b in (-1, 0, 1):
            bead((x + a * .6 * k, y - .09, z + b * .47 * k), (.05, .035, .05), steel)


def fist(m, joint):
    clay(m, ('box', (-.62, 0, 0), (.42, .24, .26), .1), ('box', (.2, .0, .02), (.3, .27, .33), .12), *[('box', (.55, -.02, .27 - i * .17), (.14, .25, .078), .05) for i in range(4)], ('box', (.35, -.29, -.05), (.26, .08, .1), .06, .01, (0, -18, 0)))
    clay(joint, ('ring', (-.14, 0, 0), .2, .07, .03, (0, 90, 0)), ('ring', (-.24, 0, 0), .2, .05, .03, (0, 90, 0)))


def heart():
    clay(rose, ('ball', (-.24, 0, .22), (.36, .3, .38), .12, (0, -18, 0)), ('ball', (.24, 0, .22), (.36, .3, .38), .12, (0, 18, 0)), ('tube', [(0, 0, .1), (.05, 0, -.3), (.1, 0, -.72)], [.42, .3, .05], .15),
         ('tube', [(.05, 0, .4), (.1, .02, .72), (.34, .02, .85)], [.13, .11, .1], .05), ('tube', [(-.18, .04, .4), (-.2, .04, .85)], [.09, .08], .05))


def pulse_line(m, y=-.36, z=0, k=1):
    p = [(-1.1, 0), (-.5, 0), (-.34, .16), (-.2, -.3), (0, .62), (.18, -.5), (.32, .12), (.45, 0), (1.1, 0)]
    clay(m, *[('cone', (a[0] * k, y, a[1] * k + z), (b[0] * k, y, b[1] * k + z), .035, .035, .005) for a, b in zip(p, p[1:])])


def crystal(c, h, r, turn, m=None):
    c = np.array(c, float)
    d = turning(*turn) @ np.array([0, 0, 1.])
    pipe(c, c + d * h, r, m or ice, 6)
    v = [c + d * h * 1.35] + [c + d * h + turning(*turn) @ np.array([r * np.cos(a), r * np.sin(a), 0]) for a in np.linspace(0, 2 * np.pi, 6, endpoint=False)]
    add_mesh(v, [[0, i + 1, (i + 1) % 6 + 1] for i in range(6)], m or ice, smooth=False)


def boots():
    for x, y in ((-.36, .15), (.36, -.15)):
        clay(rubber, ('tube', [(x - .12, y, .62), (x - .12, y, -.3)], [.23, .2], .04), ('tube', [(x - .1, y, -.4), (x + .3, y - .1, -.46)], [.21, .17], .1), ('box', (x + .08, y - .04, -.66), (.42, .21, .07), .04, .02))
        for i in range(4):
            block((x - .05, y - .21, .42 - i * .2), (.13, .03, .025), lilac, .01)


PROPS = {
    'burst': lambda: (rifle(orange, z=-.1), clay(hot, ('ball', (1.27, 0, 0), (.2, .1, .1), .1), ('tube', [(1.2, 0, 0), (1.33, 0, .25)], [.05, .005], .05), ('tube', [(1.2, 0, 0), (1.33, 0, -.25)], [.05, .005], .05), hi=(1.6, .7, 1.1))),
    'shotgun': lambda: [(pipe((x, y, -.15), (x, y, .72), .21, shell), pipe((x, y, .7), (x, y, .73), .15, rubber), pipe((x, y, -.72), (x, y, -.12), .225, brass)) for x, y in ((-.46, .2), (.42, .1), (0, -.3))],
    'flare': lambda: (pipe((0, 0, -.95), (0, 0, .1), .13, orange), pipe((0, 0, -.95), (0, 0, -.7), .16, dark), pipe((0, 0, .05), (0, 0, .16), .15, dark), flame(0, .2, .85), [bead((x, -.1, z), .025, hot) for x, z in ((-.4, .5), (.42, .35), (.5, .75), (-.32, .9), (-.55, .2))]),
    'butt': lambda: (rifle(dark, z=.05), clay(orange, ('box', (-.74, 0, -.02), (.33, .11, .19), .05, .05, (0, 12, 0)))),
    'breach': lambda: (clay(orange, ('box', (0, 0, -.12), (.72, .28, .5), .08)), [block((x, -.02, -.12), (.05, .3, .52), rubber, .02) for x in (-.42, .42)], block((0, -.3, .02), (.26, .05, .17), dark, .02), block((0, -.35, .05), (.19, .01, .08), red, 0),
                       clay(rubber, ('tube', [(-.3, 0, .35), (-.2, -.1, .72), (.2, -.1, .72), (.3, 0, .35)], [.035] * 4, .01))),
    'brace': lambda: shield(orange, white),
    'sedate': lambda: syringe(blue), 'adren': lambda: syringe(red, orange),
    'pulse': lambda: (clay(mint, ('box', (0, 0, 0), (.95, .2, .68), .1)), block((0, -.2, .06), (.8, .02, .46), glass, .02), pulse_line(green, -.24, .05, .7), [bead((x, -.21, -.54), .05, m) for x, m in ((-.6, red), (-.42, green))]),
    'rivet': lambda: (clay(mint, ('box', (-.08, 0, .28), (.55, .2, .24), .1), ('box', (-.38, 0, -.3), (.15, .15, .42), .07, .06, (0, 14, 0))), clay(dark, ('tube', [(.4, 0, .3), (.95, 0, .3)], [.13, .09], .02), ('box', (.12, 0, -.16), (.13, .11, .3), .04, .03), ('ring', (-.05, 0, -.04), .15, .03, .01, (90, 0, 0)), ('tube', [(-.5, 0, -.7), (-.75, 0, -.95), (-1.1, 0, -.8)], [.05, .05, .05], .02)), pipe((.9, 0, .3), (1.12, 0, .3), .04, steel)),
    'dress': lambda: (clay(white, ('ring', (-.1, 0, .05), .36, .27, .02, (90, 0, 0)), ('box', (.42, 0, -.55), (.6, .27, .035), .02, .05), rough=.004), [block((-.1 + dx, -.29, .05 + dz), h, green, .01) for dx, dz, h in ((.36, .0, (.1, .02, .03)), (.36, .0, (.03, .02, .1)))]),
    'breath': lambda: (clay(mint, ('ball', (0, 0, .1), (.52, .42, .6), .05), ('ball', (0, .35, .1), (.44, .5, .52), .02, {'cut': True})), clay(dark, ('ring', (0, -.02, .08), .52, .05, .02, (78, 0, 0), {'squash': 1.2}), ('ball', (0, -.42, -.12), (.17, .12, .17), .02), ('tube', [(0, -.42, -.2), (.05, -.45, -.6), (.45, -.3, -.8), (.9, -.1, -.65)], [.09] * 4, .01), ('tube', [(-.48, .05, .2), (-1.05, .3, .35)], [.05, .05], .02), ('tube', [(.48, .05, .2), (1.05, .3, .35)], [.05, .05], .02))),
    'turret': lambda: turret(yellow, cyan), 'vent': lambda: fan(yellow, steel), 'plate': lambda: plate(yellow),
    'over': lambda: (dial(yellow, hot, 5), bolt([(.95, -.25, .95), (.62, -.25, .5), (.85, -.25, .45), (.5, -.25, .0)], .07, hot)),
    'drone': lambda: (clay(yellow, ('ball', (0, 0, 0), (.42, .4, .26), .03), ('tube', [(-.95, .1, .16), (0, 0, .05), (.95, .1, .16)], [.05, .08, .05], .04), ('box', (0, 0, .24), (.18, .16, .05), .03)), [clay(dark, ('ring', (x, .1, .2), .3, .035, .01), ('ball', (x, .1, .2), (.06, .06, .08), .02), ('box', (x, .1, .23), (.27, .03, .012), .008, .01, (0, 0, 35))) for x in (-.92, .92)],
                      bead((0, -.36, -.02), (.13, .08, .13), cyan), clay(dark, ('tube', [(-.2, 0, -.2), (-.34, 0, -.5), (.34, 0, -.5), (.2, 0, -.2)], [.03] * 4, .01))),
    'coil': lambda: (clay(yellow, ('box', (0, 0, -.72), (.55, .4, .13), .06)), pipe((0, 0, -.6), (0, 0, .3), .1, dark), [clay(brass, ('ring', (0, 0, -.5 + i * .13), .24 - .014 * i, .05, .01)) for i in range(6)], bead((0, 0, .5), .25, steel), bolt([(.15, -.15, .6), (.5, -.15, .75), (.6, -.15, .5), (1.05, -.15, .7)], .04, cyan), bolt([(-.15, -.15, .55), (-.5, -.15, .4), (-.65, -.15, .65), (-1.05, -.15, .4)], .04, cyan)),
    'shield': lambda: (clay(yellow, ('box', (0, .1, -.72), (.5, .35, .15), .07)), pipe((0, .1, -.6), (0, .1, -.45), .2, dark), [clay(cyan, ('ring', (0, .1, -.45), r, .022, .005, (90, 0, 0)), ('box', (0, 0, -.95), (1.3, .7, .5), .01, .01, {'cut': True})) for r in (.5, .8, 1.1)], bead((0, .0, -.42), .12, cyan)),
    'servo': lambda: fist(lilac, dark),
    'rail': lambda: (clay(lilac, ('box', (-.45, 0, 0), (.5, .16, .22), .07), ('box', (-.95, 0, -.08), (.18, .1, .17), .05, .04)), [block((.45, 0, z), (.72, .09, .05), dark, .02) for z in (-.13, .15)], [block((.05 + i * .28, 0, .01), (.04, .12, .22), steel, .015) for i in range(4)], block((.42, 0, .01), (.7, .025, .02), cyan, 0), clay(dark, ('box', (-.4, 0, -.34), (.08, .07, .18), .03, .02, (0, 16, 0)))),
    'frame': lambda: (clay(lilac, ('box', (0, 0, .25), (.55, .22, .36), .14, .03, (6, 0, 0)), ('ball', (.72, 0, .45), (.27, .24, .22), .02, {'mirror': True}), ('box', (0, .02, -.36), (.34, .18, .18), .08), ('box', (0, -.24, .25), (.012, .1, .4), .005, .02, {'cut': True})), clay(dark, ('tube', [(.76, 0, .3), (.82, -.05, -.15), (.72, -.2, -.5)], [.12, .1, .09], .03, {'mirror': True}), ('box', (0, .02, -.12), (.26, .15, .14), .05)), bead((0, -.24, .33), (.1, .04, .1), cyan)),
    'scan': lambda: (clay(lilac, ('ring', (0, 0, 0), .62, .14, .02, (90, 0, 0)), ('box', (.62, 0, -.62), (.32, .1, .1), .05, .05, (0, 45, 0))), clay(glass, ('ball', (0, .02, 0), (.6, .16, .6), .02)), clay(cyan, ('ring', (0, -.17, 0), .3, .018, .005, (90, 0, 0)), ('box', (0, -.17, 0), (.46, .012, .012), .005), ('box', (0, -.17, 0), (.012, .012, .46), .005))),
    'sweep': lambda: (clay(lilac, ('tube', [(-.95, 0, -.6), (-.5, 0, -.35)], [.18, .2], .02), ('ring', (-.42, 0, -.31), .2, .06, .02, (0, 60, 0))), [clay(cyan, ('ring', (-.6, 0, -.4), r, .03 + .012 * i, .01, (90, 0, 0)), ('box', (-.9, 0, 0), (.62, .7, 1.4), .01, .01, (0, -20, 0), {'cut': True}), ('box', (0, 0, -1.02), (1.6, .7, .55), .01, .01, {'cut': True}), hi=(1.5, .7, 1.1)) for i, r in enumerate((.65, 1.05, 1.45))]),
    'coolant': lambda: (tank(lilac, cyan, -.1), crystal((-.45, 0, -.8), .35, .1, (0, -25, 0)), crystal((.45, -.1, -.8), .45, .12, (0, 22, 0)), crystal((.2, -.35, -.85), .25, .09, (0, 5, 0))),
    'steady': lambda: (PROPS['rivet'](), clay(blue, ('ring', (1.0, 0, .3), .3, .03, .01, (90, 0, 0)), ('box', (1.0, 0, .3), (.42, .014, .014), .005), ('box', (1.0, 0, .3), (.014, .014, .42), .005), hi=(1.6, .7, 1.1))),
    'fireball': lambda: (bead((0, .1, -.2), .5, hot), [flame(x, z, k, m) for x, z, k, m in ((-.35, -.1, .9, red), (.35, -.1, .85, red), (0, 0, 1.0, hot))], [bead((x, -.3, z), .035, hot) for x, z in ((-.85, .3), (.85, .5), (-.6, .8), (.7, -.5))]),
    'berserk': lambda: (clay(orange, ('box', (-.3, 0, .05), (.5, .13, .16), .05), ('box', (-.95, 0, -.12), (.28, .1, .17), .05, .05, (0, 15, 0))), pipe((.1, -.09, .08), (1.1, -.09, .08), .085, dark), pipe((.1, .09, .08), (1.1, .09, .08), .085, dark), clay(red, ('ball', (1.2, 0, .08), (.17, .16, .15), .1), *[('tube', [(1.15, 0, .08), (1.5, 0, .08 + d)], [.08, .005], .06) for d in (-.4, -.15, .2, .45)], hi=(1.6, .7, 1.1))),
    'digin': lambda: [clay(cloth, ('box', (x, y, z), (.4, .24, .17), .15),  ('ball', (x, y, z), (.42, .22, .16), .05), rough=.012) for x, y, z in ((-.78, 0, -.6), (0, -.05, -.6), (.78, 0, -.6), (-.4, .02, -.27), (.4, -.02, -.27), (0, .03, .06), (-.76, .1, .04), (.76, .1, .04))],
    'stabil': lambda: (heart(), pulse_line(green, -.42, 0)),
    'close': lambda: (clay(steel, ('box', (.4, 0, .4), (.72, .035, .15), .02, .01, (0, -45, 0)), ('box', (.98, 0, .72), (.3, .2, .12), .01, .01, (0, -80, 0), {'cut': True})), clay(orange, ('tube', [(-.2, 0, -.2), (-.78, 0, -.78)], [.12, .13], .02)), clay(dark, ('box', (-.14, 0, -.14), (.05, .09, .28), .03, .02, (0, -45, 0)), *[('ring', (-.3 - i * .13, 0, -.3 - i * .13), .12, .025, .01, (0, 45, 0)) for i in range(4)])),
    'sentry': lambda: (turret(orange, hot), clay(hot, ('ball', (1.25, 0, .33), (.14, .22, .12), .1), hi=(1.6, .7, 1.1))),
    'freezer': lambda: (fan(yellow, ice), [crystal(c, h, r, t) for c, h, r, t in (((-.6, -.25, -.85), .5, .13, (0, -14, 0)), ((-.25, -.35, -.9), .3, .11, (0, 6, 0)), ((.6, -.25, -.85), .55, .14, (0, 16, 0)), ((.3, -.35, -.9), .25, .1, (0, -8, 0)))]),
    'bulwark': lambda: (plate(dark, -.42, .22, .25, .85), plate(dark, .42, .22, .2, .85), plate(yellow, 0, -.2, -.15, .95)),
    'drive': lambda: (dial(orange, red, -35), [bolt([(x, -.25, .95), (x * .75, -.25, .5), (x * .95, -.25, .4), (x * .6, -.25, -.05)], .06, hot) for x in (-1, 1)]),
    'execute': lambda: (PROPS['rail'](), clay(cyan, ('ball', (1.2, 0, .01), (.2, .16, .16), .1), ('tube', [(.4, 0, .28), (.8, 0, .42), (1.15, 0, .2)], [.02, .03, .02], .01), ('tube', [(.4, 0, -.26), (.8, 0, -.42), (1.15, 0, -.18)], [.02, .03, .02], .01), hi=(1.6, .7, 1.1))),
    # Relics
    'redline': lambda: dial(dark, red, -20),
    'tags': lambda: ([clay(steel, ('box', (x, y, -.3), (.3, .035, .48), .035, .01, (0, t, 0)), ('ball', (x, y, .06), (.05, .2, .05), .01, {'cut': True})) for x, y, t in ((-.24, .1, 14), (.22, -.1, -10))], [bead((np.sin(a) * .62, 0, .5 + np.cos(a) * .45), .035, steel) for a in np.linspace(-2.6, 2.6, 34)], [block((.2, -.145, -.2 - i * .13), (.17, .012, .018), dark, .004, (0, -10, 0)) for i in range(4)]),
    'wind': lambda: (tank(mint, cyan, -.1, -.3, .28), tank(mint, cyan, -.1, .3, .28), block((0, -.02, -.05), (.62, .31, .05), dark, .02)),
    'exhale': lambda: (PROPS['breath'](), [clay(cyan, ('tube', [(-.95, -.3, z), (-.6, -.3, z + .1), (-.3, -.3, z)], [.005, .03, .005], .01)) for z in (-.75, -.55)]),
    'skin': lambda: (shield(dark, cyan, .04, 0, .0, 1.05), [bead((x, -.1, z), .05, steel) for x, z in ((-.45, .45), (.45, .45), (-.4, 0), (.4, 0))]),
    'ice': lambda: [crystal(c, h, r, t) for c, h, r, t in (((0, 0, -.8), 1.05, .24, (0, 3, 0)), ((-.3, -.1, -.8), .7, .18, (0, -20, 0)), ((.32, -.1, -.8), .75, .19, (0, 22, 0)), ((-.1, -.3, -.85), .4, .15, (12, -8, 0)), ((.55, .1, -.8), .35, .12, (0, 40, 0)), ((-.55, .1, -.8), .35, .12, (0, -40, 0)))],
    'battery': lambda: (clay(yellow, ('box', (0, 0, -.1), (.5, .32, .68), .07)), [pipe((x, 0, .55), (x, 0, .75), .1, brass) for x in (-.24, .24)], block((0, -.31, -.1), (.33, .03, .45), dark, .02), [block((0, -.35, -.42 + i * .16), (.25, .012, .05), green if i < 4 else dark, 0) for i in range(5)]),
    'quiet': boots,
    # Unlocked between runs
    'spill': lambda: ([clay(steel, ('box', (x, 0, 0), (.06, .5, .72), .05, .01, (0, 0, -18)), ('ball', (x, 0, .05), (.3, .22, .22), .03, {'cut': True})) for x in (-.35, .4)], clay(hot, ('tube', [(-1.25, -.1, .05), (.6, -.1, .05), (1.1, -.1, .05)], [.03, .1, .05], .01)), clay(brass, ('tube', [(.75, -.1, .05), (1.05, -.1, .05), (1.25, -.1, .05)], [.15, .14, .02], .01))),
    'fuse': lambda: ([clay(shell, ('tube', [(x, y, -.8), (x, y, .3)], [.21, .21], .02)) for x, y in ((-.24, 0), (.24, 0), (0, -.24))], block((0, -.05, -.25), (.5, .36, .1), dark, .03), clay(cloth, ('tube', [(0, -.24, .3), (.05, -.2, .55), (.35, -.2, .6), (.5, -.2, .72)], [.05] * 4, .01)), flame(.52, .62, .42), bead((.52, -.2, .76), .09, hot)),
    'chorus': lambda: [(clay(m, ('box', (x, y, z), (.34, .24, .4), .08)), clay(dark, ('tube', [(x, y - .27, z - .08), (x, y - .2, z - .08)], [.25, .25], .01)), bead((x, y - .27, z - .08), .11, g), bead((x, y - .25, z + .27), .06, g)) for x, y, z, m, g in ((-.72, 0, -.3, orange, hot), (.72, 0, -.3, lilac, blue), (0, -.1, .3, mint, green))],
    'airline': lambda: (clay(rubber, ('tube', [(-1.1, 0, -.6), (-.6, 0, -.75), (-.1, 0, -.5), (-.35, 0, 0), (.1, 0, .25)], [.14] * 5, .01)), clay(steel, ('tube', [(.1, 0, .25), (.45, 0, .4)], [.24, .24], .02), ('tube', [(.45, 0, .4), (.95, 0, .6)], [.15, .15], .02)), clay(cyan, ('ring', (.28, -.02, .33), .25, .05, .01, (0, 66, 0))), clay(red, ('ring', (.4, -.35, .75), .2, .05, .01, (90, 0, 0))), pipe((.4, 0, .4), (.4, -.33, .75), .05, brass)),
    'suppress': lambda: (rifle(shell, hot, -.05), flame(1.02, .12, .5), [pipe((-.55 + i * .2, -.3, -.75), (-.55 + i * .2, -.3, -.5), .06, brass) for i in range(5)]),
    'defib': lambda: ([(clay(mint, ('box', (x, 0, -.2), (.3, .22, .16), .06, .01, (0, t, 0))), clay(dark, ('ring', (x, 0, .12), .2, .06, .02, (90, 0, 0))), block((x, 0, -.42), (.26, .2, .04), brass, .02, (0, t, 0))) for x, t in ((-.65, 14), (.65, -14))], bolt([(-.4, -.2, -.5), (-.15, -.2, -.3), (-.1, -.2, -.6), (.15, -.2, -.35), (.4, -.2, -.55)], .07, cyan), bolt([(-.3, -.2, -.7), (0, -.2, -.85), (.05, -.2, -.65), (.35, -.2, -.75)], .05, cyan)),
    'mine': lambda: (pipe((0, 0, -.55), (0, 0, -.2), .95, yellow), pipe((0, 0, -.6), (0, 0, -.5), 1.0, dark), pipe((0, 0, -.2), (0, 0, .02), .5, dark), bead((0, 0, .12), .27, red), [pipe((np.cos(a) * .74, np.sin(a) * .74, -.2), (np.cos(a) * .86, np.sin(a) * .86, .45), .06, steel) for a in (.2, 1.6, 2.94, 4.1, 5.3)]),
    'core': lambda: (pipe((0, 0, -.5), (0, 0, .5), .3, cyan), [pipe((0, 0, z - .13), (0, 0, z + .13), .5, lilac) for z in (-.68, .68)], [pipe((np.cos(a) * .42, np.sin(a) * .42, -.6), (np.cos(a) * .42, np.sin(a) * .42, .6), .05, dark) for a in (.5, 1.75, 3, 4.25, 5.5)]),
    # Rest and signal choices
    'sleep': lambda: (block((0, 0, -.45), (1.0, .42, .07), dark, .02), clay(white, ('box', (.05, 0, -.28), (.92, .38, .13), .1), rough=.01), clay(mint, ('box', (.3, -.02, -.2), (.68, .4, .14), .1), rough=.014), clay(white, ('ball', (-.68, 0, -.06), (.22, .32, .12), .02)), [block((x, 0, -.3), (.05, .45, .45), steel, .02) for x in (-1.03, 1.03)]),
    'settle': lambda: (clay(orange, ('tube', [(0, 0, -.6), (0, 0, .15)], [.38, .42], .02), ('box', (0, 0, .55), (.7, .6, .32), .01, .02, {'cut': True}), ('ball', (0, 0, .25), (.34, .34, .25), .02, {'cut': True}), ('ring', (.52, 0, -.2), .22, .06, .03, (90, 0, 0))), pipe((0, 0, .1), (0, 0, .13), .34, rubber), [clay(white, ('tube', [(x, 0, .35), (x + .1, 0, .55), (x - .05, 0, .75), (x + .06, 0, .98)], [.02, .035, .025, .004], .01)) for x in (-.14, .12)]),
    'wire': lambda: (clay(rubber, ('tube', [(-1.2, 0, -.7), (-.7, 0, -.75), (-.35, 0, -.3), (-.45, 0, .1), (-.2, 0, .3)], [.13] * 5, .01), ('tube', [(1.2, 0, -.5), (.8, 0, -.7), (.45, 0, -.35), (.5, 0, .1), (.25, 0, .3)], [.13] * 5, .01)),
                     [clay(brass, ('tube', [(x * .2, 0, .29), (x * .13 + d, 0, .42), (x * .1 + 2 * d, 0, .55)], [.035, .03, .02], .01)) for x in (-1, 1) for d in (-.05, 0, .05)], bolt([(-.1, -.1, .55), (.05, -.1, .7), (-.05, -.1, .72), (.12, -.1, .95)], .05, cyan), bolt([(-.1, -.1, .5), (-.4, -.1, .62), (-.42, -.1, .5), (-.75, -.1, .72)], .04, cyan), bolt([(.12, -.1, .5), (.42, -.1, .66), (.45, -.1, .5), (.8, -.1, .7)], .04, cyan)),
}


if __name__ == '__main__':
    out, scale = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 1
    os.makedirs(out, exist_ok=True)
    for name in sys.argv[3:] or PROPS:
        new_scene(int(W * scale), int(H * scale), 48)
        bpy.context.scene.view_settings.view_transform = 'Khronos PBR Neutral'   # keeps small lights colourful
        bpy.context.scene.view_settings.look = 'None'
        kit()
        PROPS[name]()
        ambient('#7d97a4', .55)
        light((-2.6, -3, 3.4), (0, 0, 0), 1.6, 420, '#fff2df')
        light((3, 1.6, 1.8), (0, 0, 0), 1.4, 280, '#8fe0ee')
        light((-3, 1.8, -.4), (0, 0, 0), 1.4, 90, '#8fe0ee')
        camera((-1.5, -7, 2.1), (.06, 0, 0), ortho=2.95)
        shoot(f'{out}/{name}.png')
