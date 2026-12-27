"""The five threats. Usage: python threats.py OUT_DIR [scale] [name ...]

Each one is rendered three times: in cold ship light, in red alarm light, and with only its own glow.
"""
import os
import sys
import numpy as np
from sculpt import *

W, H = 680, 720   # a frame 1.606 wide and 1.7 tall, feet at the bottom
TOP = 1.7
rnd = np.random.default_rng(4)


def claw_hand(s, wrist, aim, spread, length, r, k=.012, side=1):
    """Long fingers from the wrist, pointing along aim."""
    wrist, aim = np.array(wrist, float), np.array(aim, float) / np.linalg.norm(aim)
    across = np.array([1, .25, 0]) - aim * aim[0]
    across /= np.linalg.norm(across)
    palm = wrist + aim * length * .28
    s.cone(wrist, palm, r * 1.05, r * 1.35, k)
    tips = []
    for i, f in enumerate((-1.25, -.45, .3, 1.05)):
        a = palm + across * f * r * .9
        b = a + (aim + across * f * spread) * length * (.34 - .05 * abs(f))
        c = b + (aim + across * f * spread * .2 + np.array([0, -.35, 0])) * length * .3
        e = c + (aim + np.array([0, .25, 0])) * length * .26
        s.tube([a, b, c, e], [r * .62, r * .44, r * .36, .002], k, n=4)
        s.ball(b, r * .52, k)
        tips.append(e)
    return tips


