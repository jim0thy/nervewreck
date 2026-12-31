class_name Rules
## The rules of a run: what can be read from it, and moving from room to room. Turn plays
## the fights. Nothing in here draws or plays a sound.
##
## A run is one dictionary, so it can be saved as it is. No function changes the run it is
## given: enter() and take() return a new one, and play() and end_turn() return a list of
## steps, each holding the run as it was at that moment.

const LISTS := ["crew", "cards", "relics", "path", "hand", "deck", "discard", "played", "devices", "spent", "acted", "upgrades", "haul"]


## A copy that can be changed freely. The map never changes, so all copies share it.
static func copy(s: Dictionary) -> Dictionary:
	var c := s.duplicate()
	for key: String in LISTS:
		c[key] = s[key].duplicate()
	c.threats = s.threats.map(func(t: Dictionary) -> Dictionary: return t.duplicate())
	c.stats = s.stats.duplicate(true)
	c.pot = s.pot.duplicate()
	c.shop = s.shop.duplicate(true)
	return c


# Reading a run

static func has(s: Dictionary, relic: String) -> bool:
	return relic in s.relics


static func humans(s: Dictionary) -> Array:
	return s.crew.filter(func(who: String) -> bool: return not Data.CREW[who].immune)


static func limit(s: Dictionary) -> int:
	return 130 if has(s, "redline") else Data.RULES.limit


## The multiplier from panic alone, which also sets the mood of the room.
static func curve(panic: int) -> int:
	for step: Array in Data.RULES.curve:
		if panic >= step[0]:
			return step[1]
	return 1


static func mult_at(s: Dictionary, panic: int) -> int:
	return (4 if panic < Data.RULES.calm and has(s, "ice") else curve(panic)) + (s.stats.breaks.size() if has(s, "tags") else 0)


static func mult(s: Dictionary) -> int:
	return mult_at(s, s.panic)


static func living(s: Dictionary) -> Array:
	return s.threats.filter(func(t: Dictionary) -> bool: return t.hp > 0)


static func moves(t: Dictionary) -> Array:
	return Data.THREATS[t.id].second.moves if t.phase == 2 else Data.THREATS[t.id].moves


## What is special about this fight: { name, text }, or empty in a plain corridor.
static func house_rule(s: Dictionary) -> Dictionary:
	if not s.at:
		return {}
	var here := room(s)
	match here.type:
		"nest":
			var left := matron_in(s)
			return {"name": "Nest", "text": "A Matron is back in %d turns" % left if left > 1 else "She is back after this turn. Get out!"}
		"bridge":
			var boss: Dictionary = Data.THREATS[here.threats[0]]
			return {"name": "Orders", "text": "The %s’s cards cost 1 more this turn" % s.barred} if s.barred else {"name": "The " + boss.name, "text": boss.rule}
	return Data.HAZARDS[here.hazard] if here.get("hazard") else {}


static func hazard(s: Dictionary) -> String:
	return room(s).get("hazard", "") if s.at else ""


## A threat's attack, ahead turns from now.
static func move(t: Dictionary, ahead := 0) -> Dictionary:
	var all: Array = moves(t)
	var step: int = t.step + ahead
	var m: Dictionary = all[step % all.size()].duplicate()
	if m.damage:
		m.damage = roundi(m.damage * t.power) + m.grow * step + (t.heard if ahead == 0 else 0)
	if m.panic:
		m.panic += t.fright
	m.shell = roundi(m.shell * t.power)
	m.heal = roundi(m.heal * t.power)
	m.charge = roundi(m.charge * t.guard)
	return m


static func room(s: Dictionary) -> Dictionary:
	return s.map[s.at[0]][s.at[1]]


## The rooms you can go to next, as [row, lane].
static func exits(s: Dictionary) -> Array:
	var row: int = s.at[0] + 1 if s.at else 0
	var lanes: Array = room(s).to if s.at else range(s.map[0].size())
	return lanes.map(func(lane: int) -> Array: return [row, lane])


