extends SceneTree
## Plays whole runs with simple players, to check the balance. One line of JSON per run.
##   godot --headless --path game -s tools/bots.gd -- LEVEL STYLE FIRST COUNT [all]
## STYLE is hot (spikes panic) or cold (stays calm). The crew left behind changes every run.
## They see only what a player sees: a card that draws ends the plan, and then they plan again.
## With all, everything the goals unlock can turn up too.
## Every second run brings a relic along, as if carried over from the last one.
## Prizes and routes are random, so what each prize is worth can be compared.

const BREAK_COST := 45.0
const EGGS := {"relic": 30.0, "scrap": 9.0, "heal": 9.0, "air": 3.0} ## what they think a prize is worth
const PUSH := 28 ## they go through one more door with this much health or more

var _hot := true
var _open: Array = []
var _seen := {} # plans already made this turn: the same cards in another order often end up in the same place
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var level := int(args[0])
	_hot = args[1] == "hot"
	if "all" in args:
		_open = Data.UNLOCKS.map(func(u: Dictionary) -> String: return u.id)
	for i in range(int(args[2]), int(args[2]) + int(args[3])):
		print(JSON.stringify(_run(i, level)))
	quit()


func _run(i: int, level: int) -> Dictionary:
	_dice.seed = i
	var out: String = Data.CREW.keys()[i % 4]
	var s := Rules.new_run(i * 7919 + 1, Data.CREW.keys().filter(func(who: String) -> bool: return who != out), level, _open, _any(Data.RELICS.keys().filter(func(id: String) -> bool: return not Data.RELICS[id].extra)) if i % 2 else "")
	var log := {"level": level, "hot": _hot, "out": out, "picks": [], "pushed": 0, "caught": 0, "spent": 0, "carried": s.carried, "earned": 0, "boss": [], "nerve": 0, "shops": 0, "nests": [], "came": 0}
	while s.status not in ["won", "lost"] and s.turns < 400:
		match s.status:
			"map":
				if s.at and s.at[0] == Data.ROWS.size() - 2:
					log.boss.append(s.health)
				log.came = s.health
				s = Rules.enter(s, _any(Rules.exits(s))[1])
			"shop":
				s = _shop(s, log)
			"play":
				s = _turn(s)
			_:
				s = _prize(s, log)
	return log.merged({"won": s.status == "won", "floor": s.floor, "row": s.at[0], "turns": s.turns, "fights": s.fights, "breaks": s.stats.breaks.size(),
		"saved": s.saved, "broken": s.stats.broken, "close": s.stats.close, "scrap": s.scrap, "cards": s.cards.size(), "relics": s.relics.size()})


func _any(list: Array) -> Variant:
	return list[_dice.randi() % list.size()]


func _prize(s: Dictionary, log: Dictionary) -> Dictionary:
	if Rules.can_push(s) and s.health >= PUSH:
		log.pushed += 1
		return Rules.push(s)
	log.caught += int(s.caught)
	var offers := Rules.offers(s)
	if Rules.room(s).type == "nest":
		log.nests.append([s.out, s.haul, s.turn, s.health - log.came])
	if not offers:
		return Rules.take(s, {})
	var one: Dictionary = _any(offers)
	var hurt: float = 1 - s.health / float(s.max)
	if Rules.room(s).type == "airlock" and hurt > 0.4:
		one = offers[0]
	elif offers[-1].kind == "patch" and hurt < 0.25:
		one = _any(offers.slice(0, -1))
	if one.kind != "choice":
		log.picks.append(str(one.get("id", "")))
	if one.has("relic"):
		log.picks.append(one.relic)
	return Rules.take(s, one)


## Bandages when hurt, then whatever they can afford, dearest first.
func _shop(s: Dictionary, log: Dictionary) -> Dictionary:
	log.shops += 1
	log.earned += s.scrap
	var had: int = s.scrap
	for kind: String in (["heal"] if s.health < s.max * 0.6 else []) + ["upgrade", "relic", "weld", "card"]:
		for i: int in s.shop.items.size():
			var item: Dictionary = s.shop.items[i]
			if item.kind == kind and Shop.price(s, item) <= s.scrap and not Shop.refusal(s, item):
				s = Shop.buy(s, i)
				log.picks.append(item.id if item.id else kind)
	log.spent += had - s.scrap
	return Rules.take(s, {})