def stalker():
    skin = stuff('skin', '#6d8490', '#101a20', rough=.34, sss=.25, sss_color='#7fb0b4', coat=.45, bump=.5, grain=26, cells=38, stretch=(1, 1, .55))
    bone = stuff('bone', '#b9b7a2', '#3a3d38', rough=.45, bump=.25, coat=.3)
    core = stuff('core', '#ff7a3c', bump=0, glow='#ff5a1f', power=9)
    eye = stuff('eye', '#ffffff', bump=0, glow='#fff1d0', power=16)
    s = Sculpt((-.78, -.5, -.02), (.78, .45, 1.7), .0065)
    # spine and hips
    s.tube([(0, .02, .78), (.01, .07, .93), (.01, .1, 1.08), (.02, .06, 1.24), (.03, -.04, 1.36), (.05, -.13, 1.43)], [.05, .034, .07, .085, .052, .05], .04)
    s.ball((0, .02, .79), (.078, .06, .06), .04)
    s.ball((.015, .03, 1.13), (.145, .115, .185), .05)
    s.ball((.015, -.1, 1.07), (.095, .11, .15), .03, cut=True)     # the open chest
    s.ball((.015, .03, 1.26), (.17, .07, .05), .05)                # collar
    for i in range(6):                                             # ribs across the opening
        z = 1.22 - i * .047
        w = .135 - .009 * abs(i - 1.5) - .004 * i
        s.tube([(w * .95 + .015, .05, z + .02), (w * .9 + .015, -.045, z - .005), (w * .5 + .015, -.092, z - .03), (.024, -.098, z - .046)], [.014, .012, .010, .007], .012, n=5)
        s.tube([(-w * .95 + .015, .05, z + .02), (-w * .9 + .015, -.045, z - .005), (-w * .5 + .015, -.092, z - .03), (.006, -.098, z - .046)], [.014, .012, .010, .007], .012, n=5)
    s.tube([(.015, -.095, 1.2), (.015, -.1, .97)], [.011, .006], .012)
    # arms: the right one hangs, the left one reaches
    s.tube([(.14, .03, 1.265), (.235, .05, 1.2), (.3, .075, .99), (.345, .05, .85), (.34, -.03, .68), (.31, -.1, .5)], [.04, .052, .032, .033, .034, .018], .03)
    s.ball((.345, .055, .855), .038, .02)
    claw_hand(s, (.31, -.1, .5), (-.05, -.18, -1), .28, .4, .023)
    s.tube([(-.11, .03, 1.265), (-.215, .03, 1.21), (-.33, .03, 1.03), (-.41, .0, .92), (-.45, -.12, .78), (-.43, -.24, .66)], [.04, .052, .032, .033, .034, .018], .03)
    s.ball((-.41, .0, .925), .038, .02)
    claw_hand(s, (-.43, -.24, .66), (-.02, -.35, -1), .34, .4, .023)
    # legs, bent like a wading bird's
    for x, y in ((1, 0), (-1, -.07)):
        s.tube([(.06 * x, .01, .77), (.115 * x, -.08 + y, .6), (.135 * x, -.13 + y, .46), (.125 * x, -.01 + y, .3), (.12 * x, .07 + y, .15), (.125 * x, .0 + y, .045)], [.052, .042, .034, .032, .019, .024], .03)
        for t in (-.07, 0, .065):
            s.tube([(.125 * x, .01 + y, .045), ((.125 + t * .5) * x, -.07 + y, .045), ((.125 + t) * x, -.15 + y, .008)], [.024, .018, .003], .014)
    # head: narrow, long-jawed, with a heavy brow
    s.ball((.055, -.18, 1.475), (.066, .1, .085), .03, turn=(-18, 6, 0))
    s.ball((.06, -.235, 1.405), (.04, .055, .062), .03, turn=(-8, 6, 0))
    s.ball((.055, -.245, 1.5), (.062, .045, .02), .02, turn=(-20, 6, 0))
    for e in (-1, 1):
        s.ball((.055 + e * .031, -.268, 1.468), (.019, .03, .014), .012, turn=(0, -e * 22, 0), cut=True)
        s.ball((.057 + e * .046, -.235, 1.415), (.014, .04, .03), .02, cut=True)
    s.tube([(.028, -.29, 1.392), (.06, -.305, 1.383), (.094, -.29, 1.394)], [.003, .006, .003], .006, cut=True)
    # fin rays along the head and back
    for i in range(5):
        for x in (-1, 1):
            a = np.array([.055 + x * (.03 + .008 * i), -.13 + .035 * i, 1.53 - .025 * i])
            s.tube([a, a + (x * (.03 + .02 * i), .07, .05 - .004 * i), a + (x * (.075 + .035 * i), .13, .07 - .022 * i)], [.012, .007, .002], .014, n=4)
    for i in range(5):
        for x in (-1, 1):
            a = np.array([.02 + x * .09, .1, 1.29 - .07 * i])
            s.tube([a, a + (x * .09, .05, .075), a + (x * (.17 - .015 * i), .07, .12)], [.017, .009, .002], .02, n=4)
    s.rough(.05, .0028)
    s.mesh(skin, 'body')
    c = Sculpt((-.2, -.15, .85), (.2, .15, 1.35), .008)
    c.ball((.015, .0, 1.1), (.05, .04, .075), .03)
    c.ball((.04, .0, 1.15), (.03, .03, .04), .03)
    c.tube([(.015, .0, 1.15), (-.02, .02, 1.22), (.01, .03, 1.28)], [.02, .012, .008], .02)
    c.tube([(.015, .0, 1.05), (.03, .02, .98), (.0, .03, .9)], [.018, .011, .006], .02)
    c.mesh(core, 'core')
    for e in (-1, 1):
        bead((.056 + e * .031, -.262, 1.467), (.0105, .008, .0065), eye)