## Turns left in a nest before a Matron comes back, counting this one. 0 anywhere else.
static func matron_in(s: Dictionary) -> int:
	return maxi(1, Data.NEST.turns + 1 - s.turn) if s.at and room(s).type == "nest" else 0


## Whether you can get out now, with whatever you have taken.
static func can_leave(s: Dictionary) -> bool:
	return s.status == "play" and matron_in(s) > 0


## Whether ending the turn is all that is left to do.
static func stuck(s: Dictionary) -> bool:
	return s.status == "play" and not can_leave(s) and not range(s.hand.size()).any(func(i: int) -> bool: return can_play(s, i))


static func can_play(s: Dictionary, i: int) -> bool:
	return s.status == "play" and i >= 0 and i < s.hand.size() and cost(s, s.hand[i]) <= s.oxygen


static func cost(s: Dictionary, id: String) -> int:
	return 0 if s.turn == 1 and s.chain == 0 and has(s, "primer") else Data.CARDS[id].cost + (1 if s.barred == Data.CARDS[id].crew else 0)


## Damage a card does before the multiplier, with what your relics add.
static func base_damage(s: Dictionary, c: Dictionary) -> int:
	if not c.damage:
		return 0
	var base: int = c.damage + (mini(3, s.scrap / 12) if has(s, "miser") else 0) + (s.kills / 10 if has(s, "trophy") else 0)
	base += c.per.get("chain", 0) * s.chain + c.per.get("device", 0) * s.devices.size() + c.per.get("hurt", 0) * ((s.max - s.health) / 4)
	return base * 2 if c.finish and s.threats and s.threats[s.target].hp * 2 <= s.threats[s.target].max else base


## Whether a card is meant for one threat.
static func aims(id: String) -> bool:
	var c: Dictionary = Data.CARDS[id]
	return (c.damage and not c.all) or c.mark or (c.stun and not c.all)


## The cards played this turn that can be drawn again. Once a turn, when a crew member is lost
## and there are too few cards to go round, they come back, but never the one doing the drawing.
static func replayable(s: Dictionary, drawing: String) -> Array:
	if s.get("again", false): # a run saved before this was added doesn't have it
		return []
	var cards: Array = s.played.duplicate()
	cards.erase(drawing)
	return cards


## How many cards playing this one would really draw.
static func draws(s: Dictionary, id: String) -> int:
	return mini(Data.CARDS[id].draw, s.deck.size() + s.discard.size() + replayable(s, "").size())


## What a card is worth right now: panic lands first, then the multiplier applies.
static func worth(s: Dictionary, id: String) -> Dictionary:
	var c: Dictionary = Data.CARDS[id]
	var panic: int = maxi(0, c.setPanic if c.setPanic >= 0 else s.panic + c.panic)
	var calm := 2 if c.calm and panic < Data.RULES.calm else 1
	return {
		"panic": panic, "breaks": panic >= limit(s) and not Data.CREW[c.crew].immune,
		"damage": base_damage(s, c) * (calm if c.calm or c.flat else mult_at(s, panic)),
		"block": (c.block + (panic / 10 if c.numb else 0)) * calm + (3 if c.block and panic >= 65 and has(s, "skin") else 0),
	}


## What one device does if it acts at this much panic.
static func device_worth(s: Dictionary, id: String, panic: int) -> Dictionary:
	var d: Dictionary = Data.CARDS[id].device
	var times := mult_at(s, panic) if d.hot else 2 if d.calm and panic < Data.RULES.calm else 1
	return {"damage": d.damage * times, "block": d.block, "panic": d.panic, "all": d.all, "air": d.air}


## How far this run has got with something the goals count.
static func count(s: Dictionary, stat: String) -> int:
	var whole: bool = s.crew.size() == Data.RULES.crewSize
	match stat:
		"scrape": return int(s.status == "cleared" and s.health <= 10 + Data.RULES.healAfterFight)
		"devices": return s.devices.size()
		"whole": return int(s.at and s.at[0] == s.map.size() - 1 and whole)
		"boarded": return int(whole and s.floor > 1)
		"kills": return s.kills
		"bosses": return s.floor - 1
		"haul": return s.haul.size()
		"high": return s.stats.turnsHigh
		"low": return s.stats.turnsLow
		"welds": return s.cards.filter(func(id: String) -> bool: return Data.CARDS[id].from != []).size()
		"won": return s.level if s.status == "won" else 0
		"unbroken": return int(s.status == "won" and whole)
	return s.stats[stat]


