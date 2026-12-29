class_name Data
## Every number and name in the game. The rules read them from here.

const RULES := {
	"hand": 5, "oxygen": 3, "health": 40, "startPanic": 40, "breakReset": 50, "limit": 100, "crewSize": 3,
	"healAfterFight": 6,
	"patch": 8, # health for taking no card after a fight
	"team": 3, # when all three crew act in one turn, every threat takes this for each card played so far
	"partner": 0.35, # how often the missing half of a weld is among the cards you find, if neither half is a starting card
	"rare": 0.125, # how often a found card is its rare version
	"hazard": 0.65, # how often a corridor has a hazard
	"runner": 0.22, # how often a fight has a Runner in it, if there is space
	"deeper": 1.3, # how much tougher the threat behind one more door is
	"lastOxygen": 2, # extra oxygen for the last breath
	"liftHeal": 12, # health for the ride to the next deck
	"calm": 40, # below this, cards and devices marked calm count double
	"curve": [[90, 5], [65, 3], [40, 2], [0, 1]], # [panic at or above, multiplier]
}

## leaves is what the others pick up when someone breaks.
const CREW := {
	"Marine": {"role": "Lands big hits. Spikes panic.", "immune": false, "leaves": ["burst", "shotgun"]},
	"Medic": {"role": "Raises or lowers panic precisely.", "immune": false, "leaves": ["sedate", "dress"]},
	"Engineer": {"role": "Builds devices that act every turn. Best below 40 panic.", "immune": false, "leaves": ["turret", "plate"]},
	"Android": {"role": "Same numbers at any panic. Never breaks, never multiplied.", "immune": true, "leaves": []},
}

## What a card has unless it says otherwise.
const CARD := {
	"damage": 0, "block": 0, "heal": 0, "draw": 0, "panic": 0,
	"setPanic": -1, # panic goes to this, whatever it was
	"debt": 0, # oxygen lost next turn, or gained if it is below 0
	"all": false, # hits every threat
	"calm": false, # damage and block double below 40 panic, and the multiplier never applies
	"flat": false, # the multiplier never applies
	"fire": false, # every device acts at once
	"air": 0, # oxygen, at once
	"pain": 0, # health it costs you, which never kills you
	"per": {}, # more damage: "chain" for each card already played this turn, "device" for each one running, "hurt" for every 4 health missing
	"finish": false, # double damage against a threat at half health or less
	"stagger": 1, # its damage counts this many times towards breaking an attack
	"pierce": false, # goes through a shell
	"numb": false, # blocks 1 more for every 10 panic
	"mark": 0, # everything that hits this threat does this much more, until your next turn
	"stun": false, # the threat loses its next turn, or every threat does with all
	"once": false, # gone until the next fight, so nobody stalls to heal
	"device": {}, # stays for the fight and acts every turn
	"core": false, # in the deck from the start; the rest are found
	"extra": false, # offered only once it has been unlocked
	"token": false, # never offered
	"rare": false,
	"of": "", # who left it behind
	"from": [], # welded from these two, which leave the deck
}
const DEVICE := {
	"damage": 0, "block": 0, "panic": 0, "all": false, "calm": false,
	"air": 0, # oxygen every turn
	"hot": false, # the multiplier applies
}