func _turn(s: Dictionary) -> Dictionary:
	var start := s
	while s.status == "play":
		_seen.clear()
		var best := _plan(s, start)
		if not best.moves:
			break
		for m: Array in best.moves:
			var at: int = s.hand.find(m[0])
			var draws: bool = Data.CARDS[m[0]].draw > 0
			s.target = m[1]
			s = Rules.after(s, at)
			if s.status != "play" or draws:
				break
	if s.status != "play":
		return s
	return Turn.new(s, false).leave().s if Rules.can_leave(s) and not _worth_staying(s) else Turn.new(s, false).end().s


## What is still to be had in a nest, against what another turn there costs.
func _worth_staying(s: Dictionary) -> bool:
	var f := Rules.forecast(s)
	if f.dead or f.last or f.driven or f.breaks:
		return false
	var prizes := 0.0
	for t: Dictionary in Rules.living(s):
		if t.holds and not Rules.move(t).hatch:
			prizes += EGGS[t.holds]
	return prizes * 0.6 > f.damage * (1.6 if s.health > 15 else 3.0)


func _plan(s: Dictionary, start: Dictionary) -> Dictionary:
	var key := [s.hand, s.threats, s.panic, s.oxygen, s.block, s.health, s.devices, s.chain, s.debt, s.edge].hash()
	if _seen.has(key):
		return _seen[key].duplicate()
	var best := {"value": _score(s, start), "moves": []}
	if _seen.size() > 1500:
		return best # a huge hand: good enough
	var seen := []
	for i: int in s.hand.size():
		var id: String = s.hand[i]
		if id in seen or not Rules.can_play(s, i):
			continue
		seen.append(id)
		var c: Dictionary = Data.CARDS[id]
		for target: int in range(s.threats.size()) if Rules.aims(id) else [s.target]:
			if s.threats[target].hp <= 0 and Rules.aims(id):
				continue
			var aimed := s.duplicate()
			aimed.target = target
			var next := Rules.after(aimed, i)
			var then := {"value": 0.0, "moves": []}
			if next.status != "play":
				then.value = _score(next, start)
			else:
				if c.draw:
					next.hand = s.hand.duplicate()
					next.hand.remove_at(i) # what it drew isn't known yet
				then = _plan(next, start)
				then.value += 4.0 * c.draw
			if then.value > best.value:
				best = {"value": then.value, "moves": [[id, target]] + then.moves}
	_seen[key] = best.duplicate()
	return best


func _score(s: Dictionary, start: Dictionary) -> float:
	var v: float = -BREAK_COST * (s.stats.breaks.size() - start.stats.breaks.size())
	for t: Dictionary in s.threats:
		if t.hp > 0:
			v -= t.hp * 0.5 + EGGS[t.holds] if t.holds else t.hp + 14 + t.shell * 0.6
	for id: String in s.devices:
		var d := Rules.device_worth(s, id, s.panic)
		v += 2.2 * (d.air * 7 + d.damage * (2 if d.all else 1) + d.block - d.panic * 0.6)
	if s.status in ["cleared", "won"]:
		return v + 500 + s.health * 2
	if s.status == "lost":
		return -9999.0
	var f := Rules.forecast(s)
	if f.clears:
		return v + 480 + s.health * 2
	if f.last:
		return v - 400 - f.damage + _feel(f.panic)
	if f.dead or Rules.humans(s).size() == f.breaks.size():
		return v - 5000
	return v - f.damage * 1.6 - BREAK_COST * f.breaks.size() + _feel(f.panic) + (8 if f.close else 0)


## Which panic they like to end a turn at.
func _feel(panic: int) -> float:
	if _hot:
		return 0.0 if panic >= 90 else 10.0 if panic >= 65 else 3.0 if panic >= 40 else 0.0
	return -22.0 if panic >= 40 else 8.0
