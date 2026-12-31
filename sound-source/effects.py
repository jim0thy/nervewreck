"""The sound effects. Tuned ones use the notes D F G A C, so they fit whatever music is playing."""

import numpy as np
from scipy.signal import fftconvolve, resample_poly

import kit
from kit import RATE, band, bell, drive, drum, fall, glide, groan, growl, high, hz, keys, low, metal, noise, pulse, rush, saws, sine, space, strings, swell, tick, voice, brass

RATE_OUT = 32000


def over(*layers):
    """Lays sounds over each other: (sound, gain, seconds in)."""
    layers = [(tuple(x) + (1.0, 0.0)[len(x) - 1:]) if isinstance(x, tuple) else (x, 1.0, 0.0) for x in layers]
    out = np.zeros(max(int(at * RATE) + len(x) for x, _, at in layers))
    for x, gain, at in layers:
        start = int(at * RATE)
        out[start:start + len(x)] += x * gain
    return out


def tone(start, end, seconds, attack=0.002):
    n = int(seconds * RATE)
    return sine(glide(start, end, seconds), n) * fall(n, seconds, attack)


def burst(cut, seconds, floor=60):
    """A bang of noise that darkens as it dies."""
    n = int(seconds * RATE)
    return kit.moving(noise(n), floor + cut * np.exp(-np.arange(n) / RATE * 9 / seconds), 0.8) * fall(n, seconds, 0.0008)


def crack(seconds=0.05):
    return drive(high(noise(int(seconds * RATE)), 1500) * fall(int(seconds * RATE), seconds, 0.0003), 4)


def chime(notes, gap, long=0.9, bright=0.7):
    """Bells one after another, with a felt piano an octave down to give them weight."""
    return over(*[(bell(n, long, bright), 0.5, i * gap) for i, n in enumerate(notes)], *[(keys(hz(n) / 2, long, 0.3), 0.6, i * gap) for i, n in enumerate(notes)])


def thud(freq=60, seconds=0.35):
    """Low, with a knock a phone can play."""
    return over(tone(freq * 2.6, freq * 0.6, seconds), (tone(freq * 7, freq * 2.5, 0.09), 0.5), (burst(1800, 0.09), 0.5))


# Impacts: what a hit feels like, whatever dealt it. Bigger for more damage.

def shot0():
    return over((thud(80, 0.22), 0.8), (burst(3000, 0.14), 0.6))


def shot1():
    return over((thud(62, 0.4), 1.0), (burst(4200, 0.32), 0.8), (metal(210, 0.3, 7), 0.2))


def shot2():
    return drive(over((thud(46, 0.8), 1.3), (burst(6000, 0.7), 1.0), crack(0.04), (metal(120, 1.0, 10), 0.4), (tone(90, 26, 1.0), 0.8, 0.03)), 1.8)


# Weapons

def rifle():
    shots = []
    for i, at in enumerate((0, 0.075, 0.15)):
        shots += [(crack(0.035), 0.8, at), (burst(5200, 0.12), 1.0, at), (tone(190, 60, 0.09), 0.9, at), (tick(0.02, 4000), 0.25, at + 0.05)]
    return drive(over(*shots), 1.6)


def shotgun():
    rack = over((band(noise(int(0.05 * RATE)), 900, 4500) * fall(int(0.05 * RATE), 0.05), 1.0), (metal(620, 0.1, 6), 0.5), (band(noise(int(0.06 * RATE)), 1300, 6000) * fall(int(0.06 * RATE), 0.05), 1.0, 0.11), (metal(840, 0.12, 6), 0.5, 0.11))
    return over((drive(over(crack(0.05), (burst(4200, 0.5), 1.4), (tone(150, 38, 0.4), 1.4)), 2.4), 1.0), (rack, 0.35, 0.36))


def flare():
    n = int(0.9 * RATE)
    fizz = high(noise(n), 2500) * (0.5 + 0.5 * np.abs(low(noise(n), 60) * 12)) * swell(n, 0.05, 0.7)
    return over((rush(500, 4200, 0.4, 1.5, 0.05), 0.9), (fizz, 0.4, 0.05), (crack(0.03), 0.6), (tone(700, 1500, 0.35, 0.02), 0.2))