## Panic lands first, then damage uses the new multiplier.
const _CARDS := {
	"burst": {"crew": "Marine", "core": true, "name": "Burst Fire", "cost": 1, "damage": 6, "panic": 8},
	"shotgun": {"crew": "Marine", "core": true, "name": "Shotgun", "cost": 2, "damage": 11, "panic": 14},
	"flare": {"crew": "Marine", "core": true, "name": "Flare", "cost": 1, "damage": 2, "all": true, "panic": 10},
	"brace": {"crew": "Marine", "core": true, "name": "Brace", "cost": 1, "block": 9, "panic": 5},
	"butt": {"crew": "Marine", "name": "Rifle Butt", "cost": 0, "damage": 2, "panic": 4},
	"breach": {"crew": "Marine", "name": "Breach Charge", "cost": 3, "damage": 18, "panic": 20},

	"sedate": {"crew": "Medic", "core": true, "name": "Sedative", "cost": 1, "panic": -30},
	"adren": {"crew": "Medic", "core": true, "name": "Adrenaline", "cost": 0, "panic": 12, "draw": 2},
	"pulse": {"crew": "Medic", "name": "Pulse Check", "cost": 1, "setPanic": 85, "draw": 1},
	"rivet": {"crew": "Medic", "core": true, "name": "Rivet Gun", "cost": 1, "damage": 5},
	"dress": {"crew": "Medic", "core": true, "name": "Field Dressing", "cost": 1, "heal": 8, "once": true},
	"breath": {"crew": "Medic", "name": "Slow Breath", "cost": 1, "panic": -12, "block": 7},

	"turret": {"crew": "Engineer", "core": true, "name": "Turret", "cost": 1, "device": {"damage": 3, "calm": true}},
	"vent": {"crew": "Engineer", "core": true, "name": "Vent", "cost": 1, "device": {"panic": -9}},
	"plate": {"crew": "Engineer", "core": true, "name": "Hull Plate", "cost": 1, "block": 6, "calm": true},
	"over": {"crew": "Engineer", "core": true, "name": "Overclock", "cost": 1, "damage": 4, "calm": true, "fire": true},
	"coil": {"crew": "Engineer", "name": "Arc Coil", "cost": 2, "device": {"damage": 4, "all": true, "calm": true}},
	"shield": {"crew": "Engineer", "name": "Shield Rig", "cost": 2, "device": {"block": 3}},

	"servo": {"crew": "Android", "core": true, "flat": true, "name": "Servo Punch", "cost": 1, "damage": 11},
	"rail": {"crew": "Android", "core": true, "flat": true, "name": "Rail Shot", "cost": 2, "damage": 24},
	"frame": {"crew": "Android", "core": true, "flat": true, "name": "Hold Frame", "cost": 1, "block": 9},
	"scan": {"crew": "Android", "core": true, "flat": true, "name": "Scan", "cost": 0, "draw": 1, "block": 1},
	"sweep": {"crew": "Android", "flat": true, "name": "Cold Sweep", "cost": 2, "damage": 11, "all": true},
	"coolant": {"crew": "Android", "flat": true, "name": "Coolant", "cost": 1, "panic": -14, "block": 5},

	"suppress": {"crew": "Marine", "extra": true, "name": "Suppress", "cost": 2, "damage": 5, "all": true, "block": 6, "panic": 9},
	"defib": {"crew": "Medic", "extra": true, "name": "Defib", "cost": 1, "heal": 5, "setPanic": 65, "once": true},
	"mine": {"crew": "Engineer", "extra": true, "name": "Trip Mine", "cost": 1, "damage": 8, "calm": true},
	"core": {"crew": "Android", "extra": true, "flat": true, "name": "Cold Core", "cost": 1, "damage": 10, "draw": 1},

	"firing": {"crew": "Marine", "name": "Keep Firing", "cost": 1, "damage": 4, "per": {"chain": 2}, "panic": 7},
	"cornered": {"crew": "Marine", "name": "Cornered", "cost": 1, "damage": 4, "per": {"hurt": 1}, "panic": 8},
	"finish": {"crew": "Marine", "name": "Finish It", "cost": 1, "damage": 5, "finish": true, "panic": 10},
	"shock": {"crew": "Marine", "name": "Shock Grenade", "cost": 1, "damage": 4, "stagger": 3, "panic": 8},
	"cry": {"crew": "Marine", "name": "War Cry", "cost": 0, "air": 1, "panic": 15},
	"o2": {"crew": "Marine", "name": "Oxygen Tank", "cost": 1, "debt": -2},
	"grit": {"crew": "Marine", "name": "Grit Teeth", "cost": 0, "damage": 6, "pain": 3, "panic": 3},

	"weak": {"crew": "Medic", "name": "Weak Spot", "cost": 1, "mark": 6},
	"scalpel": {"crew": "Medic", "name": "Scalpel", "cost": 0, "damage": 3, "panic": 5},
	"transfuse": {"crew": "Medic", "name": "Transfusion", "cost": 1, "damage": 6, "heal": 4, "once": true},
	"mask": {"crew": "Medic", "name": "Oxygen Mask", "cost": 0, "air": 2, "once": true},
	"scream": {"crew": "Medic", "name": "Scream", "cost": 1, "damage": 2, "all": true, "stagger": 5, "panic": 20},
	"numb": {"crew": "Medic", "name": "Go Numb", "cost": 1, "block": 4, "numb": true},

	"arc": {"crew": "Engineer", "name": "Discharge", "cost": 1, "damage": 3, "per": {"device": 3}, "calm": true},
	"tools": {"crew": "Engineer", "name": "Toolbox", "cost": 1, "draw": 3},
	"radio": {"crew": "Engineer", "name": "Radio", "cost": 1, "draw": 2, "panic": -10},
	"decoy": {"crew": "Engineer", "name": "Decoy", "cost": 2, "stun": true, "once": true},
	"barricade": {"crew": "Engineer", "name": "Barricade", "cost": 2, "block": 12, "calm": true},
	"scrubber": {"crew": "Engineer", "name": "Air Scrubber", "cost": 3, "device": {"air": 1}},

	"overheat": {"crew": "Android", "flat": true, "name": "Overheat", "cost": 1, "damage": 19, "debt": 1},
	"drillarm": {"crew": "Android", "flat": true, "name": "Drill Arm", "cost": 1, "damage": 9, "pierce": true, "stagger": 2},
	"protocol": {"crew": "Android", "flat": true, "name": "Kill Protocol", "cost": 2, "damage": 17, "finish": true},
	"calc": {"crew": "Android", "flat": true, "name": "Calculate", "cost": 1, "damage": 6, "per": {"chain": 4}},
	"reserve": {"crew": "Android", "flat": true, "name": "Reserve Power", "cost": 0, "air": 1, "draw": 1, "once": true},

	"drone": {"crew": "Engineer", "token": true, "name": "Drone", "cost": 1, "device": {"damage": 3}}, # from the Spare Battery

	"steady": {"crew": "Medic", "name": "Steady Hands", "cost": 1, "damage": 14, "flat": true, "panic": -15, "from": ["sedate", "rivet"]},
	"fireball": {"crew": "Marine", "name": "Fireball", "cost": 2, "damage": 7, "all": true, "panic": 16, "debt": 1, "from": ["flare", "o2"]},
	"distress": {"crew": "Medic", "name": "Distress Call", "cost": 2, "stun": true, "all": true, "panic": 30, "once": true, "from": ["scream", "radio"]},
	"berserk": {"crew": "Marine", "name": "Berserk", "cost": 1, "damage": 9, "panic": 20, "draw": 1, "from": ["shotgun", "adren"]},
	"digin": {"crew": "Marine", "name": "Dig In", "cost": 1, "block": 13, "panic": -5, "from": ["brace", "breath"]},
	"stabil": {"crew": "Medic", "name": "Stabilise", "cost": 1, "heal": 10, "setPanic": 85, "draw": 1, "once": true, "from": ["dress", "pulse"]},
	"close": {"crew": "Marine", "name": "Close Quarters", "cost": 0, "damage": 5, "panic": 9, "from": ["burst", "butt"]},
	"sentry": {"crew": "Engineer", "name": "Hot Sentry", "cost": 1, "panic": 8, "device": {"damage": 3, "hot": true}, "from": ["turret", "burst"]},
	"freezer": {"crew": "Engineer", "name": "Deep Freeze", "cost": 1, "device": {"panic": -9, "block": 2}, "from": ["vent", "frame"]},
	"bulwark": {"crew": "Engineer", "name": "Bulwark", "cost": 1, "block": 8, "calm": true, "draw": 1, "from": ["plate", "scan"]},
	"drive": {"crew": "Engineer", "name": "Overdrive", "cost": 0, "damage": 4, "calm": true, "fire": true, "from": ["over", "adren"]},
	"execute": {"crew": "Android", "flat": true, "name": "Railgun", "cost": 2, "damage": 31, "from": ["rail", "servo"]},

	"tracer": {"crew": "Marine", "extra": true, "name": "Tracer Rounds", "cost": 1, "damage": 3, "mark": 4, "panic": 8},
	"cover": {"crew": "Marine", "extra": true, "name": "Covering Fire", "cost": 1, "damage": 4, "block": 6, "panic": 7},
	"auto": {"crew": "Marine", "extra": true, "name": "Full Auto", "cost": 2, "damage": 3, "per": {"chain": 2}, "all": true, "panic": 15},
	"triage": {"crew": "Medic", "extra": true, "name": "Triage", "cost": 1, "heal": 3, "block": 5, "draw": 1, "once": true},
	"button": {"crew": "Medic", "extra": true, "name": "Panic Button", "cost": 0, "block": 4, "setPanic": 90, "once": true},
	"relay": {"crew": "Engineer", "extra": true, "name": "Relay", "cost": 1, "fire": true, "draw": 1},
	"life": {"crew": "Engineer", "extra": true, "name": "Life Support", "cost": 2, "device": {"block": 2, "panic": -5}},
	"shaped": {"crew": "Engineer", "extra": true, "name": "Shaped Charge", "cost": 2, "damage": 11, "calm": true, "pierce": true},
	"lockdown": {"crew": "Android", "extra": true, "flat": true, "name": "Lockdown", "cost": 2, "stun": true, "block": 6, "once": true},
	"purge": {"crew": "Android", "extra": true, "flat": true, "name": "Purge", "cost": 1, "damage": 8, "all": true, "debt": 1},
}

