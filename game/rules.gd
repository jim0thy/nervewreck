class_name Rules
## The rules and numbers of one fight, ported from prototypes/panic-fight/engine.js
## without relics, welds or rooms. Nothing in here draws or plays a sound.
##
## play() and end_turn() never change the state they are given. They return a list
## of steps, each { text, kind, state, by }. The last step holds the new state, and
## by is the index of the threat that acted, or -1.

const HAND := 5
const OXYGEN := 3
const HEALTH := 40
const START_PANIC := 40
const BREAK_RESET := 50
const LIMIT := 100
## [panic at or above, multiplier]. No x4: the step at 90 is meant to be a cliff.
const CURVE := [[90, 5], [65, 3], [40, 2], [0, 1]]

## Panic applies first, then damage uses the new multiplier.
const CARDS := {
	"burst": {"crew": "Marine", "name": "Burst Fire", "cost": 1, "damage": 5, "panic": 8},
	"shotgun": {"crew": "Marine", "name": "Shotgun", "cost": 2, "damage": 9, "panic": 14},
	"flare": {"crew": "Marine", "name": "Flare", "cost": 1, "damage": 2, "all": true, "panic": 10},
	"butt": {"crew": "Marine", "name": "Rifle Butt", "cost": 0, "damage": 1, "panic": 4},
	"breach": {"crew": "Marine", "name": "Breach Charge", "cost": 3, "damage": 14, "panic": 20},
	"brace": {"crew": "Marine", "name": "Brace", "cost": 1, "block": 9, "panic": 5},
	"sedate": {"crew": "Medic", "name": "Sedative", "cost": 1, "panic": -30},
	"adren": {"crew": "Medic", "name": "Adrenaline", "cost": 0, "panic": 12, "draw": 2},
	"dress": {"crew": "Medic", "name": "Field Dressing", "cost": 1, "heal": 6},
	"breath": {"crew": "Medic", "name": "Slow Breath", "cost": 1, "panic": -12, "block": 6},
	"rivet": {"crew": "Medic", "name": "Rivet Gun", "cost": 1, "damage": 3},
	"pulse": {"crew": "Medic", "name": "Pulse Check", "cost": 1, "set_panic": 85, "draw": 1},
}

## Moves repeat in order. fear means your multiplier applies to the damage.
const THREATS := {
	"screamer": {"name": "Screamer", "hp": 34, "moves": [{"name": "Wail", "panic": 6}, {"name": "Shriek", "damage": 3, "panic": 12}]},
	"stalker": {"name": "Stalker", "hp": 60, "moves": [{"name": "Hunt", "damage": 4, "fear": true}, {"name": "Circle", "damage": 2, "fear": true, "panic": 4}]},
}
const FIGHT := ["stalker", "screamer"]


static func mult(panic: int) -> int:
	for step: Array in CURVE:
		if panic >= step[0]:
			return step[1]
	return 1


static func living(s: Dictionary) -> Array:
	return s.threats.filter(func(t: Dictionary) -> bool: return t.hp > 0)


static func next_move(t: Dictionary) -> Dictionary:
	var moves: Array = THREATS[t.id].moves
	return moves[t.step % moves.size()]


static func new_fight(rng_seed: int) -> Dictionary:
	var s := {
		"seed": rng_seed & 0xFFFFFFFF, "turn": 0, "health": HEALTH, "block": 0, "oxygen": 0,
		"panic": START_PANIC, "status": "play", "crew": ["Marine", "Medic"], "edge": "Marine",
		"target": 0, "threats": [], "deck": CARDS.keys(), "hand": [], "discard": [],
		"peak": 0, "best": 0, "best_name": "", "turns_high": 0, "breaks": [],
	}
	for id: String in FIGHT:
		s.threats.append({"id": id, "hp": THREATS[id].hp, "max": THREATS[id].hp, "step": 0})
	_shuffle(s, s.deck)
	_start_turn(s)
	return s


static func can_play(s: Dictionary, i: int) -> bool:
	return s.status == "play" and i >= 0 and i < s.hand.size() and CARDS[s.hand[i]].cost <= s.oxygen


## What a card is worth right now: panic lands first, then the multiplier applies.
static func worth(s: Dictionary, id: String) -> Dictionary:
	var c: Dictionary = CARDS[id]
	var panic: int = maxi(0, c.get("set_panic", s.panic + c.get("panic", 0)))
	return {"panic": panic, "breaks": panic >= LIMIT, "damage": c.get("damage", 0) * mult(panic)}