def blast():
    return drive(over(crack(0.06), (burst(5500, 1.1), 1.5), (tone(130, 24, 1.1), 1.6), (rush(1500, 200, 0.9, 0.7, 0.05), 0.5, 0.08), (metal(170, 0.9, 12), 0.35, 0.05)), 2.2)


def punch():
    whirr = saws(glide(180, 620, 0.12), int(0.12 * RATE), 3) * swell(int(0.12 * RATE), 0.05, 0.02)
    return over((low(whirr, 2500), 0.35), (thud(70, 0.3), 1.2, 0.1), (metal(330, 0.35, 8), 0.5, 0.1), (crack(0.02), 0.5, 0.1))


def rivet():
    return over((burst(6000, 0.07), 0.9), (thud(110, 0.1), 0.8), (metal(1150, 0.28, 7, 1.0, 0.7), 0.5, 0.02), (rush(6000, 2500, 0.16, 1.0), 0.3, 0.05))


def rail():
    charge = over((sine(glide(220, 1760, 0.26), int(0.26 * RATE)) * swell(int(0.26 * RATE), 0.22, 0.01), 0.35), (saws(glide(110, 880, 0.26), int(0.26 * RATE), 3) * swell(int(0.26 * RATE), 0.22, 0.01), 0.25))
    return over(charge, (drive(over(crack(0.05), (tone(3200, 110, 0.4), 0.8), (burst(7000, 0.4), 0.8), (tone(120, 30, 0.6), 1.2)), 1.8), 1.0, 0.25), (metal(900, 1.0, 8, 0.7, 0.8), 0.2, 0.27))


def frost():
    n = int(0.6 * RATE)
    shards = [(bell(kit.dice.uniform(2200, 5200), 0.25), 0.14, 0.05 + i * 0.035) for i in range(9)]
    return over((rush(6500, 900, 0.6, 0.9, 0.04), 0.9), (high(noise(n), 5000) * fall(n, 0.5), 0.3), *shards)


def turret():
    return over(*[(over((crack(0.02), 0.6), (burst(3500, 0.07), 0.8), (tone(320, 120, 0.06), 0.7)), 1.0 - i * 0.1, i * 0.06) for i in range(4)], (saws(glide(420, 300, 0.3), int(0.3 * RATE), 2) * fall(int(0.3 * RATE), 0.3), 0.08))


# Other cards

def calm():
    n = int(1.1 * RATE)
    return over((low(rush(1500, 320, 1.1, 0.8, 0.3), 2400), 1.0), (keys("D4", 1.2, 0.6), 0.3, 0.05), (keys("A4", 1.2, 0.6), 0.22, 0.12))


def fear():
    n = int(0.5 * RATE)
    return over((strings("D5", 0.5, 0.25, 0.1, 5000) + strings("Eb5", 0.5, 0.25, 0.1, 5000), 0.3), (rush(400, 2600, 0.45, 1.5, 0.4), 0.7))


def guard():
    return over((thud(95, 0.2), 0.9), (metal(240, 0.55, 9, 0.8), 0.7), (burst(3500, 0.06), 0.5))


def inject():
    hiss = high(noise(int(0.16 * RATE)), 3500) * fall(int(0.16 * RATE), 0.14, 0.01)
    return over((tick(0.02, 2500), 0.7), (hiss, 0.7, 0.04), *[(tone(74, 40, 0.13), 1.0, 0.2 + t) for t in (0, 0.13, 0.32, 0.43)], *[(tone(230, 100, 0.06), 0.35, 0.2 + t) for t in (0, 0.13, 0.32, 0.43)])


def bandage():
    rip = band(noise(int(0.28 * RATE)), 1200, 5500) * (0.4 + 0.6 * (sine(46, int(0.28 * RATE)) > 0)) * swell(int(0.28 * RATE), 0.1, 0.06)
    return over((rip, 0.7), (keys("F4", 1.0, 0.6), 0.4, 0.26), (keys("A4", 1.0, 0.6), 0.35, 0.34))


def defib():
    whine = sine(glide(500, 2400, 0.4), int(0.4 * RATE)) * swell(int(0.4 * RATE), 0.35, 0.02)
    return over((whine, 0.2), (drive(over(crack(0.08), (thud(60, 0.4), 1.4), (saws(100, int(0.2 * RATE), 3) * fall(int(0.2 * RATE), 0.2), 0.6)), 2), 1.0, 0.4))


