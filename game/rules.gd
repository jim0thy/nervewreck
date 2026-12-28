class_name Rules
## The rules of one deck of the ship, ported from prototypes/ship-deck/engine.js.
## The numbers are in data.json, which tools/pull_web.js copies from there.
## Nothing in here draws or plays a sound.
##
## No function changes the run it is given. enter() and take() return a new one, and
## play() and end_turn() return a list of steps:
##   { text, kind, state, by, hit, move, fired }
## The last step holds the new state. by is the threat that acted, or -1. hit is what
## a blow is made of, move is a threat's attack, and fired lists relics that did something.

static var DATA: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string("res://data.json")))
static var RULES: Dictionary = DATA.RULES
static var CREW: Dictionary = DATA.CREW
static var CARDS: Dictionary = DATA.CARDS
static var RELICS: Dictionary = DATA.RELICS
static var UNLOCKS: Array = DATA.UNLOCKS
static var THREATS: Dictionary = DATA.THREATS
static var ROOMS: Dictionary = DATA.ROOMS
static var LEVELS: Array = DATA.LEVELS
static var RESTS: Dictionary = DATA.RESTS
static var SIGNALS: Dictionary = DATA.SIGNALS

static var _fired: Array = [] # relics that did something since the last step


## JSON has no whole numbers, so this turns 3.0 back into 3.
static func _whole(v: Variant) -> Variant:
	if v is Dictionary:
		for k: String in v:
			v[k] = _whole(v[k])
	elif v is Array:
		for i: int in v.size():
			v[i] = _whole(v[i])
	elif v is float and v == floorf(v):
		return int(v)
	return v


# Reading a run

static func has(s: Dictionary, relic: String) -> bool:
	return relic in s.relics


static func immune(who: String) -> bool:
	return CREW[who].has("immune")


static func humans(s: Dictionary) -> Array:
	return s.crew.filter(func(c: String) -> bool: return not immune(c))


static func limit(s: Dictionary) -> int:
	return 130 if has(s, "redline") else RULES.limit


## The multiplier from panic alone, which also sets the mood of the room.
static func curve(panic: int) -> int:
	for step: Array in RULES.curve:
		if panic >= step[0]:
			return step[1]
	return 1


static func mult_at(s: Dictionary, panic: int) -> int:
	return (4 if has(s, "ice") and panic < RULES.calm else curve(panic)) + (s.stats.breaks.size() if has(s, "tags") else 0)


static func mult(s: Dictionary) -> int:
	return mult_at(s, s.panic)


static func living(s: Dictionary) -> Array:
	return s.threats.filter(func(t: Dictionary) -> bool: return t.hp > 0)


## A threat's attack, ahead turns from now. Missing numbers are 0.
static func move(t: Dictionary, ahead := 0) -> Dictionary:
	var all: Array = THREATS[t.id].moves
	var step: int = t.step + ahead
	var m: Dictionary = all[step % all.size()]
	return {
		"name": m.name, "fear": m.has("fear"), "grow": m.get("grow", 0), "hits": m.get("hits", 1), "choke": m.get("choke", 0),
		"damage": roundi(m.damage * t.power) + m.get("grow", 0) * step if m.has("damage") else 0, # for each hit
		"shell": roundi(m.get("shell", 0) * t.power),
		"heal": roundi(m.get("heal", 0) * t.power),
		"panic": m.panic + t.fright if m.has("panic") else 0,
	}


static func room(s: Dictionary) -> Dictionary:
	return s.map[s.at[0]][s.at[1]]


## The rooms you can go to next, as [row, lane].
static func exits(s: Dictionary) -> Array:
	if s.at.is_empty():
		return range(s.map[0].size()).map(func(lane: int) -> Array: return [0, lane])
	return room(s).to.map(func(lane: int) -> Array: return [s.at[0] + 1, lane])


static func can_play(s: Dictionary, i: int) -> bool:
	return s.status == "play" and i >= 0 and i < s.hand.size() and CARDS[s.hand[i]].cost <= s.oxygen


