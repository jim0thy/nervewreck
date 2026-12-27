"""The four crew. Usage: python crew.py OUT_DIR [scale] [name ...]

Each is rendered from the front for the crew screen, and from behind in cold and alarm light for the fight.
"""
import os
import sys
import numpy as np
from sculpt import *

W, H = 560, 520
COLOURS = {'Marine': ('#b4552c', '#4a1c0e'), 'Medic': ('#a9cfc6', '#3f6660'), 'Engineer': ('#d9a02c', '#5c3b0a'), 'Android': ('#8d92b4', '#2f3350')}


def person(who):
    main = stuff('suit', *COLOURS[who], rough=.36, bump=.07, grain=26, wear='#d8d4c8', coat=.45)
    cloth = stuff('cloth', '#3a4046', '#101316', rough=.85, bump=.6, grain=70)
    dark = stuff('dark', '#2b3036', '#0b0d0f', rough=.45, bump=.25, metal=.4, grain=50, wear='#8a9096')
    glass = stuff('glass', '#0c1a20', rough=.06, coat=1, bump=0)
    lamp = stuff('lamp', '#ffffff', bump=0, glow='#fff0cf' if who != 'Android' else '#9fe4ff', power=14)
    red = stuff('red', '#ff4030', bump=0, glow='#ff2a18', power=8)
    white = stuff('white', '#eef4f0', '#a9b5b0', rough=.5, bump=.1)
    lean = who == 'Android'
    wide = {'Marine': 1.12, 'Medic': .95, 'Engineer': 1.05, 'Android': .92}[who]
    # under-suit
    c = Sculpt((-.72, -.4, -.2), (.72, .42, .75), .0075)
    c.tube([(0, .02, .62), (0, .02, .42)], [.088, .095], .03)
    c.ball((0, .02, .14), (.225 * wide, .15, .29), .04)
    c.ball((0, .02, -.2), (.2 * wide, .14, .2), .04)
    c.tube([(.2 * wide, .03, .33), (.34 * wide, .04, .25), (.41 * wide, .05, .06), (.42 * wide, .02, -.2)], [.09, .092, .078, .074], .03, mirror=True)
    for i in range(5):
        c.ring((0, .02, .47 + i * .024), .094, .012, .006)
    for i in range(6):
        for x in (-1, 1):
            c.ring((x * (.385 + .006 * i) * wide, .05, .12 - .045 * i), .078, .009, .02, turn=(0, x * (-20 + i * 5), 0))
    c.rough(.08, .004, 2)
    c.mesh(cloth, 'cloth')
    # armour
    s = Sculpt((-.72, -.45, -.22), (.72, .5, .75), .0065)
    s.box((0, -.13, .2), (.215 * wide, .13, .215), .075, .02, turn=(-6, 0, 0))
    s.box((0, .17, .2), (.2 * wide, .11, .22), .06, .02, turn=(5, 0, 0))
    s.ring((0, .01, .44), .15, .036, .03, squash=1.1)
    s.box((0, .02, .385), (.2 * wide, .12, .05), .045, .04)
    r = .165 if who == 'Marine' else .14 if not lean else .122
    s.ball((.325 * wide, .03, .315), (r, r * .95, r * .85), .01, turn=(0, 28, 0), mirror=True)
    s.ball((.37 * wide, .035, .235), (r * .82, r * .85, r * .75), .006, turn=(0, 30, 0), mirror=True)
    s.box((0, -.27, .2), (.004, .06, .2), .002, .012, cut=True)
    s.box((0, -.25, .09), (.25, .06, .004), .002, .012, cut=True)
    s.box((0, .28, .3), (.13, .05, .004), .002, .012, cut=True)
    s.mesh(main, 'armour')
    k = Sculpt((-.72, -.5, -.22), (.72, .62, 1.12), .0065)
    # back unit: air tanks or a frame, seen all through every fight
    if lean:
        k.tube([(0, .29, .4), (0, .32, .2), (0, .3, -.1)], [.03, .035, .03], .01)
        for i in range(6):
            k.box((0, .31, .38 - i * .07), (.06, .035, .022), .01, .005)
    else:
        k.box((0, .3, .19), (.15 * wide, .06, .2), .03, .01)
        for x in (-1, 1):
            k.tube([(x * .082 * wide, .37, .34), (x * .082 * wide, .37, .02)], [.062, .062], .008)
            k.ball((x * .082 * wide, .37, .37), (.05, .05, .045), .006)
            for z in (.27, .1):
                k.ring((x * .082 * wide, .37, z), .063, .007, .004)
        k.tube([(.09, .37, .42), (.17, .3, .5), (.15, .18, .52)], [.016, .016, .016], .006, mirror=True)
    if who == 'Marine':                                                    # rifle over the shoulder
        k.box((.33, .36, .3), (.035, .04, .22), .012, .006, turn=(0, -14, 0))
        k.tube([(.275, .36, .5), (.2, .36, .82)], [.02, .017], .005)
        k.box((.225, .36, .72), (.03, .03, .035), .008, .004, turn=(0, -14, 0))
        k.box((.27, .41, .45), (.018, .03, .09), .008, .004, turn=(0, -14, 0))
    if who == 'Engineer':                                                  # wrench and a coil of cable
        k.tube([(-.3, .36, .02), (-.41, .36, .62)], [.024, .021], .005)
        k.ring((-.425, .36, .7), .058, .022, .008, turn=(90, 0, 0), squash=1.4)
        k.box((-.436, .36, .765), (.034, .06, .05), .004, .004, turn=(0, -10, 0), cut=True)
        k.ring((.3, .36, .1), .09, .018, .004, turn=(80, 0, 20))
        k.ring((.3, .38, .1), .075, .016, .004, turn=(80, 0, 20))
    # chest kit
    k.box((-.1 * wide, -.275, .1), (.055, .03, .045), .012, .004)
    k.box((.1 * wide, -.275, .1), (.055, .03, .045), .012, .004)
    k.tube([(.17 * wide, -.2, .4), (.145 * wide, -.275, .25), (.13 * wide, -.27, 0)], [.02, .02, .02], .004, mirror=True)
    k.mesh(dark, 'kit')
    # helmet
    h = Sculpt((-.32, -.36, .42), (.32, .36, 1.1), .0055)
    g = Sculpt((-.32, -.36, .42), (.32, .36, 1.1), .0055)
    if who == 'Marine':
        h.ball((0, .02, .755), (.185, .205, .2), .03)
        h.box((0, -.09, .64), (.12, .13, .075), .045, .04)
        h.box((0, .02, .955), (.022, .16, .02), .01, .02)
        h.box((0, -.215, .765), (.145, .07, .045), .02, .015, cut=True)
        g.box((0, -.125, .765), (.143, .065, .05), .045, .01)
        h.box((.19, .0, .73), (.022, .06, .06), .015, .01, mirror=True)
        lamps = [((.195, -.06, .845), .02), ((-.195, -.06, .845), .02)]
    elif who == 'Medic':
        h.ball((0, .02, .745), (.18, .195, .195), .02)
        h.ball((0, -.17, .745), (.15, .13, .13), .02, cut=True)
        g.ball((0, -.03, .745), (.156, .165, .15), .01)
        h.box((.18, .02, .74), (.02, .045, .045), .018, .01, mirror=True)
        h.box((0, .17, .74), (.07, .05, .1), .02, .015)
        lamps = [((.186, -.04, .83), .016), ((-.186, -.04, .83), .016)]
    elif who == 'Engineer':
        h.ball((0, .02, .765), (.18, .2, .185), .02)
        h.ball((0, .01, .82), (.215, .24, .03), .02)
        h.box((0, -.11, .635), (.1, .1, .06), .035, .03)
        for x in (-1, 0, 1):
            h.tube([(x * .07, -.17, .87), (x * .075, .02, .955), (x * .07, .19, .87)], [.014, .016, .014], .012)
        h.box((0, -.215, .745), (.14, .08, .042), .02, .012, cut=True)
        g.box((0, -.12, .745), (.138, .07, .048), .045, .01)
        lamps = [((0, -.232, .885), .034)]
    else:
        h.ball((0, .02, .77), (.145, .175, .19), .03)
        h.ball((0, -.05, .66), (.095, .115, .09), .05)
        h.ball((0, -.2, .755), (.105, .09, .13), .02, cut=True)
        g.ball((0, -.035, .755), (.115, .13, .14), .01)
        h.box((0, .02, .9), (.004, .2, .1), .002, .008, cut=True)
        h.ring((.15, .03, .76), .04, .012, .008, turn=(0, 90, 0))
        h.ring((-.15, .03, .76), .04, .012, .008, turn=(0, 90, 0))
        lamps = [((.15, .03, .76), .024), ((-.15, .03, .76), .024)]
    low = -.095                                                            # how far the head sits down into the collar
    h.mesh(main, 'helmet').location.z = low
    g.mesh(glass, 'visor').location.z = low
    for (x, y, z), r in lamps:
        bead((x, y, z + low), r, lamp)
    if lean:                                                               # one line of light for a face, and down the back
        for i in range(9):
            a = (i - 4) / 4
            bead((a * .062, -.166 + a * a * .02, .765 + low), (.009, .006, .005), lamp)
        block((0, .204, .76 + low), (.006, .006, .07), lamp, 0)
        for i in range(5):
            block((0, .347, .345 - i * .07), (.02, .003, .004), lamp, 0)
    if who == 'Medic':
        for y, sx in ((-.262, 1), (.436, 1)):
            z = .28 if y < 0 else .2
            block((0, y, z), (.05, .008, .017), white, .003)
            block((0, y, z), (.017, .009, .05), white, .003)
        block((0, .43, .2), (.085, .006, .085), stuff('patch', '#1f8a60', '#0f4a34', rough=.5, bump=.1), .01)
    for x in (-.1, .1):
        bead((x * wide - .028, -.307, .12), .007, red if x < 0 else lamp)
    if not lean:
        bead((.0, .365, .33), .011, red if who == 'Marine' else lamp)