const RELICS := {
	"redline": {"extra": false, "name": "Red Line", "text": "Panic can reach 130 before anyone breaks. The multiplier still stops at 5."},
	"tags": {"extra": false, "name": "Dog Tags", "text": "When someone breaks, every threat takes 35 damage. From then on your multiplier is 1 higher for each crew member lost."},
	"wind": {"extra": false, "name": "Second Wind", "text": "The first card each turn that lifts panic to 90 or more gives you 1 oxygen."},
	"exhale": {"extra": false, "name": "Exhale", "text": "Every kill lowers panic by 20 and heals 3."},
	"skin": {"extra": false, "name": "Thick Skin", "text": "At 65 panic or more, each block card blocks 3 more."},
	"ice": {"extra": false, "name": "Ice Water", "text": "Below 40 panic your multiplier is 4."},
	"battery": {"extra": false, "name": "Spare Battery", "text": "Every fight starts with a Drone running. It deals 3 damage every turn."},
	"quiet": {"extra": false, "name": "Quiet Boots", "text": "End your turn below 40 panic and you start the next with 1 more oxygen."},
	"magnet": {"extra": false, "name": "Magnet", "text": "Every fight you win pays 3 more scrap."},
	"miser": {"extra": false, "name": "Miser", "text": "Your cards deal 1 more damage for every 12 scrap you hold, up to 3. The multiplier applies."},
	"trophy": {"extra": false, "name": "Trophy Rack", "text": "Every 10 kills in this run, your cards deal 1 more damage for good. The multiplier applies."},
	"wedge": {"extra": false, "name": "Wedge", "text": "Breaking a charging attack gives you 1 oxygen and draws a card."},
	"primer": {"extra": false, "name": "Primer", "text": "The first card you play in every fight costs no oxygen."},
	"lamp": {"extra": false, "name": "Head Lamp", "text": "Draw 2 more cards on the first turn of every fight."},
	"plating": {"extra": false, "name": "Door Plate", "text": "Every fight starts with 8 block."},
	"flask": {"extra": false, "name": "Hip Flask", "text": "A close call also heals 6."},
	"spill": {"extra": true, "name": "Spillover", "text": "Damage beyond a kill carries on into the next threat."},
	"fuse": {"extra": true, "name": "Short Fuse", "text": "Every third card in a turn deals 4 damage to every threat."},
	"chorus": {"extra": true, "name": "Chorus", "text": "All together strikes a second time for almost half the damage."},
	"airline": {"extra": true, "name": "Air Line", "text": "Every kill on your turn draws a card."},
	"slowburn": {"extra": true, "name": "Slow Burn", "text": "When you end your turn, every threat takes 1 damage for every 20 panic."},
	"scav": {"extra": true, "name": "Scavenger", "text": "Every attack you break heals 3."},
	"held": {"extra": true, "name": "Held Breath", "text": "Each card still in your hand when you end your turn blocks 2."},
	"barbs": {"extra": true, "name": "Barbed Plate", "text": "When you block all of an attack, its threat takes 8 damage."},
	"echo": {"extra": true, "name": "Echo", "text": "The first card you play each turn that costs 2 or more draws a card."},
	"crowbar": {"extra": true, "name": "Crowbar", "text": "Eggs take double damage."},
}
## A second suit for each crew member. It changes nothing but how they look.
const SUITS := {
	"suit-Marine": {"crew": "Marine", "name": "Night Watch", "text": "A black and gold suit for the Marine."},
	"suit-Medic": {"crew": "Medic", "name": "Quarantine", "text": "A yellow hazard suit for the Medic."},
	"suit-Engineer": {"crew": "Engineer", "name": "Deep Water", "text": "A blue diving suit for the Engineer."},
	"suit-Android": {"crew": "Android", "name": "Red Eye", "text": "A black shell with a red visor for the Android."},
}

