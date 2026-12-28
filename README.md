# Nervewreck

A sci-fi horror roguelike card game for phones, made in Godot 4.8. Fear makes your crew stronger, until it breaks them.

## The rules

**Panic is the only number.** It is your energy, your power and your life, on one bar from 0 to 100.

- **Cards raise it.** There is no other cost, so play as many as you dare.
- **It multiplies your damage.** The bar has five equal parts, from ×1 to ×5.
- **Threats raise it too.** Stripes on the bar show how much they will add. Guard stops it before it lands.
- **At 100, whoever acted last breaks.** They and their cards are gone, and panic falls to 50. Your three crew are your lives.
- **Kills calm you**, and threats add more fear each turn, so waiting never pays.

Each crew member holds two of their own four cards. Behind each door are threats and a prize: a part, a relic or a rest. **A part is welded to a card you have, and the numbers add up.** The deck never grows. Panic carries from room to room.

The Marine hits hard and frightens everyone. The Medic moves panic up or down. The Engineer's machines work every turn. The Android feels nothing: it is never multiplied, never breaks, and can't go on alone.

## Where things are

- `rules/book.gd`: every number and name. `rules/run.gd`: how a run works, with no drawing or sound.
- `game/`: the one screen. `main.gd` runs it; the corridor (`stage.gd`, `threat.gd`), the bar (`bar.gd`) and the cards (`card.gd`) draw themselves. `effects.gd` and `sound.gd` make it land. `tap.gd` is every button, and `look.gd` holds colours and lettering.
- `art/`, `sounds/`, `shaders/`, `fonts/`: carried over from the first version. The scripts that make the pictures are in `art-source/` on the branch of pull request 3.
- `web/`: builds the same game as a web page.

## Running it

Open the folder in Godot 4.8 and press Play. `GODOT=/path/to/godot web/build.sh` makes the web page in `build/web`. The iOS export makes an Xcode project; its app ID and team ID are placeholders, and the paid unlock is not in this version yet.

## Checks

Run Godot's import once first: `godot --headless --path . --import`

    godot --headless --path . -s tests/rules.gd                    # each rule, and 300 random runs
    godot --headless --path . -s tests/bots.gd -- 40 0             # how hard it is: runs, level
    godot --path . --fixed-fps 60 -s tests/play.gd -- 1 /tmp/shots # a whole run by touch, with pictures

Bots win about 67, 46, 22 and 3% of runs on the four levels.