static func goal(id: String) -> Dictionary:
	return Data.UNLOCKS[Data.UNLOCKS.find_custom(func(u: Dictionary) -> bool: return u.id == id)]


## Whether an unlock's goal has been met in this run.
static func earned(s: Dictionary, id: String) -> bool:
	var g := goal(id)
	return count(s, g.stat) >= g.need


## What today's ship is worth so far: [what for, points], in the order it is added up.
static func score(s: Dictionary) -> Array:
	var d: Dictionary = Data.DAILY
	var won: bool = s.status == "won"
	var rooms: int = (s.floor - 1) * Data.ROWS.size() + (s.at[0] if s.at else 0) + int(won)
	return [["Rooms", rooms * d.room], ["Bosses", (s.floor - 1 + int(won)) * d.boss], ["Kills", s.kills * d.kill], ["Close calls", s.stats.close * d.close],
		["Broken attacks", s.stats.broken * d.broken], ["Getting out", d.out + s.health * d.health if won else 0]].filter(func(line: Array) -> bool: return line[1] > 0)


static func total(s: Dictionary) -> int:
	return score(s).reduce(func(sum: int, line: Array) -> int: return sum + line[1], 0)


# The fight

## Plays one card from the hand. The list is empty if it can't be played.
static func play(s: Dictionary, i: int) -> Array:
	return Turn.new(s).play(i).steps


static func end_turn(s: Dictionary) -> Array:
	return Turn.new(s).end().steps


## Gets out of a nest. The list is empty if there is no way out of this room.
static func leave(s: Dictionary) -> Array:
	return Turn.new(s).leave().steps


## The run after playing a card, without the steps in between.
static func after(s: Dictionary, i: int) -> Dictionary:
	return Turn.new(s, false).play(i).s


## What ending the turn now would do, with nothing hidden revealed.
static func forecast(s: Dictionary) -> Dictionary:
	var end := Turn.new(s, false).end().s
	var over: bool = end.status in ["cleared", "won"]
	return {
		"driven": end.out == "driven", "damage": 0 if over and end.out != "driven" else s.health - end.health, "panic": end.panic, "dead": end.health <= 0, "last": end.last and not s.last, "clears": over and end.out != "driven",
		"breaks": end.stats.breaks.slice(s.stats.breaks.size()), "close": end.stats.close > s.stats.close,
	}


# The run

static func new_run(rng_seed: int, crew: Array, level := 1, extra: Array = [], carried := "") -> Dictionary:
	var s := {
		"level": level, "extra": extra.duplicate(), "seed": rng_seed & 0xFFFFFFFF, "crew": crew.duplicate(), "started": crew.duplicate(),
		"cards": Data.CARDS.keys().filter(func(id: String) -> bool: return Data.CARDS[id].core and Data.CARDS[id].crew in crew),
		"relics": [], "upgrades": [], "scrap": 0, "pot": {}, "shop": {}, "floor": 1, "health": Data.RULES.health, "max": Data.RULES.health, "base": Data.RULES.startPanic, "rush": 0, "next": -1, "at": [], "path": [], "status": "map",
		"threats": [], "hand": [], "deck": [], "discard": [], "played": [], "devices": [], "spent": [], "panic": Data.RULES.startPanic,
		"oxygen": 0, "block": 0, "debt": 0, "bonus": 0, "winded": false, "called": false, "ending": false, "teamed": false,
		"haul": [], "out": "", "pushed": false, "caught": false, "saved": false, "last": false,
		"target": 0, "turn": 0, "turns": 0, "fights": 0, "chain": 0, "acted": [], "felled": 0, "kills": 0, "barred": "", "carried": carried, "daily": 0, "lesson": false,
		"stats": {"peak": 0, "best": 0, "bestName": "", "turnsHigh": 0, "turnsLow": 0, "breaks": [], "multi": 0, "team": 0, "chain": 0, "close": 0, "broken": 0, "edge": 0, "doors": 0, "where": [], "killer": ""},
	}
	s.edge = humans(s)[0]
	if carried:
		gain(s, carried)
	s.map = _build_map(s)
	return s