## Goals. Each is reached within one run, and its prize can turn up from the next. stat is
## counted by Rules.count(). A goal with after stays hidden until that one has been reached.
const UNLOCKS := [
	{"id": "spill", "stat": "best", "need": 60, "text": "Deal 60 damage in one hit."},
	{"id": "fuse", "stat": "chain", "need": 6, "text": "Play 6 cards in one turn."},
	{"id": "chorus", "stat": "team", "need": 6, "text": "Set off All together 6 times in one run."},
	{"id": "airline", "stat": "multi", "need": 2, "text": "Kill two threats in one turn."},
	{"id": "suppress", "stat": "close", "need": 2, "text": "Make two close calls in one run."},
	{"id": "defib", "stat": "scrape", "need": 1, "text": "Clear a room with 10 health or less."},
	{"id": "mine", "stat": "devices", "need": 3, "text": "Run three devices at once."},
	{"id": "core", "stat": "whole", "need": 1, "text": "Reach a boss with all three crew."},
	{"id": "scav", "stat": "broken", "need": 4, "text": "Break 4 attacks in one run."},
	{"id": "slowburn", "stat": "bosses", "need": 1, "text": "Beat the Matron."},
	{"id": "crowbar", "stat": "haul", "need": 4, "text": "Take 4 prizes out of one nest."},
	{"id": "held", "stat": "low", "need": 12, "text": "End 12 turns below 40 panic in one run."},

	{"id": "tracer", "after": "spill", "stat": "best", "need": 120, "text": "Deal 120 damage in one hit."},
	{"id": "auto", "after": "fuse", "stat": "chain", "need": 9, "text": "Play 9 cards in one turn."},
	{"id": "purge", "after": "airline", "stat": "multi", "need": 3, "text": "Kill three threats in one turn."},
	{"id": "cover", "after": "suppress", "stat": "close", "need": 5, "text": "Make 5 close calls in one run."},
	{"id": "triage", "after": "defib", "stat": "edge", "need": 1, "text": "Win a fight on your last breath."},
	{"id": "relay", "after": "mine", "stat": "devices", "need": 5, "text": "Run 5 devices at once."},
	{"id": "lockdown", "after": "core", "stat": "boarded", "need": 1, "text": "Reach the Crew deck with all three crew."},
	{"id": "shaped", "after": "scav", "stat": "broken", "need": 10, "text": "Break 10 attacks in one run."},
	{"id": "life", "after": "held", "stat": "low", "need": 25, "text": "End 25 turns below 40 panic in one run."},
	{"id": "button", "after": "suppress", "stat": "high", "need": 12, "text": "End 12 turns at 90 panic or more in one run."},
	{"id": "echo", "after": "fuse", "stat": "welds", "need": 3, "text": "Hold three welds at once."},
	{"id": "barbs", "after": "crowbar", "stat": "doors", "need": 2, "text": "Win two fights behind one more door in one run."},
	{"id": "mirror", "after": "slowburn", "stat": "kills", "need": 25, "text": "Kill 25 threats in one run."},
	{"id": "galley", "after": "slowburn", "stat": "bosses", "need": 2, "text": "Beat the Choir."},

	{"id": "suit-Marine", "after": "galley", "stat": "won", "need": 1, "text": "Beat the Captain."},
	{"id": "suit-Medic", "after": "suit-Marine", "stat": "won", "need": 2, "text": "Beat the Captain on Mayday or above."},
	{"id": "suit-Engineer", "after": "suit-Medic", "stat": "won", "need": 3, "text": "Beat the Captain on Last Words or above."},
	{"id": "suit-Android", "after": "suit-Marine", "stat": "unbroken", "need": 1, "text": "Beat the Captain with all three crew."},
]

