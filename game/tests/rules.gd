extends SceneTree
## Rule checks: godot --headless --path game -s tests/rules.gd
## They include 400 whole runs that have to go exactly as they did in the first web
## version. original.js says how those were recorded. After a change to the rules that is
## meant, add -- record to write new ones.

const CREW := ["Marine", "Medic", "Engineer"]
const RECORDED := "res://tests/original.txt"
var failed := 0


func _init() -> void:
	_check_rules()
	_check_original()
	print("All rule checks passed." if failed == 0 else "%d checks failed." % failed)
	quit(1 if failed else 0)


func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failed += 1
		if failed < 8 and not what.begins_with("picture") and not what.begins_with("sound"):
			printerr("%s:\n  got    %s\n  wanted %s" % [what, got, want])


func foe(id: String, over := {}) -> Dictionary:
	var t := {"id": id, "hp": 100, "max": 100, "power": 1, "fright": 0, "step": 0, "shell": 0, "charge": 0, "guard": 1.0, "stunned": false, "fled": false}
	t.merge(over, true)
	return t


func fight(over: Dictionary, hand: Array, crew := CREW) -> Dictionary:
	var s := Rules.enter(Rules.new_run(1, crew), 0)
	s.hand = hand
	s.devices = []
	s.merge(over, true)
	return s


func last(steps: Array) -> Dictionary:
	return steps[-1].state


func _check_rules() -> void:
	same([0, 39, 40, 64, 65, 89, 90, 99].map(Rules.curve), [1, 1, 2, 2, 3, 3, 5, 5], "curve")
	var s := last(Rules.play(fight({"panic": 85, "threats": [foe("crawler")]}, ["burst"]), 0))
	same([s.panic, s.stats.best], [93, Data.CARDS.burst.damage * 5], "panic lands before damage")
	s = last(Rules.play(fight({"panic": 95}, ["burst", "sedate", "flare"]), 0))
	same([s.panic, s.crew, s.hand], [50, ["Medic", "Engineer"], ["sedate"]], "a break")
	s = last(Rules.play(fight({"panic": 95, "crew": ["Medic", "Android"]}, ["adren"], ["Marine", "Medic", "Android"]), 0))
	same(s.status, "lost", "only the Android is left")
	same(Rules.forecast(fight({"panic": 95, "threats": [foe("stalker")]}, [])).damage, 20, "the Stalker uses your multiplier")
	s = last(Rules.end_turn(fight({"panic": 92, "threats": [foe("stalker")]}, [])))
	same([s.oxygen, s.called], [4, true], "close call")
	_check_tension()
	_check_run()
	for u: Dictionary in Data.UNLOCKS:
		same((Data.CARDS if Data.CARDS.has(u.id) else Data.RELICS)[u.id].extra, true, u.id + " is locked at first")
	# Every card, relic, rest, threat and attack mark has its picture.
	for id: String in Data.CARDS.keys() + Data.RELICS.keys() + Data.RESTS.keys():
		same(ResourceLoader.exists("res://art/card-%s.png" % id.trim_suffix("+")), true, "picture of " + id)
	for id: String in Data.THREATS:
		same(ResourceLoader.exists("res://art/%s-cold.png" % id) and ResourceLoader.exists("res://art/%s-alarm.png" % id), true, "picture of " + id)
		same(ResourceLoader.exists("res://sounds/%s.wav" % id), true, "sound of " + id)


