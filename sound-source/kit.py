"""The instruments and tools that effects.py and music.py are made with. No recordings and no samples."""

import numpy as np
from scipy.signal import butter, fftconvolve, iirpeak, lfilter, sosfilt

RATE = 44100
NOTES = {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}
dice = np.random.default_rng(7)


def seed(n):
    """Every sound starts from its own seed, so changing one leaves the others as they were."""
    global dice
    dice = np.random.default_rng(n)


def hz(note):
    if not isinstance(note, str):
        return float(note)
    return 440 * 2 ** ((NOTES[note[:-1]] + 12 * int(note[-1]) - 57) / 12)


def span(seconds):
    return np.arange(int(seconds * RATE)) / RATE


# Raw sound

def phase(freq, n):
    return dice.random() + np.cumsum(np.broadcast_to(freq, n)) / RATE


def sine(freq, n):
    return np.sin(2 * np.pi * phase(freq, n))


def saw(freq, n):
    """A sawtooth with its corners rounded, so that high notes stay clean."""
    step = np.broadcast_to(freq, n) / RATE
    p = phase(freq, n) % 1
    out = 2 * p - 1
    a, b = p < step, p > 1 - step
    t = p[a] / step[a]
    out[a] -= 2 * t - t * t - 1
    t = (p[b] - 1) / step[b]
    out[b] -= t * t + 2 * t + 1
    return out


def noise(n):
    return dice.uniform(-1, 1, n)


def glide(start, end, seconds, curve=1.0):
    k = np.linspace(0, 1, int(seconds * RATE)) ** curve
    return start * (end / start) ** k


# Shape

def fall(n, seconds, attack=0.002):
    """Quick start, then a natural fade that has all but gone after this many seconds."""
    t = np.arange(n) / RATE
    env = np.exp(-5.5 * t / seconds)
    a = max(1, int(attack * RATE))
    env[:a] *= np.linspace(0, 1, a)[: len(env)]
    tail = min(n, 300)
    env[-tail:] *= np.linspace(1, 0, tail)
    return env