## What an attack has unless it says otherwise.
const MOVE := {
	"damage": 0, "hits": 1, # damage is for each hit
	"grow": 0, # hits harder each time
	"fear": false, # your multiplier applies to its damage
	"panic": 0, "heal": 0,
	"shell": 0, # soaks up damage until its next move
	"choke": 0, # you start your next turn with less oxygen
	"charge": 0, # dealing this much while it is the next move stops it, and the threat loses its turn
	"flee": false, # it leaves, and takes its prize with it
	"hatch": false, # it turns into a Hatchling
	"lay": false, # adds an Egg, if there is space
}

## Moves repeat in order. A boss has a rule of its own, and at half health takes its second
## form: it loses a turn, calls whoever is in second.calls, and uses the second list of moves.
const _THREATS := {
	"crawler": {"name": "Crawler", "hp": 40, "moves": [
		{"name": "Claw", "damage": 7},
		{"name": "Skitter", "damage": 5, "panic": 5},
		{"name": "Pounce", "damage": 14, "charge": 18},
		{"name": "Shell up", "damage": 3, "shell": 8}]},
	"screamer": {"name": "Screamer", "hp": 34, "moves": [
		{"name": "Wail", "panic": 8},
		{"name": "Shriek", "damage": 4, "panic": 13},
		{"name": "Howl", "damage": 6, "panic": 22, "charge": 15},
		{"name": "Stifle", "panic": 4, "choke": 1}]},
	"stalker": {"name": "Stalker", "hp": 60, "moves": [
		{"name": "Hunt", "damage": 4, "fear": true},
		{"name": "Circle", "damage": 2, "fear": true, "panic": 4},
		{"name": "Lunge", "damage": 7, "fear": true, "charge": 22},
		{"name": "Rend", "damage": 2, "hits": 2, "fear": true}]},
	"bloom": {"name": "Bloom", "hp": 46, "moves": [
		{"name": "Spread", "damage": 4, "grow": 2},
		{"name": "Spores", "panic": 7, "heal": 5},
		{"name": "Burst", "damage": 10, "grow": 1, "choke": 1, "charge": 18},
		{"name": "Strangle", "damage": 3, "grow": 1, "choke": 1}]},
	# These three are each found on one deck only.
	"stowaway": {"name": "Stowaway", "hp": 48, "moves": [
		{"name": "Shut tight", "damage": 3, "shell": 10},
		{"name": "Snap", "damage": 10},
		{"name": "Swallow", "damage": 15, "choke": 1, "charge": 20}]},
	"sleeper": {"name": "Sleepwalker", "hp": 40, "moves": [
		{"name": "Murmur", "panic": 7, "heal": 4},
		{"name": "Reach", "damage": 5, "panic": 6},
		{"name": "Wake up", "damage": 7, "panic": 20, "charge": 17}]},
	"sentinel": {"name": "Sentinel", "hp": 52, "moves": [
		{"name": "Lock on", "damage": 4, "shell": 8},
		{"name": "Volley", "damage": 3, "hits": 3},
		{"name": "Beam", "damage": 16, "charge": 20},
		{"name": "Vent heat", "damage": 5, "panic": 6}]},
	"captain": {"name": "Captain", "hp": 165, "rule": "Each turn, one crew member’s cards cost 1 more", "moves": [
		{"name": "Roll call", "damage": 11, "grow": 1},
		{"name": "Stare", "damage": 3, "fear": true, "panic": 8},
		{"name": "Reel in", "damage": 8, "hits": 3, "charge": 34},
		{"name": "Close ranks", "damage": 4, "shell": 18, "panic": 5}],
		"second": {"title": "His coat opens", "calls": [], "moves": [
			{"name": "Undertow", "damage": 6, "hits": 2},
			{"name": "Drown", "damage": 7, "panic": 16, "choke": 1},
			{"name": "The deep", "damage": 24, "charge": 38},
			{"name": "Drag under", "damage": 4, "fear": true}]}},
	"matron": {"name": "Matron", "hp": 128, "rule": "Her eggs hatch after two turns", "moves": [
		{"name": "Rake", "damage": 6, "hits": 2},
		{"name": "Brood", "damage": 4, "lay": true},
		{"name": "Crush", "damage": 21, "charge": 30},
		{"name": "Harden", "damage": 4, "shell": 14}],
		"second": {"title": "Her shell splits", "calls": [], "moves": [
			{"name": "Frenzy", "damage": 5, "hits": 3},
			{"name": "Screech", "damage": 6, "panic": 15, "lay": true},
			{"name": "Gore", "damage": 26, "charge": 32}]}},
	"choir": {"name": "Choir", "hp": 122, "rule": "Each card you play makes its hits 1 stronger", "listens": true, "moves": [
		{"name": "Hum", "damage": 6, "panic": 7},
		{"name": "Discord", "damage": 4, "hits": 2},
		{"name": "Crescendo", "damage": 11, "panic": 22, "charge": 32},
		{"name": "Refrain", "damage": 4, "heal": 12, "choke": 1}],
		"second": {"title": "The voices split", "calls": ["screamer", "screamer"], "moves": [
			{"name": "Discord", "damage": 5, "hits": 2},
			{"name": "Requiem", "damage": 18, "charge": 30},
			{"name": "Hum", "damage": 6, "panic": 9}]}},
	# Kill it before it hatches. In a nest each one holds a prize.
	"egg": {"name": "Egg", "hp": 15, "moves": [
		{"name": "Hatches in 4"},
		{"name": "Hatches in 3"},
		{"name": "Hatches in 2"},
		{"name": "Hatches next", "hatch": true}]},
	"hatchling": {"name": "Hatchling", "hp": 24, "moves": [
		{"name": "Nip", "damage": 5},
		{"name": "Swarm", "damage": 3, "hits": 2, "grow": 1}]},
	# Never attacks. Caught in time, it leaves better prizes behind.
	"runner": {"name": "Runner", "hp": 26, "moves": [
		{"name": "Escapes in 3"},
		{"name": "Escapes in 2"},
		{"name": "Escapes next", "flee": true}]},
}

