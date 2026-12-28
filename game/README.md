# Nervewreck

A whole run: three decks of the ship, each with its own boss, four crew, a Trader, corridor hazards, nests, four threat levels, relics, upgrades, welds, rare cards, records, unlocks, and one thing carried over from run to run. The same Godot 4.8 project makes the iPhone app and the web page.

Open this folder in Godot and press Play. To build:

    game/tools/iphone.sh YOUR_APPLE_TEAM_ID     # an Xcode project, on a Mac with Xcode
    GODOT=path/to/godot game/web/build.sh       # the web page, into game/build/web

The game needs iOS 17 or later, because the purchase add-on does.

It won't build for the simulator on an Apple silicon Mac with Godot's standard export templates. Their simulator library is Intel only, and iOS 27 simulators need Apple silicon code. The purchase add-on has no simulator version either.

Run the iPhone version from Xcode, not from the phone's home screen, when testing the shop. Apple's local test shop only works that way. If the shop doesn't know the product, choose `unlock.storekit` in Xcode under Product > Scheme > Edit Scheme > Run > Options.

## What to check on the phone

- **Touch:** does swiping a card up feel as good as it does on the first web page?
- **Vibration:** the heartbeat from panic 65, hits counting up, kills, a crew member breaking, each stamp of the pay after a fight, and a weld.
- **Sound:** through the speaker, through headphones, and after a phone call. The heartbeat should stay in time with the music.
- **Speed:** time from tapping the icon to the first screen, and whether movement stays smooth.
- **Opening:** it plays once, on the first launch, and a tap skips it. To see it again, delete the app and reinstall it.
- **Leaving:** close the app mid-fight, open it again and press Continue.
- **iPhone Duo:** build with Xcode 27.1 or later, or iOS shows the game in a smaller box. Run it in the Duo simulator closed, open both ways up, and beside another app. Fold and unfold it mid-fight, with a panel open, and while holding a card. Nothing should sit under the side bar.
- **Shop** (off for now, see `ON` in `store.gd`): Menu > Try the shop. Buy, cancel, restore, then delete the app, reinstall and restore.

## What is where

- `rules/`: the game itself, with no drawing or sound. `data.gd` has every number and name. `rules.gd` reads a run and moves it from room to room. `turn.gd` plays a card or ends a turn. `shop.gd` is the Trader. `words.gd` puts sentences together from the numbers.
- `fight/`: `fight.gd` shows a fight and takes input, and `playback.gd` plays the steps the rules return. The rest are the pieces of that screen.
- `screens/`: the opening and title screen (`title.gd`), the map, the panels and what they say, the pay after a fight (`payday.gd`), the full screen for a new weld or relic (`moment.gd`), the notices, and the look: colours, lettering and boxes.
- `main.gd`: which screen a run is on, records, unlocks and saving.
- `sounds.gd`: sound effects and vibration. `music.gd`: the music, in layers that follow panic. `main.gd`'s `_score()` says which piece plays where.
- `store.gd`: the one-off purchase. It is off while the game is being tested, so everything is open. Set `ON` to true to bring it back.
- `tools/bots.gd`: simple players that play whole runs, to check the balance.
- `web/`: the page around the web version.
- `addons/godot-iap`: version 4.7.3 of [godot-iap](https://github.com/hyodotdev/openiap/tree/main/libraries/godot-iap), MIT licence, unmodified.

The screens have three shapes, chosen by `Look.shape()`: a phone, an opened foldable or small tablet held upright, and the same on its side. `main.gd` hands each screen the safe area in `fit(safe)`. Pictures and panels run to every edge, and words, cards and buttons stay inside it.

A piece of the screen that extends `Part` draws itself again only when something it shows has changed. That is most of what keeps the game light on a phone.

To change a number, change it in `rules/data.gd`. A new card, relic, upgrade or rest also needs a picture, `art/card-<id>.png`. A new threat needs `art/<id>.png` and `sounds/<id>.wav`, and a boss also needs `art/<id>2.png` for its second form.

The look is an ink comic. Every picture is drawn in code: `python3 art-source/make.py`, from the top of the repository, writes them all into `art/`. Threats are in `threats.py`, crew in `crew.py`, cards and symbols in `cards.py`, rooms and decks in `scenes.py`, and the opening and the title lettering in `title.py`. A fight is one room that fills the screen: `fight/page.gd` picks its picture and light, `stage.gd` draws it and the dark that closes in with panic, and `effects.gd` slams a crew panel in for a strong hit. Each human crew member has four faces, `Marine.png` to `Marine-3.png`: calm, uneasy, terrified and broken, and `Look.face()` picks one. Only cards that would kill something burn, and they burn higher if they would clear the room. Lettering is Bangers for names and numbers, and Barlow Condensed for sentences, both under the SIL Open Font Licence in `fonts/`.

All sound is made in code too, with no recordings, samples or bought music, so there is nothing to license. `python3 sound-source/make.py`, from the top of the repository, writes the effects into `sounds/` and the music into `music/`. Add names to make only those. It needs numpy, scipy and ffmpeg. Every piece of music is in D minor at 120 beats a minute and lasts 16 or 32 seconds, so that any of them can play together. Heartbeats land on the music's sixteenths, and effects with a tune use the notes D F G A C.

## Checks

    godot --headless --path game -s tests/rules.gd

This includes 400 whole recorded runs (`tests/runs.txt`), which have to go exactly the same way. A deliberate change to the rules or numbers will fail them. Add `-- record` to write new checksums, and say so in the commit. The rules no longer match the first web version (`prototypes/ship-deck`), which stays as it was.

After changing numbers, see how whole runs go: threat level, hot or cold style, first run, how many.

    godot --headless --path game -s tools/bots.gd -- 1 hot 0 20

The aim is about 45, 30, 12 and 3% wins on the four levels, half of the runs with something carried over, and 100 to 110 turns in a won run, which should be about 40 minutes for a person.

The app ID, product ID, price and icon are placeholders.
