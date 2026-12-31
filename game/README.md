# Nervewreck

A whole run: three decks of the ship, each with its own boss, four crew, a Trader, corridor hazards, nests, four threat levels, relics, upgrades, welds, rare cards, 30 goals, a collection, one shared ship a day, and one thing carried over from run to run. The same Godot 4.8 project makes the iPhone app and the web page.

Open this folder in Godot and press Play. To build:

    game/tools/iphone.sh YOUR_APPLE_TEAM_ID     # an Xcode project, on a Mac with Xcode
    GODOT=path/to/godot game/web/build.sh       # the web page for claude.ai, into game/build/web
    GODOT=path/to/godot game/web/build.sh --pages   # the same for GitHub Pages

The game needs iOS 17 or later, because the purchase add-on does.

It won't build for the simulator on an Apple silicon Mac with Godot's standard export templates. Their simulator library is Intel only, and iOS 27 simulators need Apple silicon code. The purchase add-on has no simulator version either.

Run the iPhone version from Xcode, not from the phone's home screen, when testing the shop. Apple's local test shop only works that way. If the shop doesn't know the product, choose `unlock.storekit` in Xcode under Product > Scheme > Edit Scheme > Run > Options.

## What to check on the phone

- **Touch:** does swiping a card up feel as good as it does on the first web page?
- **Vibration:** a light tap for a card, a heavy thud for a kill or a weld, a long one for a break, and the heartbeat only from panic 90. `FEEL` in `sounds.gd` has them all. They go through Godot's own vibration call. Sharper taps would need an add-on for Core Haptics, and a Mac to build it.
- **Sound:** through the speaker, through headphones, and after a phone call. The heartbeat should stay in time with the music.
- **Speed:** time from tapping the icon to the first screen, and whether movement stays smooth.
- **Feel:** do cards follow the thumb closely, and does a card touched while a hit is still playing out get picked up straight after? Do the map, the prize screen and the Trader stay smooth? They redraw all the time while they are open.
- **First fight:** a new player goes from New game straight into a fight where the mission commander explains what is on the screen, says which card to play, and ends in a ×5 kill. It should take about a minute.
- **Mission commander:** do his pop-ups come at the right moment, and is Next easy to reach? How to play > Teach me again starts him over.
- **Fast fights:** Settings > Speed up fights. A break, a weld and the title keep their own pace.
- **Opening:** it plays once, on the first launch, and a tap skips it. To see it again, delete the app and reinstall it.
- **Leaving:** close the app mid-fight and open it again: the title fills the screen, then the menu offers Continue and New game. Switch to another app and back, and the fight is still there.
- **iCloud** (needs `--icloud`, below): play a room on one device, close the app, and open it on another with the same Apple account. Continue should go on from there.
- **iPhone Duo:** build with Xcode 27.1 or later, or iOS shows the game in a smaller box. Run it in the Duo simulator closed, open both ways up, and beside another app. Fold and unfold it mid-fight, with a panel open, and while holding a card. Nothing should sit under the side bar.
- **Shop** (off for now, see `ON` in `store.gd`): Menu > Try the shop. Buy, cancel, restore, then delete the app, reinstall and restore.

## What is where