def lights(kind):
    for ob in [o for o in bpy.data.objects if o.type == 'LIGHT']:
        bpy.data.objects.remove(ob)
    mid = (0, 0, .5)
    if kind == 'front':
        ambient('#6a8796', .35)
        light((-1.8, -2.4, 2.2), mid, 1.1, 120, '#fff0dc')
        light((2.3, 1.2, 1.6), mid, 1, 130, '#8fe0ee')
        light((-2.2, 1.4, 1.2), mid, 1, 70, '#8fe0ee')
    else:
        # From behind, the room ahead lights their edges.
        cold = kind == 'cold'
        ambient('#54788a' if cold else '#5a1a18', .25)
        light((-1.9, -1.9, 2.2), mid, 1.2, 150, '#c4ecf2' if cold else '#ff4028')
        light((2.0, -1.8, 1.8), mid, 1.2, 120, '#9ad8e0' if cold else '#ff5030')
        light((.8, 2.6, 2.6), mid, 1.6, 42, '#dfe8e6' if cold else '#ffb09a')


if __name__ == '__main__':
    out, scale = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 1
    os.makedirs(out, exist_ok=True)
    for name in sys.argv[3:] or COLOURS:
        for side in (-1, 1):
            new_scene(int(W * scale), int(H * scale), 24 if scale < 1 else 36)
            camera((side * -1.2, side * 6, .75), (0, 0, .42), ortho=1.16)
            person(name)
            for kind in ('front',) if side < 0 else ('cold', 'alarm') if scale >= 1 else ('cold',):
                lights(kind)
                shoot(f'{out}/{name}-{kind}.png')
