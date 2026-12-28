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
		if failed < 8:
			printerr("%s:\n  got    %s\n  wanted %s" % [what, got, want])


func foe(id: String, over := {}) -> Dictionary:
	var t := {"id": id, "hp": 100, "max": 100, "power": 1, "fright": 0, "step": 0, "shell": 0}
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
	for u: Dictionary in Data.UNLOCKS:
		same((Data.CARDS if Data.CARDS.has(u.id) else Data.RELICS)[u.id].extra, true, u.id + " is locked at first")
	# Every card, relic, rest, threat and attack mark has its picture.
	for id: String in Data.CARDS.keys() + Data.RELICS.keys() + Data.RESTS.keys():
		same(ResourceLoader.exists("res://art/card-%s.png" % id.trim_suffix("+")), true, "picture of " + id)
	for id: String in Data.THREATS:
		same(ResourceLoader.exists("res://art/%s-cold.png" % id) and ResourceLoader.exists("res://art/%s-alarm.png" % id), true, "picture of " + id)
		same(ResourceLoader.exists("res://sounds/%s.wav" % id), true, "sound of " + id)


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
		",".join(s.threats.map(func(t: Dictionary) -> String: return "%s:%d:%d:%d" % [t.id, t.hp, t.step, t.shell]))]
	for k: String in ["crew", "hand", "deck", "discard", "played", "spent", "devices", "cards", "relics", "path"]:
		parts.append(",".join(s[k]))
	parts.append(",".join(s.stats.breaks))
	for k: String in ["best", "bestName", "peak", "turnsHigh", "turnsLow", "multi", "team", "chain", "close"]:
		parts.append(s.stats[k] if s.stats[k] else 0)
	return "|".join(parts)
