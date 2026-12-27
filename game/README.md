# Dead Air in Godot

One fight, the Stalker and the Screamer against the Marine and the Medic, built to find out whether Godot works for this game on a real iPhone. The rules and numbers come from the web prototype in `prototypes/panic-fight` (pull request 1). It has no rooms, relics or welds.

Open this folder in Godot 4.8 and press Play, or put it on an iPhone from a Mac with Xcode:

    game/tools/iphone.sh YOUR_APPLE_TEAM_ID

Run it from Xcode, not from the phone's home screen, when testing the unlock. Apple's local test shop only works that way. If the shop doesn't know the product, choose `unlock.storekit` in Xcode under Product > Scheme > Edit Scheme > Run > Options.

## What to check on the phone

- **Touch:** does swiping a card up feel as good as it does on the web page?
- **Vibration:** the heartbeat from panic 65, hits, and a crew member breaking.
- **Sound:** through the speaker, through headphones, and after a phone call.
- **Speed:** time from tapping the icon to the first card, and whether movement stays smooth.
- **Leaving:** close the app mid-fight and open it again.
- **Unlock:** Menu > Try the unlock. Buy, cancel, restore, then delete the app, reinstall and restore.

## What is where

- `rules.gd`: the rules and numbers, with no drawing or sound.
- `fight.gd`, `fight.tscn`: the screen, and the flow of a fight.
- `hand.gd`, `card.gd`, `threat.gd`, `gauge.gd`, `status.gd`, `sheet.gd`: its parts.
- `sounds.gd`: sound and vibration. `tools/make_sounds.gd` makes the sound files from code.
- `store.gd`: the unlock. Nothing is locked yet.
- `addons/godot-iap`: version 4.7.3 of [godot-iap](https://github.com/hyodotdev/openiap/tree/main/libraries/godot-iap), MIT licence, unmodified.

The app ID, product ID, price and art are placeholders.

## Checks

    godot --headless --path game -s tests/check_rules.gd

To prove the rules still match the web prototype, replay 500 of its fights:

    node game/tests/trace.js prototypes/panic-fight/engine.js > /tmp/trace.json
    godot --headless --path game -s tests/check_rules.gd -- trace /tmp/trace.json