def scan():
    return over(*[(bell(n, 0.25, 0.3), 0.5, i * 0.07) for i, n in enumerate(("D6", "A6", "D6"))], (rush(1200, 5000, 0.3, 3, 0.15), 0.25))


def build():
    ratchet = [(over((metal(700 + i * 90, 0.07, 5), 0.6), (tick(0.015, 3000), 0.7)), 1.0, i * 0.055) for i in range(5)]
    hum = low(saws(glide(60, 146.8, 0.5), int(0.5 * RATE), 3), 1500) * swell(int(0.5 * RATE), 0.2, 0.25)
    return over(*ratchet, (thud(90, 0.18), 0.9, 0.3), (hum, 0.4, 0.3))


def device():
    return over(*[(pulse(n, 0.12, 2400), 0.5, i * 0.07) for i, n in enumerate(("D3", "D3", "A3"))], (metal(520, 0.2, 6), 0.25))


# The crew

def hurt():
    rip = band(noise(int(0.16 * RATE)), 1800, 7000) * swell(int(0.16 * RATE), 0.05, 0.1)
    return drive(over((rip, 0.8), (thud(66, 0.4), 1.3, 0.06), (burst(2600, 0.22), 0.9, 0.06)), 1.6)


def choke():
    n = int(0.6 * RATE)
    gasp = sum(kit.ring(noise(n), f, 6) * g for f, g in ((850, 1), (1700, 0.7), (3200, 0.4)))
    return over((gasp * swell(n, 0.4, 0.05) * 0.8, 1.0), (rush(2600, 250, 0.45, 1.0), 0.7, 0.05), (tone(220, 80, 0.45, 0.02), 0.5))


def breath():
    """In and out through a mask. It plays round and round."""
    n = int(4.0 * RATE)
    x = noise(n)
    x = sum(kit.ring(np.concatenate([x[-RATE:], x]), f, 3)[RATE:] * g for f, g in ((620, 1), (1350, 0.8), (2700, 0.5)))
    return x


def beat():
    def thump(f, g):
        return over((tone(f * 1.5, f * 0.65, 0.17), 1.0 * g), (tone(f * 4.2, f * 1.9, 0.08), 0.5 * g), (low(noise(int(0.05 * RATE)), 900) * fall(int(0.05 * RATE), 0.05), 0.6 * g))
    return over(thump(54, 1.0), (thump(44, 0.75), 1.0, 0.17))


# The threats

def crawler():
    legs = [(over((band(noise(int(0.03 * RATE)), 1800, 5200) * fall(int(0.03 * RATE), 0.03), 0.8), (metal(1500, 0.05, 4), 0.2)), 0.6 + 0.08 * (i % 3), i * 0.052 + kit.dice.uniform(0, 0.012)) for i in range(7)]
    return over(*legs, (growl(150, 70, 0.55, 45, (700, 1500, 3300)), 0.9, 0.3), (burst(2500, 0.2), 0.6, 0.36))


def screamer():
    n = int(1.0 * RATE)
    f = glide(520, 1150, 1.0, 0.5) * (1 + 0.05 * sine(27, n) + 0.04 * low(noise(n), 60) * 12)
    x = drive(sum(kit.saw(f * k, n) for k in (1, 1.06, 1.49)) / 3 + 0.4 * noise(n), 2)
    return sum(kit.ring(x, c, 4) * g for c, g in ((1100, 1), (2300, 0.9), (3600, 0.6))) * swell(n, 0.09, 0.4)


def stalker():
    return over((growl(82, 40, 1.1, 22, (320, 850, 2100), 0.18), 1.0), (tone(70, 34, 0.9, 0.1), 0.6), *[(tick(0.02, 2500), 0.35, 0.05 + i * 0.09) for i in range(4)])


def bloom():
    n = int(0.9 * RATE)
    bubbles = [(tone(f, f * 1.9, 0.07, 0.01), 0.35, at) for f, at in zip(kit.dice.uniform(220, 700, 12), np.sort(kit.dice.uniform(0, 0.7, 12)))]
    return over((low(noise(n), 700) * swell(n, 0.4, 0.4), 1.4), (tone(55, 130, 0.7, 0.3), 0.8), *bubbles, (rush(700, 2600, 0.35, 1.2, 0.05), 0.5, 0.5))


