"""Draws every picture in the game into game/art. Needs Node with Playwright.

    python3 art-source/make.py            # all of them
    python3 art-source/make.py card- deck # only the ones whose names start like this
"""
import json, pathlib, subprocess, sys, tempfile
from ink import K, burstrays, g
from threats import THREATS
from crew import SECOND, SUIT, crew, snap
from cards import CARDS, MARKS, ROOMS
from scenes import SCENES, deck
from title import LAUNCH, TITLE
from trader import trader
from commander import commander

HERE = pathlib.Path(__file__).parent
OUT = HERE.parent / 'game' / 'art'
# name: (drawing, (left, top, width, height), pixels for each unit)
ART = {'rays': (lambda: g(burstrays(0, 0, K, 26, 34, 5), opacity=.34), (-100, -100, 200, 200), 2)}
for n, f in THREATS.items(): ART[n] = (f, (-140, -128, 280, 390), 2.6)
for n in SUIT:
    for mood in range(1 if n == 'Android' else 4): ART[n + ('-%d' % mood if mood else '')] = (lambda n=n, mood=mood: crew(n, mood), (-64, -60, 128, 120), 3.5)
for n in SECOND:
    for mood in range(1 if n == 'Android' else 4): ART[n + '-b' + ('-%d' % mood if mood else '')] = (lambda n=n, mood=mood: crew(n, mood, True), (-64, -60, 128, 120), 3.5)
    if n != 'Android':
        for b in ('', '-b'): ART['snap-' + n + b] = (lambda n=n, b=b: snap(n, bool(b)), (0, 0, 600, 760), 1.8)
for n, f in CARDS.items(): ART['card-' + n] = (f, (-40, -32, 80, 64), 4)
for n, f in MARKS.items(): ART['mark-' + n] = (f, (-12, -12, 24, 24), 5)
for n, f in ROOMS.items(): ART['map-' + n] = (f, (-14, -14, 28, 28), 5)
for n, f in SCENES.items(): ART['scene-' + n] = (f, (0, 0, 600, 340), 2.5)
for n in ('calm', 'glad', 'keen'): ART['trader-' + n] = (lambda n=n: trader(n), (-125, -115, 250, 235), 2.6)
for n in ('calm', 'talk', 'alarm'): ART['commander-' + n] = (lambda n=n: commander(n), (-64, -66, 128, 132), 3.5)
for n, (f, view, k) in TITLE.items(): ART['title-' + n] = (f, view, k)
ART['launch'] = LAUNCH
for n in (1, 2, 3): ART['deck-%d' % n] = (lambda n=n: deck(n), (0, 0, 390, 560), 2.6)

def main(only):
    todo = []
    with tempfile.TemporaryDirectory() as tmp:
        for name, (draw, (x, y, w, h), k) in ART.items():
            if only and not name.startswith(tuple(only)): continue
            page = pathlib.Path(tmp) / (name + '.html')
            font = (HERE / 'fonts' / 'Bangers-Regular.ttf').as_uri()
            page.write_text(f"<!DOCTYPE html><meta charset='utf-8'><style>@font-face{{font-family:Bangers;src:url('{font}')}}body{{margin:0}}svg{{display:block}}</style>"
                f"<svg xmlns='http://www.w3.org/2000/svg' width='{round(w*k)}' height='{round(h*k)}' viewBox='{x} {y} {w} {h}'>{draw()}</svg>")
            todo.append({'page': page.as_uri(), 'to': str(OUT / (name + '.png')), 'width': round(w * k), 'height': round(h * k)})
        jobs = pathlib.Path(tmp) / 'jobs.json'
        jobs.write_text(json.dumps(todo))
        subprocess.run(['node', str(HERE / 'render.js'), str(jobs)], check=True)
    print(len(todo), 'pictures')

if __name__ == '__main__':
    main(sys.argv[1:])