const ROOMS := {
	"fight": {"name": "Threats", "prize": "a new card"},
	"nest": {"name": "Nest", "prize": "whatever you can carry out"},
	"salvage": {"name": "Salvage", "prize": "weld two cards, or a relic"},
	"airlock": {"name": "Airlock", "prize": "rest"},
	"signal": {"name": "Signal", "prize": "unknown"},
	"shop": {"name": "Trader", "prize": "whatever you can afford"},
	"bridge": {"name": "Bridge", "prize": "the way out of this deck"},
}
## The ship is three decks. tough and power scale the threats' health and damage on each.
const DECKS := [
	{"name": "Cargo deck", "boss": "matron", "tough": 1.25, "power": 0.66, "packs": {"first": "early", "rest": "hold"}},
	{"name": "Crew deck", "boss": "choir", "tough": 1.8, "power": 0.69, "packs": {"first": "late", "rest": "late"}},
	{"name": "Command deck", "boss": "captain", "tough": 2.52, "power": 0.71, "packs": {"first": "late", "rest": "deep"}},
]
## One deck, from the room you enter by up to the bridge. Each row is shuffled across three
## lanes. tough and power scale the threats again by row.
const ROWS := [
	{"rooms": ["fight", "fight", "fight"], "tough": 0.85, "power": 1.0},
	{"rooms": ["salvage", "signal", "fight"], "tough": 0.95, "power": 1.0},
	{"rooms": ["fight", "nest", "fight"], "tough": 1.05, "power": 1.05},
	{"rooms": ["shop", "shop", "shop"], "tough": 1.05, "power": 1.05}, # every route passes a Trader
	{"rooms": ["fight", "fight", "nest"], "tough": 1.1, "power": 1.1},
	{"rooms": ["airlock", "signal", "shop"], "tough": 1.1, "power": 1.1},
	{"rooms": ["fight", "nest", "fight"], "tough": 1.2, "power": 1.15},
	{"rooms": ["airlock", "airlock", "airlock"], "tough": 1.2, "power": 1.15}, # every route can rest before the boss
	{"rooms": ["bridge"], "tough": 1.6, "power": 1.05},
]
const PACKS := {
	"early": [["crawler", "screamer"], ["stalker"], ["bloom", "screamer"], ["crawler", "crawler"], ["stowaway"]],
	"hold": [["stalker", "screamer"], ["stowaway", "bloom"], ["stowaway", "crawler"], ["crawler", "screamer", "crawler"]],
	"late": [["stalker", "sleeper"], ["stalker", "bloom"], ["sleeper", "crawler", "sleeper"], ["crawler", "screamer", "crawler"]],
	"deep": [["stalker", "stalker"], ["sentinel", "bloom", "screamer"], ["crawler", "sentinel", "crawler"], ["screamer", "stalker", "screamer"], ["sentinel", "sentinel"]],
}
## What some corridors do to a fight. Shown on the map before you go in, and it pays more scrap.
const HAZARDS := {
	"steam": {"name": "Steam leak", "text": "+8 panic every turn"},
	"cold": {"name": "Cold store", "text": "−12 panic every turn"},
	"thin": {"name": "Thin air", "text": "1 less oxygen a turn, but a kill gives 2"},
	"fuel": {"name": "Fuel leak", "text": "Hits of 20 or more burn the others for 6"},
	"breach": {"name": "Hull breach", "text": "From turn 4, you lose 4 health a turn"},
}
## A nest is a raid. Every egg holds a prize: break it before it hatches and the prize is
## yours. You can get out on any turn, and after the last one a Matron comes back.
const NEST := {
	"call": "Break eggs, take the prizes, get out in time",
	"turns": 5,
	"blow": 18, # what she does to you on the way out
	"eggs": [ # size is times an Egg's health
		{"holds": "relic", "size": 2.2}, {"holds": "scrap", "size": 1.5}, {"holds": "scrap", "size": 1.5},
		{"holds": "scrap", "size": 1.5}, {"holds": "heal", "size": 1.1}, {"holds": "air", "size": 0.8}],
	"relic": 4, # turns until the egg with the relic hatches
	"rest": [1, 1, 2, 2, 3], # and the others, dealt out at random
	"heal": 8, "air": 2,
}
const HOLDS := {
	"relic": "a relic, chosen from three", "scrap": "4 scrap", "heal": "8 health", "air": "2 oxygen, at once",
}
## What can be waiting behind one more door.
const BEYOND := ["stalker", "bloom", "crawler"]

