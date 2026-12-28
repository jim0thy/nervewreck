# Nervewreck in Godot

One full deck of the ship: the map, four crew, the Captain, four threat levels, relics, welds, rare cards, records and unlocks. The rules, numbers, pictures and effects come from the web version in `prototypes/ship-deck` (pull request 3).

Open this folder in Godot 4.8 and press Play, or put it on an iPhone from a Mac with Xcode:

    game/tools/iphone.sh YOUR_APPLE_TEAM_ID

Run it from Xcode, not from the phone's home screen, when testing the shop. Apple's local test shop only works that way. If the shop doesn't know the product, choose `unlock.storekit` in Xcode under Product > Scheme > Edit Scheme > Run > Options.

## What to check on the phone

- **Touch:** does swiping a card up feel as good as it does on the web page?
- **Vibration:** the heartbeat from panic 65, hits counting up, kills, and a crew member breaking.
- **Sound:** through the speaker, through headphones, and after a phone call.
- **Speed:** time from tapping the icon to the first screen, and whether movement stays smooth.
- **Leaving:** close the app mid-fight and open it again.
- **Shop:** Menu > Try the shop. Buy, cancel, restore, then delete the app, reinstall and restore.

## Taking changes from the web version

Numbers, words and pictures (cards, relics, threats, attacks, levels, rooms) come across with one command, which rewrites `data.json` and `art/`:

    node game/tools/pull_web.js prototypes/ship-deck

A rule that works in a new way has to be written in `rules.gd` too. The checks below show whether anything differs.

## Checks

    godot --headless --path game -s tests/check_rules.gd

To prove the rules still match the web version, replay 400 of its runs, room by room:

    node game/tests/trace.js prototypes/ship-deck/engine.js > /tmp/trace.json
    godot --headless --path game -s tests/check_rules.gd -- trace /tmp/trace.json

## What is where

- `rules.gd`, `data.json`: the rules and the numbers, with no drawing or sound.
- `main.gd`: which screen a run is on, its panels, records, unlocks and saving.
- `fight.gd`: shows a fight and plays its steps. Its parts are `hand.gd`, `card.gd`, `threat.gd`, `crew.gd`, `stage.gd`, `gauge.gd`, `vitals.gd`, `air.gd`, `fire.gd`, `intel.gd` and `effects.gd`.
- `map.gd`, `sheet.gd`, `pick.gd`, `toast.gd`: the map, the panels, the things to choose, and the notices.
- `words.gd`: every sentence put together from the numbers. `look.gd`, `cut.gd`: colours, lettering and boxes.
- `sounds.gd`: sound and vibration. `tools/make_sounds.gd` makes the sound files from code.
- `store.gd`: the one-off purchase. Nothing is locked yet.
- `addons/godot-iap`: version 4.7.3 of [godot-iap](https://github.com/hyodotdev/openiap/tree/main/libraries/godot-iap), MIT licence, unmodified.

The app ID, product ID, price and icon are placeholders.