def swell(n, attack, release):
    env = np.ones(n)
    a, r = min(n, int(attack * RATE)), min(n, int(release * RATE))
    env[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    env[n - r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return env


# Tone

def low(x, cut, order=2):
    return sosfilt(butter(order, min(cut, RATE * 0.45), "low", fs=RATE, output="sos"), x)


def high(x, cut, order=2):
    return sosfilt(butter(order, cut, "high", fs=RATE, output="sos"), x)


def band(x, a, b, order=2):
    return sosfilt(butter(order, [a, min(b, RATE * 0.45)], "band", fs=RATE, output="sos"), x)


def ring(x, freq, q):
    b, a = iirpeak(freq, q, fs=RATE)
    return lfilter(b, a, x)


def moving(x, cut, q=0.8, kind="low"):
    """A filter that opens and closes as it goes. cut has one value for each sample."""
    out = np.empty(len(x))
    state = np.zeros((1, 2))
    for i in range(0, len(x), 64):
        w = 2 * np.pi * min(cut[i], RATE * 0.45) / RATE
        alpha, c = np.sin(w) / (2 * q), np.cos(w)
        b = [(1 - c) / 2, 1 - c, (1 - c) / 2] if kind == "low" else [alpha, 0, -alpha]
        sos = np.array([b + [1 + alpha, -2 * c, 1 - alpha]]) / (1 + alpha)
        out[i:i + 64], state = sosfilt(sos, x[i:i + 64], zi=state)
    return out


def drive(x, amount):
    return np.tanh(x * amount) / np.tanh(amount)


# Instruments. Each gives one note as a mono array.

def saws(freq, n, voices=5, spread=0.006):
    return sum(saw(freq * (1 + spread * k), n) for k in np.linspace(-1, 1, voices)) / voices


def pad(note, seconds, cut=900, attack=2.0, release=2.0, voices=6, spread=0.006):
    n = int(seconds * RATE)
    drift = 1 + 0.0015 * sine(0.23, n)
    env = swell(n, attack, release)
    return moving(saws(hz(note) * drift, n, voices, spread), cut * (0.35 + 0.65 * env)) * env


VOWELS = {"ah": [(700, 1.0), (1150, 0.6), (2600, 0.25)], "oh": [(450, 1.0), (850, 0.6), (2500, 0.12)], "oo": [(330, 1.0), (750, 0.35), (2300, 0.06)]}


def voice(note, seconds, vowel="ah", attack=0.8, release=1.2, singers=4):
    n = int(seconds * RATE)
    f = hz(note)
    out = np.zeros(n)
    for _ in range(singers):
        wobble = 1 + 0.006 * sine(dice.uniform(4.6, 5.8), n) * np.linspace(0.2, 1, n) + dice.uniform(-0.007, 0.007)
        out += saw(f * wobble, n) + 0.12 * noise(n)
    out = low(out, 4000) / singers
    return sum(ring(out, c, 5) * g for c, g in VOWELS[vowel]) * swell(n, attack, release)


def strings(note, seconds, attack=0.02, release=0.08, bright=3200):
    n = int(seconds * RATE)
    x = saws(hz(note), n, 4, 0.004) + 0.15 * noise(n) * fall(n, 0.08)
    return high(low(x, bright), 160) * swell(n, attack, release)


def bell(note, seconds, bright=1.0):
    """Cold and slightly out of tune with itself, like something struck in an empty hold."""
    n = int(seconds * RATE)
    f = hz(note)
    parts = [(1, 1, 1), (2.003, 0.5, 0.7), (2.76, 0.35 * bright, 0.4), (4.1, 0.2 * bright, 0.25), (5.43, 0.16 * bright, 0.18), (8.2, 0.08 * bright, 0.1)]
    return sum(sine(f * k, n) * g * fall(n, seconds * d) for k, g, d in parts if f * k < 16000)


def keys(note, seconds, soft=0.5):
    """A felt piano: soft hammers, and strings that are never quite in tune."""
    n = int(seconds * RATE)
    f = hz(note)
    out = np.zeros(n)
    for k in range(1, 14):
        at = f * k * np.sqrt(1 + 0.0004 * k * k)
        if at > 9000:
            break
        g = np.exp(-k * (0.28 + 0.5 * soft)) * (1 if k % 7 else 0.3)
        out += g * fall(n, seconds / (0.8 + 0.25 * k)) * (sine(at, n) + 0.7 * sine(at * 1.0012, n))
    return out + 0.04 * low(noise(n), 1200) * fall(n, 0.05)


def pulse(note, seconds=0.24, cut=1500, bite=3.0):
    n = int(seconds * RATE)
    f = hz(note)
    x = 0.6 * saws(f, n, 3, 0.004) + 0.4 * np.sign(sine(f, n))
    x = moving(x, 120 + cut * np.exp(-np.arange(n) / RATE * 14), 1.6)
    return drive(x * fall(n, seconds * 1.4, 0.003), bite)


def brass(note, seconds, attack=0.12, cut=1600, grit=2.0):
    n = int(seconds * RATE)
    env = swell(n, attack, min(seconds * 0.6, 1.2)) * np.linspace(1, 0.6, n)
    return drive(moving(saws(hz(note), n, 6, 0.007), 90 + cut * env ** 1.5, 0.9) * env, grit)


def organ(note, seconds, attack=0.06, release=0.3):
    n = int(seconds * RATE)
    f = hz(note)
    stops = [(0.5, 0.5), (1, 1), (2, 0.6), (3, 0.35), (4, 0.3), (6, 0.12), (8, 0.12)]
    x = sum(g * (sine(f * k, n) + 0.5 * sine(f * k * 1.003, n)) for k, g in stops if f * k < 9000)
    return (x + 0.1 * band(noise(n), 500, 3000)) * swell(n, attack, release)


def drum(freq=62, seconds=0.9, slap=0.5, hard=2.0):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    f = freq * (1 + 1.3 * np.exp(-t * 28))
    x = sine(f, n) * fall(n, seconds) + 0.45 * sine(f * 1.59, n) * fall(n, seconds * 0.4) + 0.3 * sine(f * 2.7, n) * fall(n, seconds * 0.2)
    return drive(x + slap * band(noise(n), 300, 3500) * fall(n, 0.07), hard)


def metal(freq, seconds, parts=9, spread=1.0, bright=0.5):
    """A struck plate or pipe."""
    n = int(seconds * RATE)
    out = np.zeros(n)
    k = 1.0
    for i in range(parts):
        if freq * k > 15000:
            break
        out += sine(freq * k, n) * fall(n, seconds * dice.uniform(0.5, 1) / (1 + 0.35 * i), 0.0008) * (0.55 + 0.45 * bright) ** i
        k *= 1 + dice.uniform(0.18, 0.62) * spread
    return out / 2


def tick(seconds=0.04, cut=6000):
    n = int(max(seconds, 0.03) * RATE)
    return high(noise(n), cut) * fall(n, seconds, 0.0005)


def rush(start, end, seconds, q=1.5, attack=None):
    """Air: noise whose pitch moves."""
    n = int(seconds * RATE)
    x = moving(noise(n), glide(start, end, seconds), q, "band")
    return x * (fall(n, seconds) if attack is None else swell(n, attack, max(0.02, seconds - attack)))


def groan(freq, seconds, rough=1.0):
    """Metal under load, or a throat: a slow, sticking scrape through a few resonances."""
    n = int(seconds * RATE)
    f = freq * (1 + 0.12 * low(noise(n), 3) * 60 * rough)
    x = drive(saw(np.clip(f, freq * 0.5, freq * 2), n) + 0.5 * noise(n) * (0.5 + 0.5 * sine(freq / 2, n)), 1.5)
    return sum(ring(x, freq * k, 12) for k in (3.1, 5.3, 8.7, 13.9)) * swell(n, seconds * 0.35, seconds * 0.5)


def growl(freq, end, seconds, rasp=30, mouth=(500, 1100, 2400), attack=0.05, wide=0.05):
    """A throat: a rough buzz that opens and closes, through the shape of a mouth."""
    n = int(seconds * RATE)
    f = glide(freq, end, seconds) * (1 + wide * low(noise(n), 40) * 8)
    x = saw(f, n) + 0.7 * saw(f * 0.503, n) + 0.5 * noise(n)
    x *= 0.55 + 0.45 * sine(rasp * (1 + 0.3 * low(noise(n), 8) * 15), n)
    x = drive(x, 2.5)
    wob = 1 + 0.25 * np.sin(np.linspace(0, np.pi, n))
    return sum(moving(x, m * wob, 4, "band") * g for m, g in zip(mouth, (1, 0.8, 0.5))) * swell(n, attack, seconds * 0.6)


# Space

def space(seconds, dark=3500, metal_=0.0, wide=True):
    """The echo of a room, as left and right. metal_ adds the ring of bare steel walls."""
    n = int(seconds * RATE)
    sides = []
    for _ in range(2 if wide else 1):
        x = noise(n) * fall(n, seconds, 0.004)
        x = 0.5 * low(x, dark, 1) + 0.5 * low(x, dark / 4, 1)
        if metal_:
            x += metal_ * sum(sine(dice.uniform(180, 1900), n) * fall(n, seconds * dice.uniform(0.4, 1)) for _ in range(10)) / 10
        x = high(x, 120, 1)
        sides.append(x / np.sqrt(np.sum(x * x)))
    return np.array(sides)


def heard(x):
    """What a phone's speaker plays: next to nothing under 200 Hz."""
    return high(x, 200, 2)


def loudness(x, window=0.1):
    """The loudest moment, in dB, as a mix of the whole sound and what a phone lets through."""
    n = min(len(x), int(window * RATE))
    power = 0.35 * x * x + 0.65 * heard(x) ** 2
    return 10 * np.log10(np.max(fftconvolve(power, np.ones(n) / n, "valid")) + 1e-12)


def soft_limit(x, top=0.95):
    knee = 0.6 * top
    over = np.abs(x) > knee
    x = x.copy()
    x[over] = np.sign(x[over]) * (knee + (top - knee) * np.tanh((np.abs(x[over]) - knee) / (top - knee)))
    return x