## What a card is worth right now: panic lands first, then the multiplier applies.
static func worth(s: Dictionary, id: String) -> Dictionary:
	var c: Dictionary = CARDS[id]
	var panic: int = maxi(0, c.get("setPanic", s.panic + c.get("panic", 0)))
	var calm := 2 if c.has("calm") and panic < RULES.calm else 1
	var plain := c.has("ignore") or c.has("flat") or c.has("calm")
	return {
		"panic": panic, "breaks": not immune(c.crew) and panic >= limit(s),
		"damage": c.get("damage", 0) * calm * (1 if plain else mult_at(s, panic)),
		"block": c.get("block", 0) * calm + (3 if c.has("block") and has(s, "skin") and panic >= 65 else 0),
	}


## What one device does if it acts at this much panic.
static func device_worth(s: Dictionary, id: String, panic: int) -> Dictionary:
	var d: Dictionary = CARDS[id].device
	var calm := 2 if d.has("calm") and panic < RULES.calm else 1
	return {
		"damage": d.get("damage", 0) * calm * (mult_at(s, panic) if d.has("hot") else 1),
		"block": d.get("block", 0), "panic": d.get("panic", 0), "all": d.has("all"),
	}


## Whether an unlock's goal has been met in this run.
static func earned(s: Dictionary, id: String) -> bool:
	match id:
		"spill": return s.stats.best >= 60
		"fuse": return s.stats.chain >= 6
		"chorus": return s.stats.team >= 6
		"airline": return s.stats.multi >= 2
		"suppress": return s.stats.close >= 2
		"defib": return s.status == "cleared" and s.health <= 10 + RULES.healAfterFight
		"mine": return s.devices.size() >= 3
		"core": return not s.at.is_empty() and s.at[0] == s.map.size() - 1 and s.crew.size() == RULES.crewSize
	return false


# The run

static func new_run(rng_seed: int, crew: Array, level := 1, extra: Array = []) -> Dictionary:
	var s := {
		"level": level, "extra": extra.duplicate(), "seed": rng_seed & 0xFFFFFFFF, "crew": crew.duplicate(), "started": crew.duplicate(),
		"cards": CARDS.keys().filter(func(id: String) -> bool: return CARDS[id].has("core") and CARDS[id].crew in crew),
		"relics": [], "health": RULES.health, "base": RULES.startPanic, "rush": 0, "next": -1, "at": [], "path": [], "status": "map",
		"threats": [], "hand": [], "deck": [], "discard": [], "played": [], "devices": [], "spent": [], "panic": RULES.startPanic,
		"oxygen": 0, "block": 0, "debt": 0, "bonus": 0, "winded": false, "called": false, "ending": false, "teamed": false,
		"target": 0, "turn": 0, "turns": 0, "fights": 0, "chain": 0, "acted": [], "felled": 0,
		"stats": {"peak": 0, "best": 0, "bestName": "", "turnsHigh": 0, "turnsLow": 0, "breaks": [], "multi": 0, "team": 0, "chain": 0, "close": 0},
	}
	s.edge = humans(s)[0]
	s.map = _build_map(s)
	return s


static func enter(prev: Dictionary, lane: int) -> Dictionary:
	var s := prev.duplicate(true)
	s.at = [0 if s.at.is_empty() else s.at[0] + 1, lane]
	s.path.append(lane)
	if room(s).has("threats"):
		_start_fight(s)
	else:
		s.merge({"status": room(s).type, "hand": [], "devices": [], "block": 0}, true)
	return s