## Scrap is earned by fighting, and by fighting boldly, and spent at a Trader.
const SCRAP := {
	"fight": 3, "nest": 3, "egg": 4, "bridge": 10, "door": 3, "runner": 4, "magnet": 3, "hazard": 2,
	"close": 2, "break": 1, "overkill": 1,
	"over": 10, # damage beyond a kill that counts as overkill
	"per": 5, "most": 3, "vault": 6, # savings: 1 more for each 5 you hold, up to 3, or 6 with a Strongbox
}
const PRICES := {
	"card": 6, "rare": 10, "relic": 16, "weld": 9, "upgrade": 20, "heal": 6, "remove": 6,
	"deck": 0.25, # how much more everything costs on each deck after the first
	"reroll": 2, # and 1 more each time
	"nerve": 4, # panic for each scrap you are short
	"bandage": 14, # health the Trader's bandages give
}
## Lasting changes, one of each.
const UPGRADES := {
	"tank": {"name": "Spare Tank", "text": "Every fight starts with 1 more oxygen."},
	"vest": {"name": "Hard Suit", "text": "Your health can reach 10 more, and you recover 10 now."},
	"hand": {"name": "Deep Pockets", "text": "Draw 1 more card every turn."},
	"drill": {"name": "Weak Points", "text": "Charging attacks take a quarter less damage to break."},
	"vault": {"name": "Strongbox", "text": "Savings pay up to 6 scrap after a fight, instead of 3."},
	"deal": {"name": "Old Friends", "text": "Everything a Trader sells costs a quarter less."},
}

## Higher levels hit harder and frighten more. Health moves less, so fights don't get longer.
const LEVELS := [
	{"name": "Static", "damage": 1.0, "panic": 0, "hp": 1.2, "text": "For a first run."},
	{"name": "Mayday", "damage": 1.12, "panic": 1, "hp": 1.25, "text": "They hit harder and frighten more."},
	{"name": "Last Words", "damage": 1.32, "panic": 2, "hp": 1.32, "text": "A mistake costs you someone."},
	{"name": "Nervewreck", "damage": 1.55, "panic": 4, "hp": 1.38, "text": "Nobody should come back from this."},
]

## What a rest or a signal's choice does. base is the panic every fight starts at, next the panic
## only the next one starts at, and rush is extra oxygen on each fight's first turn.
const DEED := {"heal": 0, "base": 0, "rush": 0, "next": -1, "relic": false}