## Everyone's ship for one day, counted in days since 1970: the same crew, map and prizes.
static func daily(day: int) -> Dictionary:
	var out: String = Data.CREW.keys()[posmod(day * 7 + day / 4, 4)]
	var s := new_run(day * 104729 + 11, Data.CREW.keys().filter(func(who: String) -> bool: return who != out), Data.DAILY.level, Data.UNLOCKS.map(func(u: Dictionary) -> String: return u.id))
	s.daily = day
	return s


## The first fight anyone plays. It is rigged: LESSON, played in order, ends it with a x5 hit.
const LESSON := ["adren", "burst", "shotgun"]
static func lesson() -> Dictionary:
	var s := enter(new_run(1, ["Marine", "Medic", "Engineer"]), 0)
	s.lesson = true
	s.threats = [Turn._threat(s, "crawler")]
	s.threats[0].merge({"hp": 73, "max": 73, "step": 2, "charge": 0}, true)
	s.merge({"panic": 62, "target": 0, "hand": ["shotgun", "adren"], "deck": ["burst", "brace"], "discard": [], "saved": true}, true)
	return s


## The card the first fight is waiting for, or "" once it is over or in any other fight.
static func lesson_card(s: Dictionary) -> String:
	if not s.get("lesson", false) or s.status != "play":
		return ""
	var left := LESSON.filter(func(id: String) -> bool: return id in s.hand)
	return left[0] if left else ""


## What you can take into your next run: what you held at the end of this one, except the
## thing you brought in, so no two runs start the same. There are always at least three.
static func keepsakes(s: Dictionary) -> Array:
	var held: Array = (s.relics + s.upgrades).filter(func(id: String) -> bool: return id != s.carried)
	held.reverse() # the newest first
	for id: String in shuffle(copy(s), Data.RELICS.keys().filter(func(x: String) -> bool: return not Data.RELICS[x].extra)):
		if held.size() < 3 and id != s.carried and not id in held:
			held.append(id)
	return held.slice(0, 6)


static func enter(prev: Dictionary, lane: int) -> Dictionary:
	var s := copy(prev)
	s.at = [s.at[0] + 1 if s.at else 0, lane]
	s.path.append(lane)
	s.merge({"pushed": false, "caught": false}, true)
	if room(s).has("threats"):
		return Turn.start_fight(s, room(s).threats)
	s.merge({"status": room(s).type, "hand": [], "devices": [], "block": 0}, true)
	if s.status == "shop":
		Shop.open(s)
	return s


## After a corridor fight you can go straight into a tougher one for better prizes. What is
## behind the door is known first, and your panic stays where it is.
static func can_push(s: Dictionary) -> bool:
	return s.status == "cleared" and room(s).type == "fight" and not s.pushed and not s.caught


static func beyond(s: Dictionary) -> String:
	return Data.BEYOND[s.seed % Data.BEYOND.size()]


static func push(prev: Dictionary) -> Dictionary:
	var s := copy(prev)
	s.merge({"next": s.panic, "pushed": true}, true)
	return Turn.start_fight(s, [beyond(s)], Data.RULES.deeper)