def egg():
    return over((low(burst(1200, 0.25), 900), 1.2), (tone(120, 70, 0.3), 0.8), (tone(300, 520, 0.08, 0.01), 0.3, 0.1))


def hatchling():
    return over(*[(growl(620 + i * 70, 900 + i * 90, 0.09, 60, (1500, 2900, 4200), 0.01), 0.9 - i * 0.1, i * 0.075) for i in range(5)])


def hatch():
    wet = over(*[(crack(0.02), 0.5, at) for at in (0, 0.05, 0.12, 0.16)], (low(burst(3500, 0.4), 2500), 1.2, 0.12), (rush(500, 1600, 0.25, 1.2, 0.1), 0.6, 0.15))
    return over(wet, (hatchling(), 0.7, 0.32))


def runner():
    return over(*[(band(noise(int(0.022 * RATE)), 2600, 7000) * fall(int(0.022 * RATE), 0.022), 0.9 - i * 0.04, i * 0.036) for i in range(12)], (growl(480, 760, 0.22, 50, (1400, 2700, 4000)), 0.4, 0.1))


def stowaway():
    """Boards creak, then the lid claps shut."""
    creak = [(groan(150 + i * 26, 0.28), 0.5, i * 0.16) for i in range(3)]
    return over(*creak, (thud(105, 0.25), 1.2, 0.55), (metal(260, 0.3, 7), 0.4, 0.55), (crack(0.03), 0.5, 0.56), (growl(120, 64, 0.5, 34, (500, 1100, 2300)), 0.7, 0.6))


def sleeper():
    """Someone humming under water."""
    return over((low(voice(hz("A3"), 1.3, "ah", 0.35, 0.6, 3), 1500), 0.8), (low(voice(hz("C4") * 0.985, 1.2, "ah", 0.45, 0.5, 3), 1500), 0.5, 0.1), (rush(300, 1100, 1.1, 1.6, 0.6), 0.5))


def sentinel():
    """Servos, a lock closing, and two notes that mean you have been seen."""
    whirr = low(saws(glide(90, 260, 0.45, 0.6), int(0.45 * RATE), 4) * swell(int(0.45 * RATE), 0.1, 0.08), 2200)
    return over((whirr, 0.6), (metal(420, 0.3, 8), 0.6, 0.42), (thud(80, 0.25), 1.0, 0.42), (bell("D6", 0.18, 0.9), 0.4, 0.55), (bell("A5", 0.3, 0.9), 0.4, 0.68))


def matron():
    clicks = [(tick(0.03, 1800), 0.7, i * 0.08) for i in range(5)]
    return over((growl(62, 34, 1.5, 15, (260, 700, 1700), 0.25), 1.2), (rush(4200, 1300, 1.1, 2.0, 0.25), 0.4, 0.1), (groan(52, 1.3), 0.5), *clicks)


def choir():
    notes = [("D4", 1), ("Eb4", 1), ("Ab4", 0.8), ("A4", 0.7)]
    return over(*[(voice(hz(n) * 1.0, 1.7, "ah", 0.25, 0.9, 4), 0.6 * g) for n, g in notes], (rush(600, 2600, 1.4, 3, 0.6), 0.25))


def captain():
    return over(*[(brass(n, 1.6, 0.06, 1900, 4), 0.5) for n in ("D2", "A2", "Eb3")], (growl(58, 40, 1.4, 19, (300, 760, 1900), 0.1), 0.8), (thud(44, 0.8), 0.8))


def die():
    return over((growl(210, 46, 1.2, 28, (600, 1300, 2800), 0.02), 1.0), (rush(2200, 200, 1.0, 1.0), 0.4))


def shatter():
    """The panel breaks: glass, ink, and a drop."""
    glass = [(metal(kit.dice.uniform(1700, 4600), 0.35, 5, 1, 0.8), 0.22, 0.02 + i * 0.028 + kit.dice.uniform(0, 0.02)) for i in range(16)]
    return over((crack(0.05), 0.8), (high(burst(9000, 0.5), 1500), 0.8), *glass, (tone(140, 28, 0.9), 1.2))


