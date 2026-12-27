# Ship deck prototype

One full deck of the ship, as a throwaway web page. It asks whether the game stays fun over a longer run with more than one way to win, including a low-panic build. It does not decide the engine. The one-fight prototype before it is in `../panic-fight`.

- `engine.js`: the rules, cards, threats, map and numbers. Tune the game here.
- `index.html`, `style.css`, `game.js`: the page, its look, and its input and effects.
- `art.js`, `sound.js`: placeholder drawings, and sound made in code.
- `test.js`: rule checks (`node test.js`).
- `simulate.js`: bots that check the balance (`node simulate.js 40 cold Marine` plays 40 calm runs without the Marine).

Choices made here that the brief leaves open:

- You pick three of four crew, and each brings four cards. More are found on the way.
- Low panic pays through the Engineer: devices and some cards count double below 40 panic.
- The Android never breaks and is never multiplied. If only the Android is left, the run ends.
- The map has seven rows, and the last is the Captain. Rooms show who is inside before you choose.
- Signal rooms show every outcome before you choose.
- Red Line: panic can reach 130, with no extra multiplier. Dog Tags: a break also deals 35 damage to every threat.