## The choices waiting in this room. The same run always gives the same choices.
static func offers(prev: Dictionary) -> Array:
	var s := copy(prev)
	var relics := new_relics(s)
	match room(s).type:
		"nest" when not "relic" in s.haul:
			return []
		"nest":
			return (relics + found_cards(s, true)).slice(0, 3)
		"bridge": # rare cards once the relics run out
			return (relics + found_cards(s, true)).slice(0, 3) + ([{"kind": "patch"}] if s.max > s.health else [])
		"fight":
			if s.pushed or s.caught:
				return found_cards(s, true).slice(0, 2) + relics.slice(0, 1) + [{"kind": "patch"}]
			return found_cards(s) + [{"kind": "patch"}]
		"salvage":
			return (welds(s).slice(0, 2) + relics + found_cards(s, true)).slice(0, 3)
		"airlock":
			return Data.RESTS.keys().map(func(id: String) -> Dictionary: return {"kind": "rest", "id": id})
		"signal":
			var choices: Array = Data.SIGNALS[room(s).signal].choices
			return range(choices.size()).map(func(i: int) -> Dictionary:
				var o := {"kind": "choice", "id": i}
				if choices[i].relic and relics:
					o.relic = relics[0].id
				return o)
	return []


## Takes one offer, or nothing if it is empty, and goes back to the map.
static func take(prev: Dictionary, offer: Dictionary) -> Dictionary:
	var s := copy(prev)
	match offer.get("kind", ""):
		"relic": s.relics.append(offer.id)
		"card": s.cards.append(offer.id)
		"patch": heal(s, Data.RULES.patch)
		"weld": weld(s, offer.id)
		"rest": _do(s, Data.RESTS[offer.id])
		"choice": _do(s, Data.SIGNALS[room(s).signal].choices[offer.id])
	if offer.has("relic"):
		s.relics.append(offer.relic)
	s.status = "map"
	s.threats = []
	s.shop = {}
	if room(s).type == "bridge": # the lift to the next deck
		s.merge({"floor": s.floor + 1, "at": [], "path": [], "base": Data.RULES.startPanic, "rush": 0, "next": -1}, true)
		heal(s, Data.RULES.liftHeal)
		s.map = _build_map(s)
	return s


# Shared with Turn. From here on, functions change the run they are given.

## A relic or an upgrade, for good.
static func gain(s: Dictionary, id: String) -> void:
	(s.upgrades if Data.UPGRADES.has(id) else s.relics).append(id)
	if id == "vest":
		s.max += 10
		heal(s, 10)


static func heal(s: Dictionary, n: int) -> void:
	s.health = mini(s.max, s.health + n)


static func shuffle(s: Dictionary, a: Array) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := int(_random(s) * (i + 1))
		var held: Variant = a[i]
		a[i] = a[j]
		a[j] = held
	return a


static func chance(s: Dictionary, odds: float) -> bool:
	return _random(s) < odds


## A small 32-bit generator kept in the run, so a seed always deals the same run.
static func _random(s: Dictionary) -> float:
	s.seed = (s.seed + 0x6D2B79F5) & 0xFFFFFFFF
	var t: int = ((s.seed ^ (s.seed >> 15)) * (1 | s.seed)) & 0xFFFFFFFF
	t = ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xFFFFFFFF)) & 0xFFFFFFFF) ^ t
	return (t ^ (t >> 14)) / 4294967296.0


## A rest or a signal's choice.
static func _do(s: Dictionary, deed: Dictionary) -> void:
	if deed.heal:
		s.health = clampi(s.health + deed.heal, 1, s.max)
	if deed.base:
		s.base = clampi(s.base + deed.base, 0, 95)
	s.rush += deed.rush
	if deed.next >= 0:
		s.next = deed.next


## Every unlocked entry of a table that passes the test, shuffled.
static func _offer(s: Dictionary, kind: String, table: Dictionary, test: Callable) -> Array:
	var ids := table.keys().filter(func(id: String) -> bool: return (not table[id].extra or id in s.extra) and test.call(id, table[id]))
	return shuffle(s, ids).map(func(id: String) -> Dictionary: return {"kind": kind, "id": id})


static func new_relics(s: Dictionary) -> Array:
	return _offer(s, "relic", Data.RELICS, func(id: String, _r: Dictionary) -> bool: return not has(s, id))


## What the survivors still have to pick up from everyone who has broken: a list of ids. They
## take turns, and what one of them held is picked up again if they break too.
static func left_behind(s: Dictionary) -> Array:
	var takers := humans(s)
	var found := []
	for who: String in s.stats.breaks:
		for id: String in Data.CREW[who].leaves:
			if takers and not s.cards.any(func(c: String) -> bool: return Data.CARDS[c].of == who and Data.plain(c) == id):
				found.append("%s@%s" % [id, takers[found.size() % takers.size()]])
	return found