def form():
    n = int(1.1 * RATE)
    return over((rush(200, 5200, 1.05, 1.0, 1.0), 0.8), (brass("D2", 1.1, 1.0, 2500, 3), 0.5), (drive(over((thud(38, 1.3), 1.5), (burst(6000, 1.0), 1.0), (metal(95, 1.4, 12), 0.5)), 2), 1.0, 1.05), (growl(70, 36, 1.3, 16, (300, 800, 2000)), 1.0, 1.1))


def charge():
    """Something winding up. Three steps, each higher than the last."""
    return over(*[(brass(n, 0.3, 0.02, 2400, 3), 0.7, i * 0.2) for i, n in enumerate(("D3", "F3", "Ab3"))], (rush(250, 2600, 0.85, 1.3, 0.8), 0.6))


def broke():
    return over((drive(over(crack(0.06), (thud(50, 0.6), 1.3), (metal(260, 0.8, 11), 0.8)), 1.8), 1.0), (chime(("D5", "F5", "A5", "D6"), 0.06, 0.8), 0.6, 0.08))


# Hits counting up, chains and rewards. sounds.gd raises the pitch of tick, link, relic and flip.

def tick_():
    return over((keys("D4", 0.1, 0.0), 0.7), (tick(0.012, 3000), 0.6))


def link():
    return over((bell("D4", 0.45, 0.8), 0.6), (keys("D4", 0.4, 0.2), 0.8))


def relic():
    return over((bell("D4", 1.0, 1.0), 0.6), (bell("A4", 0.9, 0.8), 0.5, 0.06), (metal(1300, 0.15, 5), 0.25), (thud(120, 0.1), 0.4))


def flip():
    return over((band(noise(int(0.07 * RATE)), 1200, 6000) * swell(int(0.07 * RATE), 0.03, 0.04), 0.8), (tick(0.02, 2500), 0.6, 0.05), (keys("F4", 0.2, 0.3), 0.3, 0.05))


def slam(times):
    size = {2: 0.5, 3: 0.75, 5: 1.0}[times]
    note = {2: "D3", 3: "F3", 5: "A3"}[times]
    return drive(over((thud(80 - 25 * size, 0.2 + 0.2 * size), 1.2), (pulse(note, 0.25, 2600, 4), 0.5 * size), (metal(300, 0.25, 7), 0.4 * size), (crack(0.03), 0.6 * size)), 1.3 + size)


def surge(times):
    """The multiplier steps up: a run of notes into a hit, longer and louder each time."""
    count = {2: 3, 3: 4, 5: 6}[times]
    notes = ("D3", "F3", "A3", "D4", "F4", "A4")[:count]
    top = count * 0.055
    return over((rush(250, 4200, top + 0.12, 1.2, top + 0.1), 0.7), *[(pulse(n, 0.16, 2600, 3), 0.5, i * 0.055) for i, n in enumerate(notes)],
        (drive(over((thud(50, 0.6), 1.2), (brass("D3", 0.7, 0.01, 1200 + 500 * times, 3), 0.5), (brass(notes[-1], 0.7, 0.01, 1200 + 500 * times, 3), 0.4), (burst(1500 * times, 0.3), 0.6)), 1.5), 0.6 + 0.08 * times, top + 0.05))


def air():
    return over((rush(900, 4600, 0.35, 1.2, 0.1), 0.7), (bell("A5", 0.4, 0.3), 0.25, 0.06), (tick(0.02, 1800), 0.5))


def team():
    """Three of them, one after another, then all at once."""
    stomps = [(over((thud(74 + i * 8, 0.16), 1.0), (brass(n, 0.16, 0.01, 2200, 3), 0.6)), 0.8 + 0.1 * i, i * 0.1) for i, n in enumerate(("D3", "F3", "A3"))]
    return over(*stomps, (over((thud(52, 0.5), 1.4), *[(brass(n, 0.6, 0.01, 3000, 3), 0.4) for n in ("D3", "A3", "D4")]), 1.0, 0.32))


def close():
    """You held on: a breath let go."""
    return over((chime(("D4", "F4", "A4", "D5"), 0.1, 1.3, 0.4), 0.8), (low(rush(2400, 350, 1.3, 0.8, 0.3), 2600), 0.7))


def hush():
    return over((rush(200, 3600, 0.52, 1.2, 0.5), 0.8), (strings("A4", 0.52, 0.5, 0.02), 0.2))