const _RESTS := {
	"sleep": {"name": "Sleep", "text": "Recover 16 health.", "heal": 16},
	"settle": {"name": "Settle", "text": "Start every fight on this deck with 20 less panic.", "base": -20},
	"wire": {"name": "Stay Wired", "text": "Start every fight on this deck with 25 more panic, and 1 more oxygen on the first turn.", "base": 25, "rush": 1},
}
## Every outcome is shown before you choose. Nothing here is rolled in secret.
const _SIGNALS := {
	"voice": {"title": "It knows your name", "text": "The radio has been off for an hour. It says the {who}’s name, twice, in a voice from home.", "choices": [
		{"name": "Answer it", "text": "Your next fight starts at 85 panic.", "next": 85, "relic": true},
		{"name": "Pull the battery", "text": "Recover 8 health.", "heal": 8}]},
	"knocking": {"title": "Knocking", "text": "Something is knocking on the inside of a locked cabin. It stops when you stop walking.", "choices": [
		{"name": "Open it", "text": "Lose 9 health.", "heal": -9, "relic": true},
		{"name": "Keep walking", "text": "Your next fight starts at 20 panic.", "next": 20}]},
	"distress": {"title": "Your own distress call", "text": "It is the {who}’s voice, calling for help. The recording is dated tomorrow.", "choices": [
		{"name": "Listen to the end", "text": "Start every fight on this deck with 15 more panic.", "base": 15, "relic": true},
		{"name": "Wipe the tape", "text": "Start every fight on this deck with 10 less panic.", "base": -10}]},
	"pods": {"title": "The sleeping pods", "text": "Four pods. Three hold people who look like you. The fourth is open, and warm.", "choices": [
		{"name": "Climb in", "text": "Recover all health. Your next fight starts at 85 panic.", "heal": 99, "next": 85},
		{"name": "Strip the pod", "text": "Lose 5 health.", "heal": -5, "relic": true}]},
	"mirror": {"extra": true, "title": "The long mirror", "text": "Your reflections are half a second late. The {who}’s is early.", "choices": [
		{"name": "Break the glass", "text": "Lose 7 health.", "heal": -7, "relic": true},
		{"name": "Stare back", "text": "Your next fight starts at 85 panic. Every fight on this deck starts with 1 more oxygen.", "next": 85, "rush": 1}]},
	"galley": {"extra": true, "title": "The galley is still warm", "text": "Three plates, steaming. One of them has the {who}’s name on it.", "choices": [
		{"name": "Sit and eat", "text": "Recover 20 health. Start every fight on this deck with 10 more panic.", "heal": 20, "base": 10},
		{"name": "Search the cupboards", "text": "Your next fight starts at 80 panic.", "next": 80, "relic": true}]},
}
## The same ship for everyone, for one day.
const DAILY := {"level": 2, "room": 10, "boss": 50, "kill": 3, "close": 5, "broken": 3, "out": 100, "health": 2}

# The same tables with every gap filled in, so nothing has to ask whether a number is there.
static var CARDS := _all_cards()
static var THREATS := _all_threats()
static var RESTS := _fill_all(_RESTS, DEED)
static var SIGNALS := _fill_lists(_SIGNALS, "choices", DEED)


## Every card you can find also has a rare version, id plus "+", which shares its picture.
## So do the cards that survivors pick up.
static func _all_cards() -> Dictionary:
	var cards := _fill_all(_CARDS, CARD)
	for c: Dictionary in cards.values():
		if c.device:
			c.device = c.device.merged(DEVICE)
	for who: String in CREW: # the same card in someone else's hands, id plus "@Medic"
		for id: String in CREW[who].leaves:
			for other: String in CREW:
				if other != who and not CREW[other].immune:
					cards["%s@%s" % [id, other]] = cards[id].merged({"crew": other, "core": false, "of": who}, true)
	for id: String in cards.keys():
		if not cards[id].from and not cards[id].token:
			cards[id + "+"] = _rare(cards[id])
	return cards


## The usual card's id, whoever holds it and however rare it is.
static func plain(id: String) -> String:
	return id.trim_suffix("+").get_slice("@", 0)


static func _all_threats() -> Dictionary:
	var full := _fill_lists(_THREATS, "moves", MOVE)
	for id: String in full:
		full[id] = full[id].merged({"rule": "", "listens": false, "second": {}})
	var bosses := full.keys().filter(func(id: String) -> bool: return full[id].second != {})
	var seconds := {}
	for id: String in bosses:
		seconds[id] = full[id].second
	seconds = _fill_lists(seconds, "moves", MOVE)
	for id: String in bosses:
		full[id].second = seconds[id]
	return full


## Stronger in what the card already does.
static func _rare(c: Dictionary) -> Dictionary:
	var r := c.duplicate(true)
	r.rare = true
	r.core = false
	r.damage = ceili(c.damage * 1.5)
	r.block = ceili(c.block * 1.5)
	r.heal += 4 if c.heal else 0
	r.draw += 1 if c.draw else 0
	r.mark = ceili(c.mark * 1.5)
	r.air += 1 if c.air else 0
	r.debt -= 1 if c.debt < 0 else 0
	if c.panic < 0 and not c.block:
		r.panic = roundi(c.panic * 1.3)
	if c.device:
		r.device.damage += 2 if c.device.damage else 0
		r.device.block += 2 if c.device.block else 0
		r.device.panic -= 5 if c.device.panic else 0
	if c.stun or (c.device and c.device.air): # nothing to raise, so it is cheaper
		r.cost -= 1
	return r


static func _fill_all(table: Dictionary, gaps: Dictionary) -> Dictionary:
	var full := {}
	for id: String in table:
		full[id] = table[id].merged(gaps)
	return full


static func _fill_lists(table: Dictionary, key: String, gaps: Dictionary) -> Dictionary:
	var full := {}
	for id: String in table:
		full[id] = table[id].merged({key: table[id][key].map(func(x: Dictionary) -> Dictionary: return x.merged(gaps))}, true)
	return full