## The choices waiting in this room. The same state always gives the same choices.
static func offers(prev: Dictionary) -> Array:
	var s := prev.duplicate(true)
	var known := func(list: Dictionary, id: String) -> bool: return not list[id].has("extra") or id in s.extra
	var relics := _shuffle(s, RELICS.keys().filter(func(id: String) -> bool: return not has(s, id) and known.call(RELICS, id))) \
		.map(func(id: String) -> Dictionary: return {"kind": "relic", "id": id})
	match room(s).type:
		"nest":
			return relics.slice(0, 3)
		"fight":
			var pool := CARDS.keys().filter(func(id: String) -> bool:
				var c: Dictionary = CARDS[id]
				return not (c.has("from") or c.has("token") or c.has("rare")) and known.call(CARDS, id) and c.crew in s.crew)
			var have := func(id: String) -> bool: return id in s.cards or id + "+" in s.cards
			# Cards you don't have yet come up first.
			var order := _shuffle(s, pool.filter(func(id: String) -> bool: return not have.call(id)))
			order += _shuffle(s, pool.filter(have))
			var picks := order.slice(0, 2) + _shuffle(s, order.slice(2)).slice(0, 1)
			var list := picks.map(func(id: String) -> Dictionary: return {"kind": "card", "id": id + "+" if _random(s) < RULES.rare else id})
			return list + [{"kind": "patch"}]
		"salvage":
			var welds := _shuffle(s, CARDS.keys().filter(func(id: String) -> bool:
				return CARDS[id].has("from") and CARDS[id].from.all(func(part: String) -> bool: return part in s.cards))) \
				.map(func(id: String) -> Dictionary: return {"kind": "weld", "id": id})
			return (welds.slice(0, 2) + relics).slice(0, 3)
		"airlock":
			return RESTS.keys().map(func(id: String) -> Dictionary: return {"kind": "rest", "id": id})
		"signal":
			var choices: Array = SIGNALS[room(s).signal].choices
			return range(choices.size()).map(func(i: int) -> Dictionary:
				var o := {"kind": "choice", "id": i}
				if choices[i].has("relic") and relics:
					o.relic = relics[0].id
				return o)
	return []


## Takes one offer, or nothing if it is empty, and goes back to the map.
static func take(prev: Dictionary, offer: Dictionary) -> Dictionary:
	var s := prev.duplicate(true)
	var does := {}
	match offer.get("kind", ""):
		"relic": s.relics.append(offer.id)
		"card": s.cards.append(offer.id)
		"patch": _heal(s, RULES.patch)
		"weld":
			for part: String in CARDS[offer.id].from:
				s.cards.erase(part)
			s.cards.append(offer.id)
		"rest": does = RESTS[offer.id]
		"choice": does = SIGNALS[room(s).signal].choices[offer.id]
	if does.has("heal"):
		s.health = clampi(s.health + does.heal, 1, RULES.health)
	if does.has("base"):
		s.base = clampi(s.base + does.base, 0, 95)
	s.rush += does.get("rush", 0)
	s.next = does.get("next", s.next)
	if offer.has("relic"):
		s.relics.append(offer.relic)
	s.status = "map"
	s.threats = []
	return s


# The fight