func _check_tension() -> void:
	# Damage in time stops a charging attack. Too little and it lands.
	var pounce := foe("crawler", {"step": 2, "charge": 18})
	var s := last(Rules.play(fight({"panic": 60, "threats": [pounce]}, ["burst"]), 0))
	same([s.threats[0].charge, s.threats[0].stunned, Rules.forecast(s).damage, s.pot], [0, true, 0, {"break": 1}], "an attack broken")
	s = last(Rules.end_turn(s))
	same([s.threats[0].stunned, s.threats[0].step, s.health], [false, 3, 40], "the stunned threat loses its turn")
	s = last(Rules.play(fight({"panic": 0, "threats": [pounce.duplicate()]}, ["burst"]), 0))
	same([s.threats[0].charge, Rules.forecast(s).damage], [12, 14], "an attack not broken")
	# Last breath: once a run, one turn, and only a win gets you out.
	var steps := Rules.end_turn(fight({"health": 3, "threats": [foe("crawler")]}, []))
	s = last(steps)
	same(steps.map(func(x: Dictionary) -> String: return x.kind), ["hurt", "last"], "last breath")
	same([s.health, s.status, s.oxygen, Rules.forecast(s).dead], [1, "play", 5, true], "one turn left")
	same(last(Rules.end_turn(s)).status, "lost", "the last breath runs out")
	s.merge({"panic": 0, "hand": ["burst"], "threats": [foe("crawler", {"hp": 1})], "target": 0}, true)
	s = last(Rules.play(s, 0))
	same([s.status, s.last, s.health], ["cleared", false, 7], "back from the edge")
	# The Runner leaves after three turns, or leaves better prizes.
	s = fight({"threats": [foe("runner", {"hp": 26})]}, [])
	for _i in 3:
		s = last(Rules.end_turn(s))
	same([s.status, s.caught, s.threats[0].fled, s.health], ["cleared", false, true, 40], "the Runner escapes")
	s = last(Rules.play(fight({"panic": 0, "threats": [foe("runner", {"hp": 1})]}, ["burst"]), 0))
	same([s.caught, Rules.can_push(s), Rules.offers(s).map(func(o: Dictionary) -> String: return o.kind)], [true, false, ["card", "card", "relic", "patch"]], "the Runner caught")
	# One more door keeps your panic, once a room.
	s = fight({"panic": 77, "status": "cleared"}, [])
	var behind := Rules.beyond(s)
	s = Rules.push(s)
	same([s.status, s.panic, s.threats.size(), s.threats[0].id], ["play", 77, 1, behind], "one more door")
	s.status = "cleared"
	same([Rules.can_push(s), Rules.offers(s)[0].id.ends_with("+")], [false, true], "behind the door")


func _check_run() -> void:
	# Scrap: a fight pays, boldness pays more, and savings pay up to 3.
	var s := last(Rules.play(fight({"panic": 95, "scrap": 40, "threats": [foe("crawler", {"hp": 5})]}, ["butt"]), 0))
	same([s.pot, s.scrap], [{"fight": 4, "savings": 3}, 47], "pay")
	s = last(Rules.play(fight({"panic": 80, "threats": [foe("crawler", {"hp": 5})]}, ["shotgun"]), 0))
	same(s.pot, {"overkill": 1, "fight": 4}, "overkill pays")
	# The Trader.
	s = fight({"status": "map"}, [])
	while not s.shop:
		s = Rules.take(Rules.enter(s, Rules.exits(s)[0][1]), {}) if Rules.exits(s)[0][0] != 3 else Rules.enter(s, 0)
	same(s.shop.items.map(func(o: Dictionary) -> String: return o.kind), ["card", "card", "weld", "relic", "upgrade", "heal", "remove"], "on the shelves")
	s.merge({"scrap": 10, "health": 10}, true)
	var relic := Shop.buy(s, 3)
	same([relic.scrap, relic.next, relic.relics.size(), relic.shop.items[3].sold], [0, s.base + 4 * Data.PRICES.nerve, 1, true], "paying with nerve")
	same(Shop.refusal(relic, relic.shop.items[3]), "Sold", "sold once")
	same([Shop.buy(s, 5).health, Shop.buy(s, 5).scrap], [10 + Data.PRICES.bandage, 5], "bandages")
	same(Shop.buy(s, 6, "flare").cards.has("flare"), false, "a card lost")
	var again := Shop.reroll(s)
	same([again.scrap, Shop.reroll_price(again), again.shop.items.slice(4) == s.shop.items.slice(4)], [8, 3, true], "a reroll")
	same(Shop.price(s.merged({"upgrades": ["deal"]}, true), s.shop.items[3]), 11, "Old Friends")
	# Three decks. The lift heals and forgets what a rest changed on the last one.
	s = Rules.new_run(5, CREW)
	s.merge({"at": [8, 0], "status": "cleared", "health": 20, "base": 65, "rush": 1}, true)
	s = Rules.take(s, {})
	same([s.floor, s.at, s.path, s.base, s.rush, s.health, s.status], [2, [], [], 40, 0, 32, "map"], "the lift")
	same(s.map[8][0].threats, ["choir"], "the second boss")
	for floor in [1, 3]:
		s = fight({"floor": floor, "at": [8, 0], "threats": [foe("captain", {"hp": 1})]}, ["burst"])
		same(last(Rules.play(s, 0)).status, "won" if floor == 3 else "cleared", "deck %d ends" % floor)