def screamer():
    skin = stuff('skin', '#9aa39b', '#20262a', rough=.33, sss=.35, sss_color='#c08a86', coat=.5, bump=.45, grain=30, cells=46, stretch=(1, 1, .5))
    web = stuff('web', '#5f8c88', '#0c2026', rough=.45, sss=.5, sss_color='#5fd0c4', coat=.3, bump=.4, grain=34)
    tooth = stuff('tooth', '#e9e4d0', '#8f8a74', rough=.25, coat=.6, bump=0, sss=.3)
    maw = stuff('maw', '#5ff0ff', bump=0, glow='#36d6ff', power=5)
    gill = stuff('gill', '#5ff0ff', bump=0, glow='#36d6ff', power=7)
    eye = stuff('eye', '#ffffff', bump=0, glow='#dffcff', power=16)
    s = Sculpt((-.78, -.5, -.02), (.78, .4, 1.68), .0065)
    s.tube([(0, .03, .62), (0, .06, .78), (0, .06, .93), (0, .0, 1.06), (0, -.04, 1.16)], [.055, .045, .085, .062, .07], .04)
    s.ball((0, .02, .63), (.07, .055, .055), .04)
    s.ball((0, .03, .87), (.115, .085, .13), .05)
    # skull and dropped jaw
    s.ball((0, -.08, 1.33), (.125, .135, .125), .03)
    s.ball((0, -.13, 1.1), (.085, .1, .085), .06)
    s.tube([(.1, -.1, 1.29), (.098, -.15, 1.18), (.06, -.205, 1.06), (0, -.22, 1.025)], [.032, .026, .024, .026], .025, mirror=True)
    s.ball((0, -.215, 1.375), (.1, .04, .025), .02)
    s.ball((0, -.24, 1.175), (.068, .19, .135), .018, cut=True)
    for a, b, r in ((.045, 1.352, .021), (.078, 1.318, .014)):
        s.ball((a, -.2, b), (r, .045, r * .7), .012, turn=(0, -20, 0), mirror=True, cut=True)
    for i in range(3):                                             # neck gills
        s.tube([(.045, -.06, 1.02 - .035 * i), (.075, -.02, 1.03 - .035 * i), (.085, .03, 1.045 - .035 * i)], [.004, .008, .004], .008, mirror=True, cut=True)
    for i in range(5):                                             # ribs
        z = .97 - i * .04
        s.tube([(.11 - .008 * i, .02, z + .02), (.085 - .006 * i, -.05, z), (.015, -.065, z - .02)], [.012, .010, .005], .014, mirror=True, n=4)
    s.ball((0, -.03, .74), (.05, .05, .055), .04, cut=True)
    # arms thrown wide
    s.tube([(.08, .04, 1.0), (.17, .05, .99), (.31, .07, .88), (.4, .05, .79), (.42, -.1, .68), (.38, -.22, .6)], [.035, .042, .026, .029, .026, .016], .03)
    claw_hand(s, (.38, -.22, .6), (.02, -.45, -1), .55, .36, .021)
    s.tube([(-.08, .04, 1.0), (-.17, .05, .985), (-.3, .06, .82), (-.365, .03, .7), (-.42, -.1, .62), (-.45, -.18, .53)], [.035, .042, .026, .029, .026, .016], .03)
    claw_hand(s, (-.45, -.18, .53), (-.1, -.3, -1), .55, .36, .021)
    for x, y in ((1, -.06), (-1, .02)):
        s.tube([(.055 * x, .02, .61), (.1 * x, -.07 + y, .48), (.115 * x, -.11 + y, .37), (.105 * x, .0 + y, .24), (.1 * x, .05 + y, .13), (.105 * x, .0 + y, .04)], [.043, .036, .03, .027, .017, .022], .03)
        for t in (-.06, 0, .055):
            s.tube([(.105 * x, .0 + y, .04), ((.105 + t * .5) * x, -.07 + y, .04), ((.105 + t) * x, -.14 + y, .008)], [.021, .016, .003], .014)
    # the frill: rays, and a thin web between them
    rays = []
    for i, a in enumerate(np.radians(np.linspace(-52, 232, 17))):
        R = .36 + .035 * np.cos(2 * (a - np.pi / 2)) + .025 * (i % 2)
        d = np.array([np.cos(a), 0, np.sin(a)])
        c = np.array([0, .01, 1.27])
        rays.append(curve([c + d * .09, c + d * R * .55 + (0, .045, 0), c + d * R * .85 + (0, .02, 0), c + d * R + (0, -.035, 0)], 6))
        s.tube(rays[-1][::6], [.016, .009, .006, .002], .012, n=5)
    s.rough(.05, .0026, 3)
    s.mesh(skin, 'body')
    v, f = [], []
    cols = 6
    for i in range(len(rays) - 1):
        n = len(rays[i])
        for j in range(cols + 1):
            t = j / cols
            for q in range(n):
                u = q / (n - 1)
                p = rays[i][q] * (1 - t) + rays[i + 1][q] * t
                sag = np.sin(np.pi * t)
                v.append(p + (np.array([0, .01, 1.27]) - p) * sag * .16 * u + np.array([0, .02 * sag * u, 0]))
        o = i * (cols + 1) * n
        f += [[o + j * n + q, o + j * n + q + 1, o + (j + 1) * n + q + 1, o + (j + 1) * n + q] for j in range(cols) for q in range(n - 1)]
    ob = add_mesh(v, f, web, 'frill')
    m = ob.modifiers.new('t', 'SOLIDIFY')
    m.thickness = .003
    t = Sculpt((-.12, -.3, 1.0), (.12, .02, 1.36), .004)
    for a in np.linspace(0, 2 * np.pi, 26, endpoint=False):
        up = np.sin(a) > 0
        p = np.array([np.cos(a) * .064, -.208 - .012 * np.sin(a), 1.178 + np.sin(a) * .124])
        q = np.array([np.cos(a) * .034, -.222, 1.178 + np.sin(a) * (.066 if up else .076)])
        t.tube([p, (p + q) / 2 + (0, -.012, 0), q], [.0085, .006, .0015], .003, n=3)
    t.mesh(tooth, 'teeth')
    bead((0, -.095, 1.165), (.05, .02, .085), maw)
    for i in range(3):
        for x in (-1, 1):
            g = Sculpt((-.13, -.1, .9), (.13, .08, 1.1), .005)
            g.tube([(.045 * x, -.052, 1.02 - .035 * i), (.071 * x, -.015, 1.03 - .035 * i), (.079 * x, .025, 1.045 - .035 * i)], [.002, .005, .002], .004)
            g.mesh(gill, 'gill')
    for a, b, r in ((.045, 1.352, .0115), (.078, 1.318, .0075)):
        for x in (-1, 1):
            bead((a * x, -.186, b), (r, r, r * .75), eye)