static func play(prev: Dictionary, i: int) -> Array:
	var s := prev.duplicate(true)
	var steps := []
	_fired = []
	if not can_play(s, i):
		return steps
	var id: String = s.hand.pop_at(i)
	var c: Dictionary = CARDS[id]
	var w := worth(s, id)
	var before: int = s.panic
	s.oxygen -= c.cost
	if not immune(c.crew):
		s.edge = c.crew # the Android never takes the strain
	if _set_panic(s, w.panic, steps):
		return steps # the card is lost with its owner
	if has(s, "wind") and not s.winded and before < 90 and s.panic >= 90:
		s.winded = true
		s.oxygen += 1
		_fire("wind", "+1 oxygen")
	if has(s, "redline") and s.panic >= RULES.limit:
		_fire("redline", "Holding")
	if has(s, "skin") and c.has("block") and s.panic >= 65:
		_fire("skin", "+3 block")
	s.debt += c.get("debt", 0)
	# A card that has been played can't come back this turn.
	if c.has("device"):
		s.devices.append(id)
	(s.spent if c.has("device") or c.has("once") else s.played).append(id)
	var said: String = c.name + (" is running." if c.has("device") else ".")
	var hit := {}
	if c.has("damage"):
		var alive := living(s).size()
		var targets: Array = living(s) if c.has("all") else [s.threats[s.target]]
		if has(s, "ice") and s.panic < RULES.calm and w.damage > c.damage:
			_fire("ice", "×4")
		var over: int = 0 if c.has("all") else w.damage - targets[0].hp - targets[0].shell
		for t: Dictionary in targets:
			_hit(s, t, w.damage, c.name)
		while has(s, "spill") and over > 0 and living(s):
			var next: Dictionary = living(s)[0]
			var had: int = next.hp + next.shell
			_fire("spill", "%d more" % over)
			_hit(s, next, over, "Spillover")
			over -= had
		_settle(s, alive)
		said = "%s hits for %d%s." % [c.name, w.damage, " each" if c.has("all") else ""]
		# The parts of the hit, so the screen can count it up.
		hit = {"base": c.damage, "times": w.damage / c.damage, "damage": w.damage, "at": -1 if c.has("all") else prev.target}
	s.block += w.block
	if c.has("heal"):
		_heal(s, c.heal)
	if c.has("fire") and s.status == "play":
		_run_devices(s)
	_draw(s, c.get("draw", 0))
	s.chain += 1
	s.stats.chain = maxi(s.stats.chain, s.chain)
	if not c.crew in s.acted:
		s.acted.append(c.crew)
	_log(steps, s, said, "hit" if c.has("damage") else "card", {"hit": hit})
	if has(s, "fuse") and s.status == "play" and s.chain % 3 == 0:
		var alive := living(s).size()
		for t: Dictionary in living(s):
			_hit(s, t, 4, "Short Fuse")
		_settle(s, alive)
		_fire("fuse", "4 damage each")
		_log(steps, s, "Short Fuse hits for 4 each.", "relic", {"hit": {"base": 4, "times": 1, "damage": 4, "at": -1}})
	# Once a turn, if nobody has been lost and all three crew have acted.
	if s.status == "play" and not s.teamed and s.crew.size() == RULES.crewSize and s.crew.all(func(who: String) -> bool: return who in s.acted):
		_finisher(s, steps, 1.0)
		if has(s, "chorus") and s.status == "play":
			_fire("chorus", "Once more")
			_finisher(s, steps, 0.4)
	return steps


static func end_turn(prev: Dictionary) -> Array:
	var s := prev.duplicate(true)
	var steps := []
	_fired = []
	if s.status != "play":
		return steps
	s.ending = true
	if s.panic >= 90:
		s.stats.turnsHigh += 1
	# Once a fight, ending a turn at 90 or more and getting through it unbroken gives one extra oxygen.
	var close: bool = s.panic >= 90 and not s.called
	var broken: int = s.stats.breaks.size()
	if s.panic < RULES.calm:
		s.stats.turnsLow += 1
		if has(s, "quiet"):
			s.bonus += 1
			_fire("quiet", "+1 oxygen next turn")
	s.discard.append_array(s.hand)
	s.discard.append_array(s.played)
	s.hand = []
	s.played = []
	if s.devices:
		_run_devices(s)
		_log(steps, s, "Your devices act.", "device")
		if s.status != "play":
			return steps
	for t: Dictionary in living(s):
		if t.hp <= 0:
			continue # Dog Tags can kill between moves
		var m := move(t)
		var by: int = s.threats.find_custom(func(x: Dictionary) -> bool: return is_same(x, t))
		var who: String = THREATS[t.id].name
		t.step += 1
		t.shell = m.shell
		t.hp = mini(t.max, t.hp + m.heal)
		s.debt += m.choke
		# Damage lands before the same move's panic, so the shown number holds.
		if m.damage:
			var raw: int = m.damage * m.hits * (mult(s) if m.fear else 1)
			var soaked := mini(s.block, raw)
			s.block -= soaked
			s.health = maxi(0, s.health - (raw - soaked))
			if s.health <= 0:
				s.status = "lost"
			_log(steps, s, "%s: %s, %d damage%s." % [who, m.name, raw - soaked, " (%d blocked)" % soaked if soaked else ""], "hurt", {"by": by, "move": m})
			if s.status != "play":
				return steps
		if m.panic:
			if not _set_panic(s, s.panic + m.panic, steps):
				_log(steps, s, "%s: %s, +%d panic." % [who, m.name, m.panic], "fear", {"by": by, "move": m})
			if s.status != "play":
				return steps
	if close and s.stats.breaks.size() == broken:
		s.called = true
		s.bonus += 1
		s.stats.close += 1
		_log(steps, s, "Close call. One extra oxygen.", "close")
	_start_turn(s)
	_log(steps, s, "Your turn.", "turn")
	return steps


