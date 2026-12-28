"""The music, as layers that all fit together: D minor, 120 beats a minute, so a sixteenth is
an eighth of a second. The game fades layers in and out as panic moves (see game/music.gd).
Every piece loops: whatever rings past its end is folded back over its start."""

import numpy as np

import kit
from kit import RATE, bell, brass, drum, groan, growl, high, hz, keys, low, metal, noise, organ, pad, pulse, rush, saw, sine, space, strings, tick, voice

STEP = 0.125
BAR = 2.0


class Loop:
    def __init__(self, bars):
        self.n = int(bars * BAR * RATE)
        self.dry = np.zeros((2, self.n))
        self.wet = np.zeros((2, self.n))

    def add(self, x, at, gain=1.0, pan=0.0, send=0.3):
        """at is in seconds, pan from -1 to 1, send is how much of it the room echoes."""
        start = int(at * RATE) % self.n
        sides = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * gain
        while len(x):
            part = x[: self.n - start]
            for s in range(2):
                self.dry[s, start:start + len(part)] += part * sides[s]
                self.wet[s, start:start + len(part)] += part * sides[s] * send
            x, start = x[len(part):], 0

    def done(self, seconds=3.0, dark=3000, metal_=0.0, level=-20.0):
        echo = space(seconds, dark, metal_)
        fold = np.zeros((2, self.n))
        for i in range(0, echo.shape[1], self.n):
            part = echo[:, i:i + self.n]
            fold[:, : part.shape[1]] += part
        out = self.dry + np.fft.irfft(np.fft.rfft(self.wet) * np.fft.rfft(fold), self.n)
        out = np.fft.irfft(np.fft.rfft(out) * (np.fft.rfftfreq(self.n, 1 / RATE) > 28), self.n)
        # Even out the level by what a phone lets through, half and half with the whole of it.
        body = np.sqrt(np.mean(0.35 * out ** 2 + 0.65 * high(out, 200) ** 2))
        return kit.soft_limit(out * 10 ** (level / 20) / body)


def steps(pattern):
    """'x..o' as [(step, strength)]: x is loud, o is softer, and - is softer still."""
    return [(i, {"x": 1.0, "o": 0.6, "-": 0.35}[c]) for i, c in enumerate(pattern.replace(" ", "").replace("|", "")) if c in "xo-"]


def hum(loop, notes, gain, cut=700, every=8.0):
    """A low drone that never sits still: long notes that overlap."""
    total = loop.n / RATE
    for i in range(int(total / every)):
        for j, note in enumerate(notes):
            x = pad(note, every * 1.6, cut * kit.dice.uniform(0.7, 1.3), every * 0.7, every * 0.8)
            loop.add(x, i * every + j * every / len(notes) / 2, gain, kit.dice.uniform(-0.6, 0.6), 0.35)


# Between fights

def map_():
    """The theme: four chords, and a tune that never comes home."""
    m = Loop(16)
    chords = [("D2", "A2", "F3", "E4"), ("Bb1", "F2", "D3", "A3"), ("G1", "D2", "Bb2", "A3"), ("A1", "E2", "D3", "G3")]
    for i in range(4):
        for j, note in enumerate(chords[i]):
            m.add(pad(note, 11, 750, 2.5, 3.5), i * 8, 0.16, (-0.5, 0.4, -0.2, 0.6)[j], 0.5)
        m.add(keys(chords[i][0], 6), i * 8, 0.5, -0.2, 0.5)
        m.add(keys(chords[i][1], 6), i * 8 + 0.5, 0.35, -0.1, 0.5)
    tune = [(0, "A4"), (1.5, "F4"), (2, "E4"), (4, "D4"), (6, "E4"), (8, "F4"), (11, "D4"), (12, "A3"),
        (16, "A4"), (17.5, "Bb4"), (18, "A4"), (20, "G4"), (22, "D4"), (24, "E4"), (27, "G4"), (28, "Db4")]
    for at, note in tune:
        m.add(keys(note, 4.5, 0.6), at + kit.dice.uniform(0, 0.02), 0.42, 0.15, 0.8)
        m.add(bell(note, 5, 0.4), at + 0.25, 0.035, 0.5, 1.0)
    return m.done(4.5, 2600, 0.0, -23)