def crawler():
    shell = stuff('shell', '#7d6a5a', '#15110f', rough=.3, coat=.8, bump=.45, grain=22, cells=30, sss=.08, wear='#c9a27a')
    flesh = stuff('flesh', '#94685c', '#2a1a1a', rough=.35, coat=.6, sss=.35, sss_color='#d06a4a', bump=.4, grain=40)
    eye = stuff('eye', '#ffc35a', bump=0, glow='#ffa51f', power=11)
    s = Sculpt((-.79, -.55, -.02), (.79, .6, 1.0), .0065)
    # shell: plates overlapping towards the back
    for i, (y, z, a, b, c) in enumerate(((.24, .53, .29, .2, .2), (.13, .52, .335, .2, .205), (.0, .485, .345, .2, .19), (-.13, .435, .3, .19, .165))):
        s.ball((0, y, z), (a, b, c), .006, turn=(14, 0, 0))
        for x in (-1, 0, 1):
            for m in ((1, -1) if x else (1,)):
                p = np.array([x * a * .62, y - .06, z + c * (.98 if not x else .74)])
                s.tube([p - (0, 0, .02), p + (x * .03, .03, .04), p + (x * .05, .085, .075)], [.026, .014, .002], .02, n=4)
    for x in (-1, 1):
        for i in range(4):
            p = np.array([x * (.33 - .02 * abs(i - 1)), -.1 + i * .1, .4 + .012 * i])
            s.tube([p, p + (x * .05, .01, -.02), p + (x * .1, .05, -.015)], [.035, .02, .002], .02, n=4)
    s.rough(.06, .003, 5)
    s.mesh(shell, 'shell')
    f = Sculpt((-.79, -.6, -.02), (.79, .5, 1.0), .0065)
    f.ball((0, .02, .37), (.26, .27, .13), .03)
    f.ball((0, -.25, .39), (.155, .12, .105), .03)
    f.ball((0, -.31, .455), (.15, .05, .03), .02)
    for x, z, r in EYES:
        f.ball((x, -.352 + abs(x) * .3, z), r * 1.45, .012)
    # mandibles and feelers
    f.tube([(.075, -.31, .335), (.115, -.4, .29), (.075, -.45, .235), (.018, -.455, .215)], [.034, .028, .017, .002], .02, mirror=True)
    f.tube([(.035, -.33, .32), (.045, -.4, .27), (.02, -.42, .235)], [.02, .014, .002], .015, mirror=True)
    f.tube([(.12, -.3, .47), (.2, -.4, .6), (.3, -.42, .66), (.4, -.38, .63)], [.011, .007, .004, .0015], .012, mirror=True)
    # legs: four pairs arching over, joints swollen, ending in points
    legs = (((.2, -.16, .36), (.36, -.32, .55), (.47, -.42, .5), (.5, -.47, .2), (.46, -.5, .0)),
            ((.25, -.04, .37), (.45, -.12, .7), (.58, -.17, .64), (.655, -.22, .28), (.64, -.24, .0)),
            ((.26, .08, .4), (.45, .1, .83), (.6, .12, .79), (.735, .1, .4), (.76, .08, .05)),
            ((.24, .2, .42), (.36, .28, .86), (.46, .32, .86), (.57, .36, .5), (.62, .36, .12)))
    for i, leg in enumerate(legs):
        for x in (-1, 1):
            j = np.array(leg) * (x, 1, 1) + (0, 0, .025 * x * (-1)**i) * np.array([[0], [1], [1], [.6], [0]])
            f.tube(j, [.046, .034, .03, .024, .002], .025, n=7)
            f.ball(j[1], .043, .02)
            f.ball(j[2], .036, .02)
            for t in (.35, .6):
                p = j[2] * (1 - t) + j[3] * t
                f.tube([p, p + (x * .045, .0, .02)], [.014, .0015], .012, n=2)
    f.rough(.04, .0022, 6)
    f.mesh(flesh, 'flesh')
    for x, z, r in EYES:
        bead((x, -.362 + abs(x) * .3, z), r, eye)