## What ending the turn now would do, with nothing hidden revealed.
static func forecast(s: Dictionary) -> Dictionary:
	var steps := end_turn(s)
	var end: Dictionary = steps[-1].state
	var over: bool = end.status == "cleared" or end.status == "won"
	return {
		"damage": 0 if over else s.health - end.health, "panic": end.panic, "dead": end.health <= 0, "clears": over,
		"breaks": end.stats.breaks.slice(s.stats.breaks.size()),
		"close": steps.any(func(x: Dictionary) -> bool: return x.kind == "close"),
	}


# Parts of the above. These change the state they are given.

static func _log(steps: Array, s: Dictionary, text: String, kind: String, more := {}) -> void:
	var step := {"text": text, "kind": kind, "state": s.duplicate(true), "by": -1, "hit": {}, "move": {}, "fired": _fired}
	step.merge(more, true)
	steps.append(step)
	_fired = []


static func _fire(id: String, text: String) -> void:
	_fired.append({"id": id, "text": text})


static func _heal(s: Dictionary, n: int) -> void:
	s.health = mini(RULES.health, s.health + n)


static func _hit(s: Dictionary, t: Dictionary, amount: int, by: String) -> void:
	var soaked := mini(t.shell, amount)
	t.shell -= soaked
	t.hp = maxi(0, t.hp - amount + soaked)
	if amount > s.stats.best:
		s.stats.best = amount
		s.stats.bestName = by


## Runs after anything that can kill. alive is how many threats there were before it.
static func _settle(s: Dictionary, alive: int) -> void:
	var kills := alive - living(s).size()
	s.felled += kills
	s.stats.multi = maxi(s.stats.multi, s.felled)
	# Every kill gives back 1 oxygen, next turn if this one is over.
	s["bonus" if s.ending else "oxygen"] += kills
	if kills and has(s, "airline") and not s.ending:
		_draw(s, kills)
		_fire("airline", "Draw %d" % kills)
	if kills and has(s, "exhale"):
		_fire("exhale", "−%d panic" % (20 * kills))
		s.panic = maxi(0, s.panic - 20 * kills)
		_heal(s, 3 * kills)
	if s.threats[s.target].hp <= 0:
		s.target = maxi(0, s.threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0))
	if living(s).is_empty() and s.status == "play":
		s.status = "won" if room(s).type == "bridge" else "cleared"
		_heal(s, RULES.healAfterFight)


## Returns true if someone broke.
static func _set_panic(s: Dictionary, value: int, steps: Array) -> bool:
	if value < limit(s):
		s.panic = maxi(0, value)
		s.stats.peak = maxi(s.stats.peak, s.panic)
		return false
	var who: String = s.edge
	s.crew.erase(who)
	for pile: String in ["hand", "deck", "discard", "played", "cards", "devices", "spent"]:
		s[pile] = s[pile].filter(func(id: String) -> bool: return CARDS[id].crew != who)
	s.panic = RULES.breakReset
	s.stats.peak = limit(s)
	s.stats.breaks.append(who)
	s.edge = "" if humans(s).is_empty() else humans(s)[0]
	if s.edge == "":
		s.status = "lost"
	elif has(s, "tags"):
		var alive := living(s).size()
		_fire("tags", "35 damage each")
		for t: Dictionary in living(s):
			_hit(s, t, 35, "Dog Tags")
		_settle(s, alive)
	_log(steps, s, "The %s breaks. Their cards are gone." % who, "break")
	return true


static func _run_devices(s: Dictionary) -> void:
	var alive := living(s).size()
	var panic := 0
	for id: String in s.devices:
		var w := device_worth(s, id, s.panic)
		s.block += w.block
		panic += w.panic
		if not w.damage:
			continue
		var targets := living(s)
		if not w.all:
			targets = [s.threats[s.target]] if s.threats[s.target].hp > 0 else targets.slice(0, 1)
		for t: Dictionary in targets:
			_hit(s, t, w.damage, CARDS[id].name)
	s.panic = maxi(0, s.panic + panic)
	_settle(s, alive)