def radio():
    """The Trader's radio: a slow dance from long ago, on a bad signal."""
    m = Loop(16)
    chords = [("F2", "A3", "C4", "E4"), ("D2", "A3", "C4", "F4"), ("G2", "Bb3", "D4", "F4"), ("C2", "Bb3", "D4", "E4"),
        ("F2", "A3", "C4", "E4"), ("A2", "G3", "Db4", "E4"), ("D2", "A3", "C4", "F4"), ("C2", "Bb3", "D4", "E4")]
    for i, c in enumerate(chords):
        for half in range(2):
            at = i * 4 + half * 2
            m.add(kit.fall(int(0.9 * RATE), 0.8, 0.005) * kit.saws(hz(c[0]) * (1 if half == 0 else 1.5), int(0.9 * RATE), 2, 0.001), at, 0.5, 0, 0.2)
            for beat in (0.5, 1.0, 1.5):
                for note in c[1:]:
                    m.add(keys(note, 0.55, 0.3), at + beat + (0.04 if beat != 1 else 0), 0.24 if beat != 1 else 0.17, 0, 0.2)
    tune = [(0, "C5", 1.4), (1.5, "A4", 0.4), (2, "E5", 1.8), (4, "D5", 1.4), (5.5, "C5", 0.4), (6, "A4", 1.8),
        (8, "Bb4", 1.4), (9.5, "D5", 0.4), (10, "F5", 1.8), (12, "E5", 1.4), (13.5, "D5", 0.4), (14, "Bb4", 1.6),
        (16, "C5", 1.4), (17.5, "A4", 0.4), (18, "E5", 1.8), (20, "G5", 1.4), (21.5, "E5", 0.4), (22, "Db5", 1.6),
        (24, "D5", 1.4), (25.5, "F5", 0.4), (26, "A5", 1.8), (28, "G5", 0.9), (29, "E5", 0.9), (30, "C5", 1.7)]
    for at, note, long in tune:
        n = int(long * RATE)
        f = hz(note) * (1 + 0.007 * sine(5.4, n) * np.linspace(0, 1, n))
        m.add((sine(f, n) + 0.35 * sine(f * 2, n) + 0.2 * sine(f * 3, n)) * kit.swell(n, 0.06, 0.12), at, 0.5, 0, 0.5)
    m = m.done(1.2, 2500, 0.0, -20)
    x = kit.drive(kit.band(m.mean(0), 380, 2700, 3), 2.0) * 0.5
    n = len(x)
    # The signal comes and goes, in whole turns so that it loops.
    fade = 1 - 0.35 * (0.5 + 0.5 * np.sin(2 * np.pi * np.arange(n) / n * 3)) ** 4
    hiss = kit.band(noise(n), 900, 5000) * (0.02 + 0.05 * (1 - fade))
    pops = np.zeros(n)
    pops[kit.dice.integers(0, n, 260)] = kit.dice.uniform(-1, 1, 260) * 0.5
    x = x * fade + hiss + kit.band(pops, 700, 6000) * 0.8
    ends = int(0.01 * RATE)
    x[:ends] *= np.linspace(0, 1, ends)
    x[-ends:] *= np.linspace(1, 0, ends)
    return np.array([x, np.roll(x, 200)]) * 10 ** (-24 / 20) / np.sqrt(np.mean(x * x))


# In a fight, the bed is always there. One for each deck.

def bed1():
    """Cargo deck: an empty hold. Steel, drips, and three notes on a far-off bell."""
    m = Loop(16)
    hum(m, ["D2", "D3", "A2"], 0.2, 620)
    for at, note, g in [(0, "D4", 1), (3, "Eb4", 0.7), (4, "A3", 0.8), (16, "D4", 1), (19, "F4", 0.7), (20, "Eb4", 0.8), (27, "A4", 0.4)]:
        m.add(bell(note, 6), at, 0.16 * g, 0.4, 1.2)
    for at in (7, 13.5, 22.75, 29):
        m.add(metal(kit.dice.uniform(180, 420), 3.0, 10), at, 0.1, kit.dice.uniform(-0.9, 0.9), 1.5)
    for at in (2.25, 5.5, 5.75, 11, 14.25, 18.5, 24, 24.125, 30.5):
        n = int(0.12 * RATE)
        m.add(sine(kit.glide(900, 1900, 0.12), n) * kit.fall(n, 0.1), at, 0.07, kit.dice.uniform(-0.8, 0.8), 2.0)
    m.add(groan(47, 5), 9, 0.1, -0.6, 1.2)
    return m.done(4.5, 2600, 0.5, -25)