func _check_original() -> void:
	var goals: Array = Data.UNLOCKS.map(func(u: Dictionary) -> String: return u.id)
	var luck := [9]
	var rand := func(k: int) -> int:
		luck[0] = luck[0] * 48271 % 2147483647
		return luck[0] % k
	var lines := 0
	var recording := "record" in OS.get_cmdline_user_args()
	var recorded := FileAccess.get_file_as_string(RECORDED).strip_edges().split("\n")
	for i in recorded.size():
		var crew := Data.CREW.keys()
		crew.remove_at(i % 4)
		var s := Rules.new_run(i * 7919, crew, 1 + (i >> 2) % 4, goals if i % 3 else [])
		var log_ := PackedStringArray([_flat(s.map)])
		while not s.status in ["won", "lost"]:
			if i % 2:
				s.health = 400 # lets half of them get far
			var before := s
			var held := s.duplicate(true)
			match s.status:
				"map":
					var ways := Rules.exits(s)
					s = Rules.enter(s, ways[rand.call(ways.size())][1])
					log_.append(_key(s))
				"play":
					var alive := range(s.threats.size()).filter(func(k: int) -> bool: return s.threats[k].hp > 0)
					var cards := range(s.hand.size()).filter(func(k: int) -> bool: return Rules.can_play(s, k))
					s.target = alive[rand.call(alive.size())]
					held.target = s.target
					var card: int = cards[rand.call(cards.size())] if cards and rand.call(8) else -1
					var f := Rules.forecast(s)
					var steps := Rules.end_turn(s) if card < 0 else Rules.play(s, card)
					if card >= 0:
						same(Rules.after(s, card), steps[-1].state, "looking ahead at a card")
					log_.append("|".join([f.damage, f.panic, f.dead, f.clears, ",".join(f.breaks), f.close]))
					log_.append_array(steps.map(_step))
					s = steps[-1].state
				"shop":
					var shelf: Array = range(s.shop.items.size()).filter(func(k: int) -> bool: return not Shop.refusal(s, s.shop.items[k]))
					var n: int = rand.call(shelf.size() + 2)
					log_.append(_flat(s.shop))
					if n < shelf.size():
						s = Shop.buy(s, shelf[n], s.cards[rand.call(s.cards.size())])
					elif n == shelf.size() and Shop.can_reroll(s):
						s = Shop.reroll(s)
					else:
						s = Rules.take(s, {})
					log_.append(_key(s))
				"cleared" when Rules.can_push(s) and rand.call(3) == 0:
					s = Rules.push(s)
					log_.append(_key(s))
				_:
					var list := Rules.offers(s)
					log_.append(_flat(list))
					var n: int = rand.call(list.size() + 1) - 1
					s = Rules.take(s, list[n] if n >= 0 else {})
					log_.append(_key(s))
			same(before, held, "run %d, the given state is unchanged" % i)
			log_.append(",".join(goals.filter(func(id: String) -> bool: return Rules.earned(s, id))))
		var sum := "%s %d" % ["\n".join(log_).md5_text(), log_.size()]
		if not recording:
			same(sum, recorded[i], "run %d" % i)
		recorded[i] = sum
		lines += log_.size()
	if recording:
		FileAccess.open(RECORDED, FileAccess.WRITE).store_string("\n".join(recorded) + "\n")
	print("Played %d recorded runs, %d records." % [recorded.size(), lines])


func _step(x: Dictionary) -> String:
	return "~".join([x.text, x.kind, x.by, _flat(x.hit), x.move.get("name", ""), ",".join(x.fired.map(func(f: Dictionary) -> String: return f.id + " " + f.text)), _key(x.state)])


func _flat(v: Variant) -> String:
	if v is Array:
		return "[%s]" % ",".join(v.map(_flat))
	if v is Dictionary:
		var keys: Array = v.keys().map(func(k: Variant) -> String: return str(k))
		keys.sort()
		return "{%s}" % ",".join(keys.map(func(k: String) -> String: return k + ":" + _flat(v[k])))
	return str(v)


func _key(s: Dictionary) -> String:
	var parts := [s.status, s.seed, s.health, s.block, s.oxygen, s.panic, s.edge, s.target, s.debt, s.bonus, s.base, s.rush, s.next,
		s.turn, s.turns, s.fights, s.chain, s.felled, s.called, s.teamed, s.winded, ",".join(s.acted),
		",".join(s.threats.map(func(t: Dictionary) -> String: return "%s:%d:%d:%d:%d:%s:%s" % [t.id, t.hp, t.step, t.shell, t.charge, t.stunned, t.fled])),
		s.floor, s.max, s.scrap, s.pushed, s.caught, s.saved, s.last]
	for k: String in ["crew", "hand", "deck", "discard", "played", "spent", "devices", "cards", "relics", "upgrades", "path"]:
		parts.append(",".join(s[k]))
	parts.append(",".join(s.stats.breaks))
	for k: String in ["best", "bestName", "peak", "turnsHigh", "turnsLow", "multi", "team", "chain", "close", "broken"]:
		parts.append(s.stats[k] if s.stats[k] else 0)
	return "|".join(parts)