static func _finisher(s: Dictionary, steps: Array, part: float) -> void:
	var damage := ceili(RULES.team * s.chain * part)
	var alive := living(s).size()
	s.teamed = true
	s.stats.team += 1
	for t: Dictionary in living(s):
		_hit(s, t, damage, "All together")
	_settle(s, alive)
	var whole := part == 1.0
	_log(steps, s, "All together hits for %d each." % damage, "team",
		{"hit": {"base": RULES.team if whole else damage, "times": s.chain if whole else 1, "damage": damage, "at": -1}})


static func _start_fight(s: Dictionary) -> void:
	var here := room(s)
	var row: int = s.at[0]
	var level: Dictionary = LEVELS[s.level - 1]
	s.fights += 1
	s.threats = []
	for i: int in here.threats.size():
		var id: String = here.threats[i]
		var hp := roundi(THREATS[id].hp * (DATA.TOUGH[row] * level.hp))
		# Two of a kind start on different moves; a Bloom always starts small.
		s.threats.append({"id": id, "hp": hp, "max": hp, "shell": 0, "power": DATA.POWER[row] * level.damage, "fright": level.panic,
			"step": 1 if id != "bloom" and here.threats.find(id) < i else 0})
	s.deck = _shuffle(s, s.cards.duplicate())
	s.merge({"hand": [], "discard": [], "played": [], "spent": [], "devices": ["drone"] if has(s, "battery") else [],
		"turn": 0, "target": 0, "debt": 0, "bonus": s.rush, "called": false, "status": "play"}, true)
	s.panic = clampi(s.next if s.next >= 0 else s.base, 0, 95)
	s.next = -1
	if not s.edge in humans(s):
		s.edge = humans(s)[0]
	_start_turn(s)


static func _start_turn(s: Dictionary) -> void:
	s.turn += 1
	s.turns += 1
	s.oxygen = RULES.oxygen - s.debt + s.bonus
	s.merge({"debt": 0, "bonus": 0, "block": 0, "winded": false, "ending": false, "chain": 0, "acted": [], "teamed": false, "felled": 0}, true)
	_draw(s, RULES.hand)


static func _build_map(s: Dictionary) -> Array:
	var signals := _shuffle(s, SIGNALS.keys())
	var packs := {}
	for k: String in DATA.PACKS:
		packs[k] = _shuffle(s, DATA.PACKS[k].duplicate())
	var deal := func(k: String) -> Array:
		var p: Array = packs[k].pop_front()
		packs[k].append(p)
		return p.duplicate()
	var plan: Array = DATA.DECK_PLAN
	var map := []
	for row: int in plan.size():
		var types := _shuffle(s, plan[row].duplicate())
		var rooms := []
		for lane: int in types.size():
			var here := {"type": types[lane], "to": []}
			match types[lane]:
				"fight": here.threats = deal.call("early" if row < 2 else "late")
				"nest": here.threats = deal.call("nest")
				"bridge": here.threats = ["captain"]
				"signal": here.signal = signals.pop_front()
			if row + 1 < plan.size():
				if plan[row + 1].size() == 1:
					here.to = [0]
				else:
					here.to = [1, 0 if _random(s) < 0.5 else 2] if lane == 1 else [lane, 1]
					here.to.sort()
			rooms.append(here)
		map.append(rooms)
	return map


static func _draw(s: Dictionary, n: int) -> void:
	for _i in n:
		if s.deck.is_empty():
			s.deck = _shuffle(s, s.discard)
			s.discard = []
		if s.deck.is_empty():
			return
		s.hand.append(s.deck.pop_back())


static func _shuffle(s: Dictionary, a: Array) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := int(_random(s) * (i + 1))
		var held: Variant = a[i]
		a[i] = a[j]
		a[j] = held
	return a


## The same 32-bit generator as the web version, so a seed deals the same run in both.
static func _random(s: Dictionary) -> float:
	s.seed = (s.seed + 0x6D2B79F5) & 0xFFFFFFFF
	var t: int = _imul(s.seed ^ (s.seed >> 15), 1 | s.seed)
	t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
	return (t ^ (t >> 14)) / 4294967296.0


static func _imul(a: int, b: int) -> int:
	return (a * b) & 0xFFFFFFFF