def rare():
    return over((chime(("D5", "F5", "A5", "C6", "D6"), 0.055, 1.4, 0.9), 0.9), (thud(55, 0.5), 0.9), (pad_up(), 0.35))


def pad_up():
    return sum(kit.pad(n, 1.4, 2400, 0.05, 1.2) for n in ("D3", "A3", "F4")) / 2


def unlock():
    return over((chime(("A4", "C5", "D5"), 0.1, 0.5, 0.6), 0.7), (chime(("A5",), 0.1, 1.2, 0.8), 0.7, 0.3), (metal(700, 0.1, 5), 0.4))


def last():
    """The room goes quiet but for one held note."""
    return over((tone(62, 38, 2.0, 0.01), 1.2), (thud(40, 1.0), 1.0), (sine(hz("A6"), int(2.0 * RATE)) * swell(int(2.0 * RATE), 0.3, 1.2), 0.05), (rush(2600, 400, 1.6, 0.9, 0.1), 0.5), (voice("D4", 2.0, "oo", 0.5, 1.0), 0.3))


def caught():
    return over((thud(80, 0.2), 0.8), (metal(420, 0.4, 8), 0.5), (chime(("A4", "C5", "D5", "F5", "A5"), 0.07, 0.8), 0.8, 0.05))


def fled():
    steps = [(band(noise(int(0.022 * RATE)), 2200, 6500) * fall(int(0.022 * RATE), 0.022), 0.8 - i * 0.065, i * 0.042) for i in range(11)]
    return over(*steps, (keys("Db4", 0.8, 0.4), 0.4, 0.2), (keys("C4", 0.9, 0.4), 0.4, 0.38))


def scrap():
    return over(*[(metal(f, 0.3, 6, 0.9, 0.8), 0.5, at) for f, at in ((2100, 0), (2800, 0.05), (1750, 0.09), (3300, 0.15))], (tick(0.03, 3000), 0.5))


# Around the ship

def pick():
    return over((tick(0.018, 2200), 0.8), (tone(420, 260, 0.04), 0.5))


def panel():
    return over((rush(700, 3000, 0.1, 1.0, 0.09), 0.5), (thud(85, 0.2), 1.0, 0.09), (crack(0.02), 0.4, 0.09))


def tap():
    return over((tick(0.012, 1600), 0.7), (tone(210, 130, 0.05), 0.9), (tick(0.01, 4200), 0.25, 0.012))


def whoosh():
    return over((rush(500, 3600, 0.26, 0.8, 0.14), 0.8), (rush(180, 700, 0.22, 1.2, 0.1), 0.5))


def deal():
    return over((band(noise(int(0.045 * RATE)), 1800, 7500) * swell(int(0.045 * RATE), 0.008, 0.035), 0.8), (tick(0.014, 2000), 0.5, 0.028), (thud(150, 0.05), 0.25, 0.028))


def stamp():
    return over((thud(95, 0.16), 1.2), (crack(0.025), 0.6), (tick(0.03, 1500), 0.6))


def door():
    motor = low(saws(glide(70, 105, 0.6), int(0.6 * RATE), 3) + 0.6 * noise(int(0.6 * RATE)), 1200) * swell(int(0.6 * RATE), 0.08, 0.1)
    return over((rush(3800, 1400, 0.3, 0.9, 0.02), 0.7), (motor, 0.6, 0.08), (thud(48, 0.7), 1.2, 0.66), (metal(130, 1.3, 11), 0.7, 0.66))


def signal():
    n = int(1.5 * RATE)
    static = band(noise(n), 700, 4500) * (np.abs(low(noise(n), 9)) * 45).clip(0, 1) * swell(n, 0.03, 0.4)
    talk = band(growl(130, 110, 1.0, 6, (600, 1200, 2500), 0.2), 500, 2600)
    return over((static, 0.7), (talk, 0.5, 0.3), (sine(440, n) * swell(n, 0.4, 0.6), 0.05))


def comms():
    """The commander's radio opening: a click, a breath of static and two low notes."""
    n = int(0.16 * RATE)
    hiss = band(noise(n), 900, 4200) * swell(n, 0.01, 0.1)
    return band(over((tick(0.012, 2400), 1.0), (hiss, 0.45, 0.01), (tone(587, 587, 0.09), 0.5, 0.05), (tone(880, 880, 0.12), 0.45, 0.13)), 380, 4500)


