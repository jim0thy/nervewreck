# Art source

The game's pictures are 3D models described in code and rendered with Blender, so any of them can be changed, relit or rendered larger. Nothing here is drawn by hand or taken from elsewhere.

- `sculpt.py`: the tools: clay-like shapes, materials, lights and camera.
- `threats.py`: the five creatures, each in cold light, in red alarm light, and as its own glow alone.
- `crew.py`: the four crew, from the front and from behind.
- `props.py`: one object for each card, relic and rest choice.
- `places.py`: the corridor and the map of the deck.
- `pack.py`: turns the renders into small WebP files.

To rebuild everything (Python 3.13, about 25 minutes on four cores):

    pip install bpy scikit-image scipy pillow
    python threats.py renders && python crew.py renders && python places.py renders && python props.py props
    python pack.py renders props ../prototypes/ship-deck/art

Add a scale and names for a quick look: `python threats.py preview .5 stalker`.

The look, for anyone adding to it:

- Things from the ship are cold steel. People are the only warm, saturated colour: orange Marine, mint Medic, yellow Engineer, lilac Android.
- Creatures are deep-sea animals, wet and dark, and each carries one light of its own: the Stalker's heart, the Screamer's throat, the Crawler's eyes, the Bloom's pods, the Captain's stare.
- The youngest player is 13: dread, teeth and glowing eyes are fine; blood, wounds and bodies are not.
- Panic turns the ship's light red. Keep red for danger: alarm light, nests and the Captain on the map, and warnings.