## Every weld you hold both parts for.
static func welds(s: Dictionary) -> Array:
	return _offer(s, "weld", Data.CARDS, func(id: String, _c: Dictionary) -> bool: return can_weld(s, id))


static func can_weld(s: Dictionary, id: String) -> bool:
	var parts: Array = Data.CARDS[id].from
	return parts and parts.all(func(part: String) -> bool: return part in s.cards)


## Whether this is the missing half of a weld that has no starting card in it, which would
## otherwise almost never come together.
static func completes(s: Dictionary, id: String) -> bool:
	return Data.CARDS.values().any(func(c: Dictionary) -> bool:
		return id in c.from and c.from.all(func(part: String) -> bool: return not Data.CARDS[part].core and (part == id or part in s.cards)))


static func weld(s: Dictionary, id: String) -> void:
	for part: String in Data.CARDS[id].from:
		s.cards.erase(part)
	s.cards.append(id)


## Three cards. Two are ones you don't have yet, while there are any.
static func found_cards(s: Dictionary, rare := false) -> Array:
	var have := func(id: String) -> bool: return id in s.cards or id + "+" in s.cards
	var pool := func(owned: bool) -> Array:
		return _offer(s, "card", Data.CARDS, func(id: String, c: Dictionary) -> bool:
			return not (c.from or c.token or c.rare) and (c.of == "" or c.of in s.stats.breaks) and c.crew in s.crew and have.call(id) == owned)
	var order: Array = pool.call(false) + pool.call(true)
	var partners := order.filter(func(o: Dictionary) -> bool: return completes(s, o.id) and not have.call(o.id))
	var half: Dictionary = partners[0] if partners and chance(s, Data.RULES.partner) else {}
	if half: # never the rare one, which can't be welded
		order.erase(half)
		order.push_front(half)
	var picks := order.slice(0, 2) + shuffle(s, order.slice(2)).slice(0, 1)
	for o: Dictionary in picks:
		if o != half and (rare or _random(s) < Data.RULES.rare):
			o.id += "+"
	return picks


static func _build_map(s: Dictionary) -> Array:
	var signals := shuffle(s, Data.SIGNALS.keys().filter(func(id: String) -> bool: return not Data.SIGNALS[id].get("extra", false) or id in s.extra))
	var packs := {}
	for kind: String in Data.PACKS:
		packs[kind] = shuffle(s, Data.PACKS[kind].duplicate())
	var deal := func(kind: String) -> Array: # the pack goes to the back of its queue
		packs[kind].append(packs[kind].pop_front())
		return packs[kind][-1]
	var hazards := shuffle(s, Data.HAZARDS.keys())
	var deck: Dictionary = Data.DECKS[s.floor - 1]
	var map := []
	for row: int in Data.ROWS.size():
		var types := shuffle(s, Data.ROWS[row].rooms.duplicate())
		var rooms := []
		for lane: int in types.size():
			var here := {"type": types[lane], "to": []}
			match types[lane]:
				"fight":
					here.threats = deal.call(deck.packs.first if row < 3 else deck.packs.rest)
					if (row or s.floor > 1) and chance(s, Data.RULES.hazard):
						hazards.append(hazards.pop_front())
						here.hazard = hazards[-1]
				"nest": here.threats = Data.NEST.eggs.map(func(_e: Dictionary) -> String: return "egg")
				"bridge": here.threats = [deck.boss]
				"signal": here.signal = signals.pop_front()
			if row + 1 < Data.ROWS.size():
				if Data.ROWS[row + 1].rooms.size() == 1:
					here.to = [0]
				elif lane == 1:
					here.to = [0, 1] if _random(s) < 0.5 else [1, 2]
				else:
					here.to = [mini(lane, 1), maxi(lane, 1)]
			rooms.append(here)
		map.append(rooms)
	return map