def weld():
    n = int(0.8 * RATE)
    arc = high(noise(n), 2500) * (low(noise(n), 90) > 0.004) * swell(n, 0.01, 0.2)
    return over((arc, 0.7), (saws(100, n, 3) * swell(n, 0.02, 0.2), 0.25), (thud(80, 0.25), 0.9, 0.75), (metal(330, 0.8, 9), 0.6, 0.75))


def ship():
    """The hull's own hum, under everything, all the time."""
    n = int(10 * RATE)
    x = sum(sine(round(f * 10) / 10, n) * g for f, g in ((41, 0.6), (43.3, 0.5), (82.7, 0.4), (123.1, 0.25), (247.2, 0.06)))
    vent = noise(n)
    return x * 0.5 + band(np.concatenate([vent[-RATE:], vent]), 180, 700)[RATE:] * 0.5


def ringing():
    n = RATE
    return sine(6100, n) + 0.6 * sine(6143, n)


def won():
    """Out. The only time the music is allowed to come home."""
    chords = (("Bb2", "F3", "D4"), ("C3", "G3", "E4"), ("D3", "A3", "Gb4"))
    parts = []
    for i, c in enumerate(chords):
        long = 1.4 if i < 2 else 3.6
        for n in c:
            parts += [(brass(n, long, 0.08, 2000, 1.8), 0.4, i * 1.1), (kit.pad(n, long + 0.4, 1800, 0.1, 1.2), 0.5, i * 1.1)]
        parts.append((thud(50, 0.7), 1.0, i * 1.1))
    return over(*parts, (chime(("A4", "D5", "Gb5", "A5"), 0.14, 2.0, 0.6), 0.6, 2.3))


def lost():
    """The signal goes."""
    falling = saws(glide(146.8, 36, 3.0, 1.5), int(3.0 * RATE), 5) * swell(int(3.0 * RATE), 0.05, 2.0)
    return over((low(falling, 900), 0.8), (thud(40, 1.4), 1.4), *[(keys(n, 2.6, 0.6), 0.6, 0.5 + i * 0.45) for i, n in enumerate(("A4", "F4", "D4", "Db4"))], (high(noise(int(2.5 * RATE)), 1500) * swell(int(2.5 * RATE), 2.2, 0.05), 0.12, 1.0))


# Heard now and then from somewhere else on the ship

def far_groan():
    return groan(44, 3.2)


def far_bang():
    return over((thud(52, 0.9), 1.0), (metal(105, 2.2, 12), 0.8), (thud(48, 0.6), 0.5, 0.55))


def far_vent():
    return over(*[(band(noise(int(0.03 * RATE)), 900, 3000) * fall(int(0.03 * RATE), 0.03), kit.dice.uniform(0.3, 1), t) for t in np.cumsum(kit.dice.uniform(0.05, 0.13, 13))])


def far_drip():
    return over(*[(tone(f, f * 2.0, 0.09, 0.004), g, at) for f, g, at in ((820, 1, 0), (1010, 0.6, 0.62), (760, 0.8, 1.35))])


def far_voice():
    return voice("D4", 2.6, "oh", 1.0, 1.4, 2) + 0.7 * voice("Eb4", 2.6, "oo", 1.2, 1.2, 2)


def far_radio():
    return band(signal(), 500, 2200)