EYES = ((.032, .42, .019), (-.032, .42, .019), (.078, .435, .014), (-.078, .435, .014), (.0, .468, .012), (.052, .474, .009), (-.052, .474, .009), (.108, .405, .009), (-.108, .405, .009))


def bloom():
    flesh = stuff('flesh', '#8a7a86', '#1c1722', rough=.36, coat=.5, sss=.35, sss_color='#c070b0', bump=.5, grain=22, cells=26)
    pod = stuff('pod', '#a86ab8', '#2a0f3c', rough=.25, coat=.8, sss=.8, sss_color='#ff7ad8', bump=.5, grain=42, cells=20, glow='#c02cff', power=.05)
    cap = stuff('cap', '#a98fa6', '#3b2540', rough=.35, coat=.5, sss=.6, sss_color='#e07ac0', bump=.35, grain=28)
    core = stuff('core', '#ff8af0', bump=0, glow='#ff4fe0', power=7)
    s = Sculpt((-.79, -.55, -.03), (.79, .45, 1.66), .007)
    s.tube([(0, 0, .0), (.02, .02, .3), (-.03, .03, .62), (.02, .02, .95), (.05, .0, 1.18)], [.24, .17, .15, .12, .07], .08)
    for i, a in enumerate(np.linspace(0, 2 * np.pi, 13, endpoint=False)):    # roots
        d = np.array([np.cos(a), np.sin(a) * .7, 0])
        R = .5 + .2 * rnd.random()
        side = np.array([-d[1], d[0], 0]) * rnd.uniform(-.12, .12)
        s.tube([d * .12 + (0, 0, .22), d * .28 + (0, 0, .1), d * R * .75 + side + (0, 0, .045), d * R + side * 2 + (0, 0, .0)], [.07, .05, .03, .006], .04)
    pods = [((.05, -.03, 1.3), .135), ((-.27, -.04, 1.0), .118), ((.3, -.03, .93), .108), ((-.21, -.2, .55), .09), ((.27, -.17, .52), .085), ((-.42, .05, .7), .075), ((.44, .05, .68), .07), ((.2, .1, 1.24), .07), ((-.13, .08, 1.3), .066)]
    for c, r in pods:                                                        # stalks and cups
        c = np.array(c)
        root = np.array([c[0] * .15, .02, c[2] * .62])
        s.tube([root, (root + c) / 2 + (c[0] * .22, 0, -.05), c - (0, 0, r * .75)], [.055, .036, r * .5], .05)
        for a in np.linspace(0, 2 * np.pi, 7, endpoint=False):
            d = np.array([np.cos(a), np.sin(a), 0])
            s.tube([c + d * r * .35 - (0, 0, r * .95), c + d * r * .95 - (0, 0, r * .55), c + d * r * 1.1 + (0, 0, r * .1), c + d * r * 1.32 + (0, 0, r * .28)], [r * .2, r * .15, r * .09, .002], .015, n=4)
    # the pore in the trunk that all of it feeds
    s.ball((0, -.17, .74), (.085, .1, .12), .03, cut=True)
    s.ring((0, -.135, .74), .1, .024, .03, turn=(90, 0, 0))
    for a in np.linspace(0, 2 * np.pi, 11, endpoint=False):
        d = np.array([np.cos(a) * .088, 0, np.sin(a) * .11])
        s.tube([d + (0, -.15, .74), d * .62 + (0, -.18, .74), d * .4 + (0, -.165, .74)], [.012, .007, .0015], .01, n=3)
    s.rough(.07, .007, 7)
    s.mesh(flesh, 'trunk')
    for c, r in pods:
        p = Sculpt(np.array(c) - r * 1.25, np.array(c) + r * 1.25, .006)
        p.ball(c, (r, r, r * 1.08), .01)
        p.rough(.05, r * .035, int(r * 1000))
        p.mesh(pod, 'pod')
        q = np.array(c) + (0, -r * .93, r * .12)
        for _ in range(5):
            a, t = rnd.uniform(0, 6.28), rnd.uniform(.15, .72)
            d = np.array([np.cos(a) * t, -np.sqrt(1 - t * t), np.sin(a) * t])
            bead(np.array(c) + d * r * 1.0, rnd.uniform(.006, .013), core)
    bead((0, -.105, .74), (.05, .02, .075), core)
    for x, z, w, y in ((-.17, .36, .13, -.12), (.18, .3, .12, -.14), (.14, .78, .09, -.1), (-.13, .9, .08, -.08)):   # shelves
        p = Sculpt((x - .2, y - .2, z - .1), (x + .2, y + .2, z + .1), .006)
        p.ball((x, y, z), (w, w * .85, .035), .01, turn=(12, -12 * np.sign(x), 0))
        p.ball((x, y, z - .035), (w * .9, w * .75, .03), .012, turn=(12, -12 * np.sign(x), 0), cut=True)
        p.rough(.05, .004, int(w * 100))
        p.mesh(cap, 'shelf')