def bed2():
    """Crew deck: people lived here. A music box that has nearly wound down."""
    m = Loop(16)
    hum(m, ["D2", "F3", "C3"], 0.17, 560)
    box = [(0, "A5"), (0.5, "F5"), (1, "D5"), (1.75, "E5"), (4, "A5"), (4.5, "F5"), (5.1, "C5"), (8, "Bb5"), (8.5, "G5"), (9.1, "D5"), (10.2, "Eb5"),
        (16, "A5"), (16.5, "F5"), (17, "D5"), (17.8, "E5"), (20, "F5"), (20.6, "E5"), (21.4, "Db5"), (24.5, "D5"), (26, "A4")]
    for at, note in box:
        m.add(bell(hz(note) * (1 + 0.004 * np.sin(at)), 2.6, 0.8), at + kit.dice.uniform(0, 0.03), 0.085, 0.35, 1.3)
    for at, note in [(12, "D4"), (12.5, "Eb4"), (28, "F4"), (28.5, "E4")]: # breath behind a door
        m.add(voice(note, 3.5, "oo"), at, 0.12, -0.5, 1.2)
    for at in (6.5, 14.75, 22.5):
        m.add(low(metal(kit.dice.uniform(90, 160), 1.5, 8), 900), at, 0.25, kit.dice.uniform(-0.9, 0.9), 1.2)
    return m.done(3.6, 3000, 0.1, -25)


def bed3():
    """Command deck: something is in charge here. Low brass and a wrong chord."""
    m = Loop(16)
    hum(m, ["D2", "A2", "Eb3"], 0.2, 680)
    for at, notes in [(0, ("D2", "A2")), (8, ("Bb1", "F2")), (16, ("D2", "Ab2")), (24, ("A1", "Eb2"))]:
        for note in notes:
            m.add(brass(note, 5, 1.5, 900, 1.6), at, 0.13, -0.3, 0.8)
    for at, note in [(4, "D4"), (5, "A4"), (6, "Bb4"), (6.5, "A4"), (12, "Eb4"), (20, "D4"), (21, "Bb4"), (22, "A4"), (22.5, "Ab4"), (29, "Eb4")]:
        m.add(organ(note, 1.8, 0.2, 1.2), at, 0.035, 0.4, 1.6)
    for at in (3, 11, 19, 27): # a console still asking for an answer
        for k in range(2):
            m.add(sine(hz("D6"), int(0.09 * RATE)) * kit.swell(int(0.09 * RATE), 0.01, 0.03), at + k * 0.25, 0.03, 0.8, 2.0)
    return m.done(4.0, 2800, 0.25, -25)


# From 40 panic: a pulse under the bed. One for each deck.

def pulse1():
    m = Loop(8)
    line = ["D2 . D2 . D2 . F2 . D2 . D2 . Eb2 . D2 .", "D2 . D2 . D2 . F2 . A2 . Ab2 . F2 . Eb2 ."]
    for bar in range(8):
        for i, note in enumerate(line[bar % 4 == 3].split()):
            if note != ".":
                m.add(pulse(note, 0.24, 1100 + 700 * (i == 0) + 60 * bar), (bar * 16 + i) * STEP, 0.4 if i % 8 == 0 else 0.3, 0, 0.12)
        for i, g in steps("....o.......o..-"):
            m.add(low(metal(310, 0.3, 6), 5000), (bar * 16 + i) * STEP, 0.13 * g, 0.4, 0.7)
    return m.done(1.8, 2500, 0.3, -21)