static func play(prev: Dictionary, i: int) -> Array:
	var s := prev.duplicate(true)
	var steps := []
	if not can_play(s, i):
		return steps
	var id: String = s.hand.pop_at(i)
	var c: Dictionary = CARDS[id]
	var w := worth(s, id)
	s.oxygen -= c.cost
	s.edge = c.crew
	if _set_panic(s, w.panic, steps):
		return steps # the card is lost with its owner
	s.discard.append(id)
	var said: String = c.name + "."
	if c.has("damage"):
		for t: Dictionary in (living(s) if c.has("all") else [s.threats[s.target]]):
			t.hp = maxi(0, t.hp - w.damage)
		if w.damage > s.best:
			s.best = w.damage
			s.best_name = c.name
		said = "%s hits for %d%s." % [c.name, w.damage, " each" if c.has("all") else ""]
	s.block += c.get("block", 0)
	s.health = mini(HEALTH, s.health + c.get("heal", 0))
	_draw(s, c.get("draw", 0))
	if s.threats[s.target].hp <= 0:
		s.target = maxi(0, s.threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0))
	if living(s).is_empty():
		s.status = "won"
	_log(steps, s, said, "hit" if c.has("damage") else "card")
	return steps


static func end_turn(prev: Dictionary) -> Array:
	var s := prev.duplicate(true)
	var steps := []
	if s.status != "play":
		return steps
	if s.panic >= 90:
		s.turns_high += 1
	s.discard.append_array(s.hand)
	s.hand = []
	for by: int in s.threats.size():
		var t: Dictionary = s.threats[by]
		if t.hp <= 0:
			continue
		var m := next_move(t)
		var who: String = THREATS[t.id].name
		t.step += 1
		# Damage lands before the same move's panic, so the shown number holds.
		if m.has("damage"):
			var raw: int = m.damage * (mult(s.panic) if m.has("fear") else 1)
			var soaked := mini(s.block, raw)
			s.block -= soaked
			s.health = maxi(0, s.health - (raw - soaked))
			if s.health <= 0:
				s.status = "lost"
			_log(steps, s, "%s: %s, %d damage%s." % [who, m.name, raw - soaked, " (%d blocked)" % soaked if soaked else ""], "hurt", by)
			if s.status == "lost":
				return steps
		if m.has("panic"):
			if not _set_panic(s, s.panic + m.panic, steps):
				_log(steps, s, "%s: %s, +%d panic." % [who, m.name, m.panic], "fear", by)
			if s.status == "lost":
				return steps
	_start_turn(s)
	_log(steps, s, "Your turn.", "turn")
	return steps


## What ending the turn now would do, with nothing hidden revealed.
static func forecast(s: Dictionary) -> Dictionary:
	var end: Dictionary = end_turn(s)[-1].state
	return {"damage": s.health - end.health, "panic": end.panic, "dead": end.health <= 0, "breaks": end.breaks.slice(s.breaks.size())}


static func _log(steps: Array, s: Dictionary, text: String, kind: String, by := -1) -> void:
	steps.append({"text": text, "kind": kind, "state": s.duplicate(true), "by": by})


## Returns true if someone broke.
static func _set_panic(s: Dictionary, value: int, steps: Array) -> bool:
	if value < LIMIT:
		s.panic = maxi(0, value)
		s.peak = maxi(s.peak, s.panic)
		return false
	var who: String = s.edge
	s.crew.erase(who)
	for pile: String in ["hand", "deck", "discard"]:
		s[pile] = s[pile].filter(func(id: String) -> bool: return CARDS[id].crew != who)
	s.panic = BREAK_RESET
	s.peak = LIMIT
	s.breaks.append(who)
	s.edge = "" if s.crew.is_empty() else s.crew[0]
	if s.crew.is_empty():
		s.status = "lost"
	_log(steps, s, "%s breaks. Their cards are gone." % who, "break")
	return true


static func _start_turn(s: Dictionary) -> void:
	s.turn += 1
	s.oxygen = OXYGEN
	s.block = 0
	_draw(s, HAND)


static func _draw(s: Dictionary, n: int) -> void:
	for _i in n:
		if s.deck.is_empty():
			s.deck = s.discard
			s.discard = []
			_shuffle(s, s.deck)
		if s.deck.is_empty():
			return
		s.hand.append(s.deck.pop_back())


static func _shuffle(s: Dictionary, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := int(_random(s) * (i + 1))
		var held: Variant = a[i]
		a[i] = a[j]
		a[j] = held


## The same 32-bit generator as the web prototype, so a seed deals the same fight in both.
static func _random(s: Dictionary) -> float:
	s.seed = (s.seed + 0x6D2B79F5) & 0xFFFFFFFF
	var t: int = _imul(s.seed ^ (s.seed >> 15), 1 | s.seed)
	t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
	return (t ^ (t >> 14)) / 4294967296.0


static func _imul(a: int, b: int) -> int:
	return (a * b) & 0xFFFFFFFF
