class_name Book
## Everything in the game that is a number or a name. How it all works is in run.gd.

## Panic runs from 0 to LIMIT, in five equal parts. The part you are in is your multiplier.
const LIMIT := 100
const PART := 20
const START := 30 ## panic at the start of a run
const AFTER_BREAK := 50
const HAND := 2 ## cards each crew member holds
const TEAM := 3
const BREATH := 20 ## panic lost by taking a breath in place of a prize
const REST := 50 ## panic lost in a quiet room
const RELIEF := 10 ## panic lost with every kill
const DREAD := 0.25 ## threats add this much more fear each turn, as a share, so waiting never pays

## cold: panic never changes these cards' numbers. stays: their cards keep working every turn.
## calm: can't break, and can't carry on alone.
const CREW := {
	"Marine": {"text": "Hits hardest, and pays for it in panic."},
	"Medic": {"text": "Raises or lowers panic exactly when you need it."},
	"Engineer": {"text": "Builds machines that work every turn. Panic doesn't change them.", "cold": true, "stays": true},
	"Android": {"text": "Feels nothing, so its cards are never multiplied. It can't break, but it can't go on alone.", "cold": true, "numb": true},
}

## A card is a list of these. A new card has one; welding adds another, and all the numbers add up.
## In order, a card adds fear, then hits, then guards and calms. all: it hits every threat.
## word: what a card is called once this has been welded to it. Each crew member starts with their first four.
const PARTS := {
	"shotgun": {"crew": "Marine", "name": "Shotgun", "word": "Heavy", "hit": 9, "fear": 11},
	"burst": {"crew": "Marine", "name": "Burst Fire", "word": "Rapid", "hit": 5, "fear": 5},
	"flare": {"crew": "Marine", "name": "Flare", "word": "Burning", "hit": 3, "all": true, "fear": 5},
	"brace": {"crew": "Marine", "name": "Brace", "word": "Braced", "guard": 14, "fear": 1},
	"butt": {"crew": "Marine", "name": "Rifle Butt", "word": "Blunt", "hit": 2},
	"breach": {"crew": "Marine", "name": "Breach Charge", "word": "Breaching", "hit": 12, "fear": 22},
	"suppress": {"crew": "Marine", "name": "Suppress", "word": "Roaring", "hit": 2, "all": true, "guard": 5, "fear": 8},
	"berserk": {"crew": "Marine", "name": "Berserk", "word": "Savage", "hit": 6, "fear": 10},

	"sedate": {"crew": "Medic", "name": "Sedative", "word": "Soothing", "calm": 13},
	"adren": {"crew": "Medic", "name": "Adrenaline", "word": "Wired", "fear": 20},
	"rivet": {"crew": "Medic", "name": "Rivet Gun", "word": "Riveted", "hit": 5},
	"breath": {"crew": "Medic", "name": "Slow Breath", "word": "Slow", "calm": 5, "guard": 5},
	"dress": {"crew": "Medic", "name": "Field Dressing", "word": "Dressed", "calm": 12},
	"steady": {"crew": "Medic", "name": "Steady Hands", "word": "Steady", "hit": 3, "calm": 6},
	"defib": {"crew": "Medic", "name": "Defib", "word": "Shocking", "hit": 5, "fear": 6},
	"digin": {"crew": "Medic", "name": "Dig In", "word": "Dug-in", "guard": 11},

	"turret": {"crew": "Engineer", "name": "Turret", "word": "Armed", "hit": 4, "fear": 4},
	"vent": {"crew": "Engineer", "name": "Vent", "word": "Vented", "calm": 8, "fear": 3},
	"shield": {"crew": "Engineer", "name": "Shield Rig", "word": "Shielded", "guard": 6, "fear": 3},
	"coil": {"crew": "Engineer", "name": "Arc Coil", "word": "Arcing", "hit": 2, "all": true, "fear": 4},
	"drone": {"crew": "Engineer", "name": "Drone", "word": "Guided", "hit": 3},
	"sentry": {"crew": "Engineer", "name": "Sentry", "word": "Hot", "hit": 6, "fear": 12},
	"freezer": {"crew": "Engineer", "name": "Deep Freeze", "word": "Frozen", "calm": 3, "guard": 3},
	"bulwark": {"crew": "Engineer", "name": "Bulwark", "word": "Plated", "guard": 6, "fear": 6},

	"servo": {"crew": "Android", "name": "Servo Punch", "word": "Driven", "hit": 8},
	"rail": {"crew": "Android", "name": "Rail Shot", "word": "Charged", "hit": 10},
	"frame": {"crew": "Android", "name": "Hold Frame", "word": "Locked", "guard": 8},
	"sweep": {"crew": "Android", "name": "Cold Sweep", "word": "Sweeping", "hit": 4, "all": true},
	"coolant": {"crew": "Android", "name": "Coolant", "word": "Cooled", "calm": 9, "guard": 3},
	"core": {"crew": "Android", "name": "Cold Core", "word": "Cold", "hit": 6},
	"scan": {"crew": "Android", "name": "Scan", "word": "Tracking", "guard": 6},
	"execute": {"crew": "Android", "name": "Execute", "word": "Final", "hit": 9},
}

