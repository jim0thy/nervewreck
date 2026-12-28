# Nervewreck: ship deck prototype

One full deck of the ship, as a throwaway web page. It asks whether the game stays fun over a longer run with more than one way to win, including a low-panic build. It does not decide the engine. The one-fight prototype before it is in `../panic-fight`.

- `engine.js`: the rules, cards, threats, map and numbers. Tune the game here.
- `index.html`, `style.css`, `game.js`: the page, its look, and its input and effects.
- `art/`, `art.js`: the pixel art, and the code that places them. They are made by the scripts in `/art-source`.
- `sound.js`: placeholder sound, made in code.
- `test.js`: rule checks (`node test.js`).
- `simulate.js`: bots that check the balance (`node simulate.js 40 cold Marine` plays 40 calm runs without the Marine).
- `measure.js`: what each card, weld and relic is worth, by giving it from the start and replaying the same runs.

Choices made here that the brief leaves open:

- You pick three of four crew, and each brings four cards. More are found on the way.
- Low panic pays through the Engineer: devices and some cards count double below 40 panic.
- The Android never breaks and is never multiplied. If only the Android is left, the run ends.
- The map has seven rows, and the last is the Captain. Rooms show who is inside before you choose.
- Signal rooms show every outcome before you choose.
- Healing: 6 after every fight, 8 more if you take no card, a guaranteed airlock before the Captain, and Field Dressing in every Medic deck. Healing cards work once a fight, so stalling never pays.
- Four threat levels: Static, Mayday, Last Words and Nervewreck. Higher ones mostly raise damage and panic, so fights don't get much longer. Bots that pick prizes at random win about 62, 50, 20 and 5% of runs.
- Each threat has three named attacks, five for the Captain, in a fixed order. The next one shows over its head and a tap lists them all. An attack can hit several times, leave a shell that lasts a turn, take an oxygen from your next turn, heal the threat, or grow.
- Red Line: panic can reach 130, with no extra multiplier. Dog Tags: a break also deals 35 damage to every threat.
- Break the attack: each threat's strongest attack charges for a turn. Dealing the shown damage while it charges stops it and the threat loses its turn.
- One more door: after a corridor fight you can fight one tougher threat, shown first, with panic as it stands, for two rare cards or a relic. Once a room.
- Last breath: once a run, a killing hit leaves 1 health and one turn with 2 extra oxygen. Win the fight in it or the run ends.
- The Runner: in about one corridor fight in five. It never attacks and escapes after three turns. Caught, it upgrades the room's prizes.
- `replay.js` and `replay.txt` record 400 runs, for checking the Godot version against these rules.
