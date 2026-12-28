# Art source

The game's pictures are pixel art. Each one starts as a model described in code and rendered with Blender, and `pixel.py` then turns the render into pixel art: a small grid, one shared palette, a dark outline, painted eyes and four idle frames. Nothing is taken from elsewhere.

- `sculpt.py`: the tools: clay-like shapes, materials, lights and camera.
- `threats.py`: the five creatures, each in cold light, in red alarm light, and as its own glow alone.
- `crew.py`: the four crew, from the front and from behind.
- `props.py`: one object for each card, relic and rest choice. A rare card shares its picture with the usual one.
- `places.py`: the corridor and the map of the deck.
- `pixel.py`: turns the renders into the game's PNGs. It also holds the palette and the map symbols.

To rebuild everything (Python 3.13, about 25 minutes on four cores):

    pip install bpy scikit-image scipy pillow
    python threats.py renders && python crew.py renders && python places.py renders && python props.py props
    python pixel.py renders props ../prototypes/ship-deck/art

`pixel.py` alone takes under a minute, so changing the palette or a sprite's size does not need new renders. Add a scale and names for a quick look: `python threats.py preview .5 stalker`.

The look, for anyone adding to it:

- Every picture uses the 44 colours in `pixel.py`, and every picture on a screen is drawn at the same pixel size wherever the screen has room.
- Balatro is the reference for feel: chunky tilting cards with thick pale borders, flat colour, a slow swirling backdrop and faint screen lines. The art, palette and dark mood are this game's own.
- Things from the ship are cold steel. People are the only warm, saturated colour: orange Marine, mint Medic, yellow Engineer, lilac Android.
- Creatures are deep-sea animals, wet and dark, and each carries one light of its own: the Stalker's heart, the Screamer's throat, the Crawler's eyes, the Bloom's pods, the Captain's stare.
- The youngest player is 13: dread, teeth and glowing eyes are fine; blood, wounds and bodies are not.
- Panic turns the ship's light red. Keep red for danger: alarm light, nests and the Captain on the map, and warnings.