const RELICS := {
	"redline": {"name": "Red Line", "text": "Your crew break at 120 panic, not 100."},
	"tags": {"name": "Dog Tags", "text": "Your multiplier is 1 higher for each crew member you've lost."},
	"ice": {"name": "Ice Water", "text": "Below 20 panic, your multiplier is 5."},
	"exhale": {"name": "Exhale", "text": "A kill takes away 22 panic, not 10."},
	"spill": {"name": "Spillover", "text": "Damage left over from a kill carries on into the next threat."},
	"skin": {"name": "Thick Skin", "text": "Guard you don't use stays for the next turn."},
	"chorus": {"name": "Echo", "text": "The third card you play each turn happens twice."},
	"steady": {"name": "Steady Nerve", "text": "Your multiplier can't fall until your turn is over."},
	"battery": {"name": "Spare Battery", "text": "Every fight starts with a Drone already working."},
}

## Threats repeat their moves in order. Each move adds fear to your panic.
## hunts: multiplied by your own multiplier. grows: this much worse every turn.
## pierces: guard doesn't stop it. shell: soaks up this much damage until its next move.
const THREATS := {
	"crawler": {"name": "Crawler", "hp": 40, "moves": [{"name": "Claw", "fear": 9}, {"name": "Skitter", "fear": 7}, {"name": "Shell up", "fear": 4, "shell": 12}]},
	"screamer": {"name": "Screamer", "hp": 32, "moves": [{"name": "Wail", "fear": 6, "pierces": true}, {"name": "Shriek", "fear": 10, "pierces": true}]},
	"stalker": {"name": "Stalker", "hp": 56, "moves": [{"name": "Circle", "fear": 3, "hunts": true}, {"name": "Pounce", "fear": 4, "hunts": true}]},
	"bloom": {"name": "Bloom", "hp": 46, "moves": [{"name": "Spread", "fear": 4, "grows": 3}, {"name": "Strangle", "fear": 6, "grows": 3}]},
	"captain": {"name": "Captain", "hp": 150, "moves": [{"name": "Roll call", "fear": 16}, {"name": "Stare", "fear": 5, "hunts": true}, {"name": "Reel in", "fear": 15, "pierces": true}, {"name": "Close ranks", "fear": 8, "shell": 25}]},
}

## Two doors for each room, then the Captain. A door is what waits behind it and what you win.
const PACKS := [
	[["crawler"], ["bloom"], ["stalker"], ["screamer", "screamer"]],
	[["crawler", "screamer"], ["bloom", "screamer"], ["stalker", "screamer"], ["crawler", "crawler"]],
	[["stalker", "bloom"], ["crawler", "bloom"], ["crawler", "screamer", "screamer"], ["stalker", "crawler"]],
	[["stalker", "screamer", "crawler"], ["bloom", "crawler", "bloom"], ["stalker", "stalker"], ["crawler", "bloom", "screamer"]],
]
## For each room, which row of PACKS each door uses, and its prize.
const ROOMS := [
	[[0, "part"], [0, "part"]],
	[[1, "part"], [2, "relic"]],
	[[1, "part"], [1, "rest"]],
	[[2, "part"], [3, "relic"]],
	[[2, "part"], [2, "rest"]],
	[[2, "part"], [3, "relic"]],
	[[3, "part"], [2, "rest"]],
]

const LEVELS := [
	{"name": "Static", "fear": 1.2, "hp": 1.6, "text": "For a first run."},
	{"name": "Mayday", "fear": 1.32, "hp": 1.7, "text": "They are stronger, and so is the fear."},
	{"name": "Last Words", "fear": 1.47, "hp": 1.8, "text": "A mistake costs you someone."},
	{"name": "Dead Air", "fear": 1.68, "hp": 1.95, "text": "Nobody should come back from this."},
]


static func starters(who: String) -> Array:
	return of(who).slice(0, 4)


## Every part that belongs to one crew member, in order.
static func of(who: String) -> Array:
	return PARTS.keys().filter(func(id: String) -> bool: return PARTS[id].crew == who)


## What a card adds up to.
static func sum(card: Array) -> Dictionary:
	var total := {"fear": 0, "hit": 0, "guard": 0, "calm": 0, "all": false}
	for id: String in card:
		for key: String in total:
			if key == "all":
				total.all = total.all or PARTS[id].has("all")
			else:
				total[key] += PARTS[id].get(key, 0)
	return total


static func title(card: Array) -> String:
	var first: String = PARTS[card[0]].name
	return first if card.size() == 1 else "%s %s" % [PARTS[card[-1]].word, first]