def captain():
    coat = stuff('coat', '#33465c', '#0b1018', rough=.7, bump=.5, grain=55, coat=.12, wear='#7d8a94')
    gold = stuff('gold', '#d9a94e', '#5c3c14', rough=.32, metal=1, bump=.25, grain=40)
    skin = stuff('skin', '#7c9289', '#141d1e', rough=.33, sss=.25, sss_color='#7fc0a0', coat=.5, bump=.5, grain=30, cells=40)
    white = stuff('white', '#c9c6b8', '#4d4f4d', rough=.65, bump=.35, grain=50)
    black = stuff('black', '#1a1f26', '#050608', rough=.18, coat=.9, bump=.1)
    eye = stuff('eye', '#ffffff', bump=0, glow='#a8ffd0', power=18)
    vein = stuff('vein', '#8dffc4', bump=0, glow='#45f0a0', power=5)
    # coat
    s = Sculpt((-.6, -.4, -.02), (.6, .4, 1.4), .0065)
    s.tube([(0, .02, 1.24), (0, .02, 1.05), (0, .02, .84), (0, .03, .55), (0, .04, .22), (0, .04, .06)], [.12, .175, .145, .19, .245, .27], .05)
    s.ball((0, .02, 1.17), (.27, .13, .085), .06)
    s.ball((.245, .02, 1.155), (.085, .095, .075), .04, mirror=True)
    s.box((0, -.32, .28), (.022, .28, .42), .01, .05, cut=True)               # the open skirt
    s.tube([(.02, -.17, .86), (.025, -.2, .6), (.055, -.24, .3), (.09, -.26, .02)], [.012, .016, .02, .022], .03, mirror=True)
    for x, a in ((.12, .5), (.19, .8), (.235, 1.2)):                           # folds
        s.tube([(x * .8, -.16 + a * .05, .72), (x * 1.05, -.2 + a * .08, .4), (x * 1.2, -.22 + a * .1, .03)], [.004, .016, .026], .03, mirror=True, cut=True)
    s.tube([(.04, -.06, 1.27), (.1, -.13, 1.16), (.045, -.175, .98)], [.028, .03, .008], .012, mirror=True)      # lapels
    s.tube([(.09, .06, 1.31), (.115, -.02, 1.3), (.06, -.09, 1.24)], [.03, .034, .02], .015, mirror=True)        # collar
    s.tube([(.27, .02, 1.14), (.37, .02, .98), (.42, .0, .84), (.4, -.1, .72), (.36, -.17, .63)], [.075, .068, .062, .06, .066], .035)
    s.tube([(-.27, .02, 1.14), (-.38, .03, .99), (-.45, .02, .87), (-.49, -.05, .78)], [.075, .068, .064, .072], .035)
    s.ball((-.505, -.08, .755), (.055, .06, .055), .02, cut=True)
    s.ball((.35, -.2, .6), (.045, .05, .045), .02, cut=True)
    s.rough(.09, .006, 9)
    s.mesh(coat, 'coat')
    # gold: buttons, belt buckle, shoulder boards, cuffs, badge
    for i in range(4):
        for x in (-1, 1):
            bead((x * (.075 - .006 * i), -.163 + .004 * i + (.012 if i == 0 else 0), 1.03 - .075 * i), (.0155, .01, .0155), gold)
    g = Sculpt((-.6, -.36, .5), (.6, .36, 1.62), .0065)
    for x in (-1, 1):
        g.box((x * .25, .01, 1.232), (.085, .055, .012), .01, .004, turn=(0, x * 14, 0))
        for i in range(9):
            a = np.radians(-100 + i * 25)
            p = np.array([x * (.325 + .035 * np.cos(a)), .01 + .06 * np.sin(a), 1.205])
            g.tube([p, p + (x * .012, 0, -.055)], [.0095, .007], .003, n=2)
    g.tube([(.418, -.06, .735), (.395, -.135, .7), (.34, -.1, .66)], [.006, .006, .006], .003)
    s2 = np.array([.375, -.14, .665])
    g.ring(s2, .066, .009, .004, turn=(-52, -25, 0))
    g.ring((-.475, -.03, .8), .074, .009, .004, turn=(-50, 25, 0))
    g.box((0, -.13, .845), (.036, .012, .028), .008, .003)
    g.ball((0, -.268, 1.565), (.024, .012, .03), .006)
    g.tube([(.02, -.265, 1.55), (.045, -.255, 1.56), (.058, -.245, 1.585)], [.008, .007, .002], .006, mirror=True)
    g.tube([(-.125, -.17, 1.503), (-.07, -.232, 1.49), (0, -.252, 1.486), (.07, -.232, 1.49), (.125, -.17, 1.503)], [.008] * 5, .004)
    g.mesh(gold, 'gold')
    b = Sculpt((-.25, -.3, .76), (.25, .25, 1.6), .0065)
    b.ring((0, .02, .845), .145, .026, .01, squash=1.2)
    b.ball((0, -.2, 1.475), (.128, .115, .014), .01, turn=(24, 0, 0))          # cap brim
    b.ring((0, -.06, 1.51), .128, .026, .02, squash=1.3)
    b.mesh(black, 'black')
    c = Sculpt((-.3, -.4, 1.45), (.3, .3, 1.7), .0065)                         # cap crown
    c.ball((0, -.055, 1.585), (.205, .19, .045), .03, turn=(12, 0, 0))
    c.ball((0, -.06, 1.535), (.14, .14, .05), .03)
    c.rough(.07, .003, 3)
    c.mesh(white, 'crown')
    # breathing mask, with hoses into the coat
    h = Sculpt((-.3, -.4, .9), (.3, .2, 1.45), .005)
    h.ball((0, -.135, 1.335), (.066, .062, .062), .02)
    h.tube([(.085, -.06, 1.36), (.05, -.13, 1.345)], [.012, .012], .01, mirror=True)
    h.ring((0, -.2, 1.325), .032, .008, .008, turn=(80, 0, 0))
    for z in (-.014, 0, .014):
        h.box((0, -.2, 1.325 + z), (.026, .01, .0035), .002, .002)
    for x in (-1, 1):
        line = curve([(x * .05, -.17, 1.31), (x * .1, -.225, 1.25), (x * .125, -.215, 1.13), (x * .1, -.17, 1.03), (x * .085, -.1, .98)], 12)
        for u, q in enumerate(line):
            h.ball(q, .021 if u % 2 else .0165, .004)
        h.ball((x * .056, -.165, 1.315), (.024, .03, .024), .006)
    h.mesh(black, 'mask')
    # what is wearing it
    k = Sculpt((-.79, -.55, -.02), (.79, .45, 1.55), .0065)
    k.ball((0, -.06, 1.41), (.092, .1, .115), .03)
    k.tube([(0, .0, 1.2), (0, -.03, 1.34)], [.075, .07], .03)
    k.ball((0, -.15, 1.44), (.085, .03, .018), .015)
    k.ball((.036, -.158, 1.415), (.024, .03, .017), .012, mirror=True, cut=True)
    k.ball((.055, -.13, 1.355), (.02, .035, .03), .02, mirror=True, cut=True)
    claw_hand(k, (.35, -.19, .61), (-.03, -.2, -1), .35, .36, .027)
    for i in range(5):                                                         # one sleeve holds no hand
        a = i / 4 - .5
        k.tube([(-.49, -.06, .78), (-.53 + a * .08, -.14, .66), (-.55 + a * .28, -.2, .48), (-.6 + a * .42, -.22 + .05 * (i % 2), .3 + .06 * (i % 2)), (-.56 + a * .3, -.27, .16), (-.64 + a * .5, -.27, .1 + .09 * (i % 2))], [.03, .03, .025, .019, .012, .002], .02)
    for x in (-1, 1):                                                          # limbs from behind the coat
        for j, p in enumerate((((.12, .16, 1.1), (.36, .24, 1.36), (.58, .2, 1.46), (.7, .08, 1.32), (.64, .0, 1.18), (.57, .02, 1.24)),
                               ((.14, .18, .9), (.42, .28, 1.06), (.62, .22, 1.02), (.73, .1, .82), (.7, .0, .62), (.755, -.04, .5)),
                               ((.16, .16, .5), (.38, .22, .42), (.53, .12, .2), (.62, .0, .06), (.72, -.1, .05), (.77, -.12, .12)))):
            q = np.array(p) * (x, 1, 1) + (0, 0, .03 * x * (-1)**j)
            if x < 0:
                q[2:, 2] += .05 * np.array([1, 0, -1, -1.5])
                q[:, 2] = np.maximum(q[:, 2], .02)
            k.tube(q, [.055, .046, .036, .025, .014, .003], .03, n=9)
            line = curve(q, 9)
            for u in range(8, len(line) - 8, 3):
                k.ball(line[u] + (0, -.03 * (1 - u / len(line)) - .006, -.012), .0105, .008)
    k.rough(.05, .003, 11)
    k.mesh(skin, 'skin')
    for x in (-1, 1):
        bead((x * .036, -.152, 1.414), (.0125, .009, .007), eye)
        v = Sculpt((-.2, -.3, 1.0), (.2, .1, 1.35), .005)
        v.tube([(x * .02, -.12, 1.2), (x * .035, -.155, 1.12), (x * .012, -.172, 1.05)], [.004, .0055, .002], .004)
        v.mesh(vein, 'vein')