- `rules/`: the game itself, with no drawing or sound. `data.gd` has every number and name. `rules.gd` reads a run and moves it from room to room. `turn.gd` plays a card or ends a turn. `shop.gd` is the Trader. `words.gd` puts sentences together from the numbers.
- `fight/`: `fight.gd` shows a fight and takes input, and `playback.gd` plays the steps the rules return. The rest are the pieces of that screen.
- `screens/`: the opening and title screen (`title.gd`), the map, the panels and what they say, the table where prizes turn over and the Trader sells (`prizes.gd`), the wipe between screens (`wipe.gd`), the pay after a fight (`payday.gd`), the full screen for a new weld or relic (`moment.gd`), the page for a break (`snap.gd`), the pictures on a run's report (`report.gd`), goals (`goal_row.gd`), the notices, and the look: colours, lettering and boxes.
- `main.gd`: which screen a run is on, records, unlocks and saving.
- `sounds.gd`: sound effects and vibration. `music.gd`: the music, in layers that follow panic. `main.gd`'s `_score()` says which piece plays where.
- `cloud.gd`: joins the saves of a player's devices. `ios/icloud.mm` is the part that talks to Apple.
- `store.gd`: the one-off purchase. It is off while the game is being tested, so everything is open. Set `ON` to true to bring it back.
- `tools/bots.gd`: simple players that play whole runs, to check the balance.
- `web/`: the page around the web version.
- `addons/godot-iap`: version 4.7.3 of [godot-iap](https://github.com/hyodotdev/openiap/tree/main/libraries/godot-iap), MIT licence, unmodified.

The screens have three shapes, chosen by `Look.shape()`: a phone, an opened foldable or small tablet held upright, and the same on its side. `main.gd` hands each screen the safe area in `fit(safe)`. Pictures and panels run to every edge, and words, cards and buttons stay inside it.

Movement is in one place, `screens/motion.gd`: rise, slam, pop, bump, press and refuse. It only changes how a control is drawn, so it is safe inside containers, and it does nothing for people who ask their phone for less movement. Buttons come from `Look.button()` and spring by themselves. Go from one screen to another with `main.travel()`, which changes the run while the wipe covers the screen. Cards in the hand and on the prize table follow springs, so set `home` (or the spot) and leave the rest to them.

Players learn by playing, so keep words short. The first fight goes straight into a first run. `fight/coach.gd` points at the card to play there. Everything else is taught by the mission commander, over the radio. `screens/guide.gd` brings up each lesson in `Words.COMMANDER` once ever, when it first matters, and the game waits until the player presses Next. Outside the first fight there is at most one lesson a turn, apart from warnings that someone is about to break or die. "Turn off" on any lesson stops them, Settings turns them back on, and How to play has "Teach me again". A new lesson needs its words there, a case in `_fits()`, and one in `tests/guide.gd`. A card or relic says everything it does on its face: `Words.gist()` writes a card's lines, and a relic's text in `data.gd` has to stay under about ten words to fit.

`fight/danger.gd` is the alarm: a band across the screen whenever ending the turn, or the card you hold, would end the run or break someone. `Words.peril()` decides what it says. A break is shown in three parts, because panic falls to 50 as it happens: the meter hits 100, the page says what pushed it and who acted last, and then panic falls.

A piece of the screen that extends `Part` draws itself again only when something it shows has changed. That is most of what keeps the game light on a phone.

## iCloud saves

Off unless you build with `game/tools/iphone.sh YOUR_APPLE_TEAM_ID --icloud`. Apple signs iCloud only for paid Developer Program members, so a free account can't build it. The game always saves on the phone first and never waits for iCloud.

Records from every device add up. The run is the one that was played last, and it only comes in on the menu, never in the middle of another. Sound, vibration and fast fights stay with each device. A save from a newer version of the game is left alone.

`cloud.gd` leaves a file in the app's Documents folder and `ios/icloud.mm` puts it in iCloud's key-value storage, and the other way round. That avoids a second Swift add-on, whose copy of SwiftGodotRuntime would clash with the one in godot-iap. If something new has to survive between runs, add it to `SAVED` in `main.gd`, and to `RECORDS` (and `Cloud.merge()`) or `RUN` if other devices should have it.

## Changing the game

To change a number, change it in `rules/data.gd`. A new card, relic, upgrade or rest also needs a picture, `art/card-<id>.png`. A new threat needs `art/<id>.png` and `sounds/<id>.wav`, and a boss also needs `art/<id>2.png` for its second form. The ordinary threats also have `art/<id>-hit.png` and `art/<id>-hurt.png`, shown for a moment as they strike and are struck; list them in `POSED` in `fight/threat.gd`.

Goals are `UNLOCKS` in `data.gd`, and `Rules.count()` counts what they ask for. A goal with `after` stays hidden until that one is reached. Prizes add variety, not power: cards, relics, signals and second suits. The first fight is `Rules.lesson()`, and `fight/coach.gd` points at the next card. The ship of the day is `Rules.daily()`: its map, crew and prizes come from the date alone, so there is no server, and scores are compared by copying them.

The look is an ink comic. Every picture is drawn in code: `python3 art-source/make.py`, from the top of the repository, writes them all into `art/`. Threats are in `threats.py`, crew in `crew.py`, cards and symbols in `cards.py`, rooms and decks in `scenes.py`, the Trader in `trader.py`, the mission commander in `commander.py`, and the opening and the title lettering in `title.py`. A fight is one room that fills the screen: `fight/page.gd` picks its picture and light, `stage.gd` draws it and the dark that closes in with panic, and `effects.gd` slams a crew panel in for a strong hit. Each human crew member has four faces, `Marine.png` to `Marine-3.png`: calm, uneasy, terrified and broken, and `Look.face()` picks one. `-b` in a name is the second suit, and `snap-Marine.png` is the page for a break. Each deck has its own corridor: `corridor`, `cabins` and `bridgeway` in `scenes.py`. Only cards that would kill something burn, and they burn higher if they would clear the room. Lettering is Bangers for names and numbers, and Barlow Condensed for sentences, both under the SIL Open Font Licence in `fonts/`.

All sound is made in code too, with no recordings, samples or bought music, so there is nothing to license. `python3 sound-source/make.py`, from the top of the repository, writes the effects into `sounds/` and the music into `music/`. Add names to make only those. It needs numpy, scipy and ffmpeg. Every piece of music is in D minor at 120 beats a minute and lasts 16 or 32 seconds, so that any of them can play together. Heartbeats land on the music's sixteenths, and effects with a tune use the notes D F G A C.

## Checks

    godot --headless --path game -s tests/rules.gd
    godot --headless --path game -s tests/saves.gd

`saves.gd` opens the real game to check the menu, saving, and two devices sharing iCloud. It prints an error about a failed decompression, which is it trying a damaged save.

    godot --headless --fixed-fps 60 --path game -s tests/guide.gd
    godot --headless --fixed-fps 60 --path game -s tests/sounds.gd -- 20

`guide.gd` brings up every one of the commander's lessons on four shapes of screen, then plays a new player's first fight and first room. On a computer with a screen, leave out `--headless` and add `-- shots FOLDER` to save a picture of each.

`sounds.gd` checks the music's layers, then plays music and sounds much harder than a fight does, for that many seconds. **Never change the volume of an `AudioStreamPlayer` while it plays.** In Godot 4.8 that can close the whole game, because the old volume may be freed while the audio thread is reading it. Fade a bus instead: each piece of music, `breath` and `ring` have their own in `default_bus_layout.tres`, named after the file. A new piece of music needs one too. `Sounds.play()` always sets up a player that isn't playing.

`rules.gd` includes 400 whole recorded runs (`tests/runs.txt`), which have to go exactly the same way. A deliberate change to the rules or numbers will fail them. Add `-- record` to write new checksums, and say so in the commit. The rules no longer match the first web version (`prototypes/ship-deck`), which stays as it was.

After changing numbers, see how whole runs go: threat level, hot or cold style, first run, how many.

    godot --headless --path game -s tools/bots.gd -- 1 hot 0 20

Add `all` at the end to let in everything the goals unlock.

The aim is about 45, 30, 12 and 3% wins on the four levels, half of the runs with something carried over, and 100 to 110 turns in a won run, which should be about 40 minutes for a person.

The app ID, product ID, price and icon are placeholders.