# What each one is made by, how loud it is (in dB, by what a phone's speaker plays), and
# how much room is around it.
QUIET, SOFT, MID, LOUD, HUGE = -29, -24, -19, -15, -12
ALL = {
    "shot0": (shot0, MID, 0.1), "shot1": (shot1, LOUD, 0.18), "shot2": (shot2, HUGE, 0.3),
    "rifle": (rifle, LOUD, 0.2), "shotgun": (shotgun, LOUD, 0.25), "flare": (flare, MID, 0.2), "blast": (blast, HUGE, 0.3), "punch": (punch, LOUD, 0.12),
    "rivet": (rivet, MID, 0.2), "rail": (rail, LOUD, 0.3), "frost": (frost, MID, 0.3), "turret": (turret, MID, 0.15),
    "calm": (calm, SOFT, 0.3), "fear": (fear, SOFT, 0.3), "guard": (guard, MID, 0.2), "inject": (inject, MID, 0.05), "bandage": (bandage, SOFT, 0.15),
    "defib": (defib, LOUD, 0.15), "scan": (scan, SOFT, 0.2), "build": (build, MID, 0.12), "device": (device, SOFT, 0.1),
    "hurt": (hurt, LOUD, 0.1), "choke": (choke, MID, 0.1), "breath": (breath, -20, 0), "beat": (beat, MID, 0),
    "crawler": (crawler, MID, 0.25), "screamer": (screamer, MID, 0.35), "stalker": (stalker, LOUD, 0.25), "bloom": (bloom, MID, 0.2),
    "egg": (egg, MID, 0.2), "hatchling": (hatchling, SOFT, 0.2), "hatch": (hatch, MID, 0.2), "runner": (runner, SOFT, 0.3),
    "stowaway": (stowaway, MID, 0.25), "sleeper": (sleeper, MID, 0.45), "sentinel": (sentinel, MID, 0.25),
    "matron": (matron, LOUD, 0.35), "choir": (choir, LOUD, 0.5), "captain": (captain, LOUD, 0.35),
    "die": (die, MID, 0.35), "shatter": (shatter, LOUD, 0.25), "form": (form, HUGE, 0.35), "charge": (charge, MID, 0.25), "broke": (broke, LOUD, 0.25),
    "tick": (tick_, SOFT, 0), "link": (link, SOFT, 0.2), "relic": (relic, SOFT, 0.25), "flip": (flip, SOFT, 0.05),
    "slam2": (lambda: slam(2), MID, 0.1), "slam3": (lambda: slam(3), LOUD - 2, 0.12), "slam5": (lambda: slam(5), LOUD, 0.15),
    "surge2": (lambda: surge(2), MID, 0.2), "surge3": (lambda: surge(3), LOUD - 1, 0.25), "surge5": (lambda: surge(5), HUGE - 1, 0.3),
    "air": (air, SOFT, 0.1), "team": (team, LOUD, 0.2), "close": (close, MID, 0.35), "hush": (hush, SOFT, 0.1), "rare": (rare, MID, 0.35),
    "unlock": (unlock, SOFT, 0.25), "last": (last, LOUD, 0.4), "caught": (caught, MID, 0.25), "fled": (fled, SOFT, 0.35), "scrap": (scrap, SOFT, 0.1),
    "tap": (tap, QUIET, 0), "whoosh": (whoosh, QUIET + 2, 0.05), "deal": (deal, QUIET, 0), "stamp": (stamp, SOFT, 0.04),
    "pick": (pick, QUIET, 0), "panel": (panel, MID, 0.05), "door": (door, MID, 0.35), "signal": (signal, SOFT, 0.15), "comms": (comms, SOFT, 0.05), "weld": (weld, MID, 0.15),
    "ship": (ship, -36, 0), "ring": (ringing, -14, 0), "won": (won, MID, 0.4), "lost": (lost, MID, 0.4),
    "far_groan": (far_groan, -33, 2.5), "far_bang": (far_bang, -31, 2.5), "far_vent": (far_vent, -35, 2.0), "far_drip": (far_drip, -34, 2.5), "far_voice": (far_voice, -36, 3.0), "far_radio": (far_radio, -36, 1.5),
}
LOOPS = ("ship", "breath", "ring")


def finished(name):
    make, level, room = ALL[name]
    x = make()
    if room:
        far = room > 1
        echo = space(2.4 if far else 0.4 + room * 1.8, 1500 if far else 3800, 0.4 if far else 0.15, False)[0]
        x = np.concatenate([x * (0.3 if far else 1), np.zeros(len(echo))]) + room * fftconvolve(np.concatenate([x, [0]]), echo) * 0.7
    if name in LOOPS:
        x = resample_poly(np.concatenate([x] * 3), 320, 441)
        n = len(x) // 3
        x = x[n:2 * n]
    else:
        x = resample_poly(high(x, 28), 320, 441)
        # Stop where it can no longer be heard.
        loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.004)[0]
        x = x[: loud[-1] + 1]
        x[-400:] *= np.linspace(1, 0, len(x[-400:]))
    return kit.soft_limit(x * 10 ** ((level - kit.loudness(x)) / 20), 0.97)