def lights(kind):
    for ob in [o for o in bpy.data.objects if o.type == 'LIGHT']:
        bpy.data.objects.remove(ob)
    mid = (0, 0, .95)
    if kind == 'cold':
        ambient('#54788a', .22)
        light((-2.2, 1.7, 2.6), mid, 1.3, 170, '#bfeaf2')
        light((2.4, 1.6, 1.9), mid, 1.2, 130, '#8fd6de')
        light((-1.0, -2.6, 3.0), mid, 1.4, 58, '#cfe4ea')
        light((1.8, -2.2, .3), mid, 1.5, 10, '#ffb070')
    elif kind == 'alarm':
        ambient('#5a1a18', .2)
        light((-2.2, 1.7, 2.4), mid, 1.3, 200, '#ff3a26')
        light((2.4, 1.6, 1.8), mid, 1.2, 190, '#ff4a2c')
        light((-1.0, -2.6, 3.0), mid, 1.4, 50, '#ff9d86')
    else:
        ambient('#000000', 0)


if __name__ == '__main__':
    out, scale = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 1
    os.makedirs(out, exist_ok=True)
    for name in sys.argv[3:] or ('stalker', 'screamer', 'crawler', 'bloom', 'captain'):
        new_scene(int(W * scale), int(H * scale), 24 if scale < 1 else 36)
        camera((0, -9, .75), (0, 0, TOP / 2), ortho=TOP)
        globals()[name]()
        for kind in ('cold', 'alarm', 'glow') if scale >= 1 else ('cold',):
            lights(kind)
            shoot(f'{out}/{name}-{kind}.png')