def pulse2():
    """Plucked, in threes against the beat, like a clock with a limp."""
    m = Loop(8)
    for bar in range(8):
        root = ["D", "D", "Bb", "A"][bar // 2]
        low_, high_ = (root + ("2" if root == "D" else "1")), {"D": "A2", "Bb": "F2", "A": "E2"}[root]
        for i, g in steps("x..o..x...o.x.o."):
            m.add(pulse(low_ if g == 1 else high_, 0.3, 1000, 2.0), (bar * 16 + i) * STEP, 0.36 * g + 0.05, 0, 0.15)
        for i, note in zip((0, 3, 6, 10, 12), ("A4", "F4", "D4", "E4", "D4")):
            m.add(keys(note, 0.5, 0.2), (bar * 16 + i) * STEP, 0.12, 0.45, 0.6)
        for i, g in steps("-.-.-.-.-.-.-.--"):
            m.add(tick(0.03, 7000), (bar * 16 + i) * STEP, 0.1 * g, -0.4, 0.3)
    return m.done(1.4, 3200, 0.0, -21)


def pulse3():
    """The engines are close: sixteenths that open and shut."""
    m = Loop(8)
    for bar in range(8):
        root = ["D2", "D2", "Eb2", "D2", "F2", "F2", "Eb2", "Db2"][bar]
        for i in range(16):
            open_ = 0.5 + 0.5 * np.sin(2 * np.pi * (bar * 16 + i) / 64)
            m.add(pulse(hz(root) * (2 if i % 8 in (3, 6) else 1), 0.13, 500 + 1500 * open_, 3.5), (bar * 16 + i) * STEP, 0.38 if i % 4 == 0 else 0.24, 0.15 * (-1) ** i, 0.1)
        for i, g in steps("x.......o......."):
            m.add(drum(58, 0.5, 0.3), (bar * 16 + i) * STEP, 0.4 * g, 0, 0.2)
    return m.done(1.6, 2600, 0.2, -21)


# From 65 and from 90 panic. These sit on top of any of the above.

def chase():
    """Low strings and big drums."""
    m = Loop(16)
    figures = ["D3 A3 D3 D3 F3 D3 D3 Eb3 D3 A3 D3 D3 F3 D3 Eb3 D3", "D3 Bb3 D3 D3 A3 D3 D3 F3 D3 Bb3 D3 D3 A3 F3 Eb3 D3"]
    for bar in range(16):
        for i, note in enumerate(figures[(bar // 4) % 2].split()):
            loud = 1.0 if i % 8 in (0, 3, 6) else 0.55
            m.add(strings(note, 0.14, 0.008, 0.06, 2200 + 1400 * loud), (bar * 16 + i) * STEP, 0.3 * loud, -0.35, 0.35)
            if i % 8 in (0, 3, 6):
                m.add(strings(hz(note) * 2, 0.13, 0.008, 0.06, 3800), (bar * 16 + i) * STEP, 0.13, 0.35, 0.45)
        for i, g in steps(["x.....o.x..o....", "x.....o.x..o..oo"][bar % 2] if bar % 8 != 7 else "x..x..x.o.o.oooo"):
            m.add(drum(66 if g == 1 else 88, 0.8, 0.6), (bar * 16 + i) * STEP, 0.6 * g, -0.15 if g == 1 else 0.25, 0.4)
        for i, g in steps("..-...-...-...-."):
            m.add(tick(0.05, 5500), (bar * 16 + i) * STEP, 0.3 * g, 0.5, 0.3)
    return m.done(1.8, 3200, 0.15, -20)


def dread():
    """Close to breaking: a high, sour cluster that climbs, over a siren and falling steel."""
    m = Loop(16)
    for half in range(4):
        at = half * 8
        for j, note in enumerate(["D5", "Eb5", "A5", "Bb5"][: 2 + half % 3]):
            n = int(9 * RATE)
            shiver = 0.65 + 0.35 * sine(11 + j, n)
            m.add(strings(note, 9, 3.5, 1.6, 5200) * shiver, at, 0.1, (-0.7, 0.7, -0.3, 0.3)[j], 0.7)
        n = int(8 * RATE)
        siren = hz("D4") * (1 + 0.06 * np.sin(2 * np.pi * np.arange(n) / RATE / 2)) # one turn for each bar
        m.add(low(saw(siren, n) + saw(siren * 1.008, n), 1300) * kit.swell(n, 2, 2), at, 0.055, 0.2, 0.9)
        rise = rush(300, 5200, 3.0, 1.2, 2.9)
        m.add(rise, at + 5, 0.28, -0.2, 0.4)
        m.add(brass("D2", 3.0, 0.02, 2600, 4.0), at, 0.26, 0, 0.6)
        m.add(brass("Eb3", 3.0, 0.02, 2200, 4.0), at, 0.12, 0.3, 0.6)
        m.add(metal(230, 2.5, 12, 0.8, 0.9), at, 0.2, -0.4, 0.8)
    for bar in range(16):
        for i, g in steps("o.o.o.o.o.o.o.o."):
            m.add(low(drum(120, 0.16, 0.9), 2600), (bar * 16 + i) * STEP, 0.16 * g, 0.4 * (-1) ** (i // 2), 0.2)
    return m.done(2.6, 4200, 0.3, -21)


# Each boss has a piece of its own in place of the bed.

def matron():
    """Heavy and lopsided: three, three, two, and something breathing under it."""
    m = Loop(16)
    hum(m, ["D2", "Eb2"], 0.14, 480)
    for bar in range(16):
        for i, g in steps("x.....x.....o...") if bar % 4 != 3 else steps("x.....x.....x.oo"):
            m.add(drum(50, 1.2, 0.7, 3.0), (bar * 16 + i) * STEP, 0.7 * g, 0, 0.5)
            m.add(low(metal(140, 0.8, 9), 3000), (bar * 16 + i) * STEP, 0.2 * g, 0.3, 0.7)
        if bar % 2 == 0:
            for at, note, long in [(0, "D2", 0.8), (0.75, "D2", 0.8), (1.5, "Eb2", 2.2)] if bar % 8 != 6 else [(0, "F2", 0.8), (0.75, "Eb2", 0.8), (1.5, "Db2", 2.2)]:
                m.add(brass(note, long, 0.03, 1500, 4.0), bar * BAR + at, 0.34, -0.25, 0.4)
                m.add(brass(hz(note) * 2, long, 0.03, 1700, 3.0), bar * BAR + at, 0.14, 0.25, 0.4)
        if bar % 4 == 1:
            m.add(growl(38, 30, 3.0, 17, (260, 620, 1500), 1.0), bar * BAR, 0.24, 0.5, 0.6)
        for i, g in steps("..-.--..-.-..--.") if bar % 2 else []: # legs
            m.add(kit.band(tick(0.03, 2500), 2000, 5000), (bar * 16 + i) * STEP, 0.5 * g, 0.7 - i * 0.09, 0.8)
    return m.done(2.8, 2400, 0.4, -21)


def choir():
    """Voices, first together, then not."""
    m = Loop(16)
    chords = [("D3", "A3", "D4", "F4"), ("Db3", "Ab3", "D4", "F4"), ("Bb2", "F3", "D4", "Gb4"), ("A2", "E3", "Db4", "G4")]
    for i in range(8):
        for j, note in enumerate(chords[i % 4]):
            bend = 1 + (i // 4) * 0.012 * (-1) ** j # the second time round they drift apart
            m.add(voice(hz(note) * bend, 4.8, "ah" if i % 4 > 1 else "oh", 0.5, 1.2), i * 4, 0.19, (-0.6, 0.3, -0.2, 0.6)[j], 0.8)
    for bar in range(16): # a chant under it
        for i, g in steps("x...o.o.x...o..."):
            m.add(voice("D3" if i < 8 else "Eb3", 0.32, "oh", 0.02, 0.15, 3), (bar * 16 + i) * STEP, 0.2 * g, 0.15, 0.5)
        for i, g in steps("x.......x......."):
            m.add(drum(54, 1.0, 0.25), (bar * 16 + i) * STEP, 0.4 * g, 0, 0.6)
    for at, note in [(6, "A5"), (14, "Bb5"), (22, "A5"), (30, "Ab5")]:
        m.add(voice(note, 3.0, "oo", 1.0, 1.5, 3), at, 0.13, 0.5, 1.4)
    return m.done(4.2, 3200, 0.0, -21)


def captain():
    """The map's theme again, as a funeral march on an organ that has been under water."""
    m = Loop(16)
    chords = [("D2", "A2", "D3", "F3"), ("Bb1", "F2", "D3", "F3"), ("G1", "D2", "Bb2", "D3"), ("A1", "E2", "Db3", "G3")]
    tune = [("A4", 1.5), ("F4", 0.5), ("E4", 1), ("D4", 1), ("F4", 1.5), ("E4", 0.5), ("D4", 1), ("A3", 1), ("Bb4", 1.5), ("A4", 0.5), ("G4", 1), ("D4", 1), ("E4", 1.5), ("G4", 0.5), ("Db4", 2)]
    for turn in range(2):
        at = turn * 16.0
        for note, long in tune:
            m.add(organ(note, long, 0.04, 0.2), at, 0.12, 0.2, 0.7)
            if turn:
                m.add(brass(note, long, 0.05, 2300, 2.5), at, 0.1, -0.3, 0.6)
            at += long
        for i in range(4):
            for note in chords[i]:
                m.add(organ(note, 4.0, 0.05, 0.4), turn * 16 + i * 4, 0.085, -0.15, 0.6)
    for bar in range(16):
        for i, g in steps("x.....x.x......." if bar % 2 == 0 else "x.....x.x...o.o."):
            m.add(drum(56, 1.0, 0.5, 2.5), (bar * 16 + i) * STEP, 0.55 * g, -0.1, 0.5)
        for i, g in steps("....x..o....x-oo" if bar % 4 != 3 else "....x..oxoxoxoxo"):
            m.add(kit.band(noise(int(0.2 * RATE)), 700, 6500) * kit.fall(int(0.2 * RATE), 0.16) + drum(190, 0.2, 0.2), (bar * 16 + i) * STEP, 0.16 * g, 0.2, 0.5)
    return m.done(3.4, 3000, 0.1, -20)


ALL = {"map": map_, "radio": radio, "bed1": bed1, "bed2": bed2, "bed3": bed3, "pulse1": pulse1, "pulse2": pulse2, "pulse3": pulse3,
    "chase": chase, "dread": dread, "matron": matron, "choir": choir, "captain": captain}
