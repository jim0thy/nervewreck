"""Makes every sound and piece of music in the game from code: python3 sound-source/make.py [names]
Needs numpy, scipy and ffmpeg. Effects go to game/sounds as .wav, music to game/music as .ogg."""

import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy.io import wavfile

import effects
import kit
import music

GAME = Path(__file__).resolve().parent.parent / "game"


def make(kind, name):
    kit.seed(sum(map(ord, name)))
    if kind == "music":
        x = music.ALL[name]()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(kit.RATE), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
            "-c:a", "libvorbis", "-q:a", "2", GAME / "music" / (name + ".ogg")], input=x.T.astype(np.float32).tobytes(), check=True)
    else:
        x = effects.finished(name)
        wavfile.write(GAME / "sounds" / (name + ".wav"), effects.RATE_OUT, (x * 32767).astype(np.int16))
    return "%-10s %5.2fs  peak %.2f  loudest %5.1f dB" % (name, x.shape[-1] / (kit.RATE if kind == "music" else effects.RATE_OUT), np.abs(x).max(), kit.loudness(x if x.ndim == 1 else x.mean(0)))


if __name__ == "__main__":
    only = sys.argv[1:]
    for folder in ("music", "sounds"):
        (GAME / folder).mkdir(exist_ok=True)
    jobs = [(kind, name) for kind, table in (("music", music.ALL), ("sound", effects.ALL)) for name in table if not only or name in only]
    with ProcessPoolExecutor() as pool:
        for line in pool.map(make, *zip(*jobs)):
            print(line)
