# Panic fight prototype

A throwaway web page with placeholder drawings and made-in-code sound that asks one question from the design brief: is pushing panic from 85 to 95 thrilling? It does not decide the engine.

Open `index.html` in a browser. It is portrait and one-handed, and it saves after every move.

- `engine.js`: the rules, cards, threats and numbers. Tune the game here.
- `index.html`, `style.css`, `game.js`: the page, its look, and its input and effects.
- `art.js`: placeholder drawings.
- `sound.js`: every sound, made in code.
- `test.js`: rule checks (`node test.js`).
- `simulate.js`: bots that check the balance (`node simulate.js 100`).

Choices made here that the brief leaves open:

- Panic is one shared meter: x1, x2 from 40, x3 from 65, x5 from 90. There is no x4.
- A card's panic lands before its damage.
- Whoever acted last is the one who breaks. A card that breaks its owner has no effect.
- A run is four rooms. After rooms 1 and 3 you take one of three relics, and after room 2 you weld two cards into one. Red Line, Dog Tags and Steady Hands come from the brief; the rest are new. Fireball welds Flare and Breach Charge, because there is no Oxygen Tank card.
- The Stalker punishes high panic: your multiplier applies to its damage too.
- Health is shared. The run ends when it reaches 0 or both crew have broken.

The first version was text and buttons with no art, as the brief asks. Jim found it too bare to judge the feeling, so this version adds sound, darkness and pictures. The rules and numbers did not change. Power-ups between rooms came next.
