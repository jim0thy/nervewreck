extends SceneTree
## Rule checks: godot --headless --path game -s tests/check_rules.gd
## With -- trace FILE it also replays FILE, which tests/trace.js wrote from the web
## version, and checks that every state, step, offer and forecast matches.

const CREW := ["Marine", "Medic", "Engineer"]
var failed := 0


func _init() -> void:
	_check_rules()
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "trace":
		_check_trace(args[1])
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
	same([s.panic, s.stats.best], [93, Rules.CARDS.burst.damage * 5], "panic lands before damage")
	s = last(Rules.play(fight({"panic": 95}, ["burst", "sedate", "flare"]), 0))
	same([s.panic, s.crew, s.hand], [50, ["Medic", "Engineer"], ["sedate"]], "a break")
	s = last(Rules.play(fight({"panic": 95, "crew": ["Medic", "Android"]}, ["adren"], ["Marine", "Medic", "Android"]), 0))
	same(s.status, "lost", "only the Android is left")
	same(Rules.forecast(fight({"panic": 95, "threats": [foe("stalker")]}, [])).damage, 20, "the Stalker uses your multiplier")
	s = last(Rules.end_turn(fight({"panic": 92, "threats": [foe("stalker")]}, [])))
	same([s.oxygen, s.called], [4, true], "close call")
	for u: Dictionary in Rules.UNLOCKS:
		same((Rules.CARDS if Rules.CARDS.has(u.id) else Rules.RELICS)[u.id].has("extra"), true, u.id + " is locked at first")
	# Every card, relic, rest, threat and attack mark has its picture.
	for id: String in Rules.CARDS.keys() + Rules.RELICS.keys() + Rules.RESTS.keys():
		same(ResourceLoader.exists("res://art/card-%s.png" % id.trim_suffix("+")), true, "picture of " + id)
	for id: String in Rules.THREATS:
		same(ResourceLoader.exists("res://art/%s-cold.png" % id) and ResourceLoader.exists("res://art/%s-alarm.png" % id), true, "picture of " + id)
		same(ResourceLoader.exists("res://sounds/%s.wav" % id), true, "sound of " + id)


func _check_trace(path: String) -> void:
	var states := 0
	var runs: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	for run: Dictionary in runs:
		var s := Rules.new_run(int(run.seed), run.crew, int(run.level), run.extra)
		s.health = int(run.get("health", s.health))
		var name := "seed %d" % run.seed
		same(_flat(s.map), run.map, name + ", map")
		same(_key(s), run.start, name + ", start")
		for i: int in run.moves.size():
			var m: Dictionary = run.moves[i]
			var n := int(m.n)
			var was := failed
			var before: Dictionary
			match m.do:
				"enter":
					before = s
					s = Rules.enter(s, n)
					same(_key(s), m.key, name + ", enter")
				"take":
					var list := Rules.offers(s)
					same(_flat(list), m.offers, name + ", offers")
					s = Rules.take(s, list[n] if n >= 0 else {})
					same(_key(s), m.key, name + ", take")
				"play":
					s.target = int(m.target)
					var held := s.duplicate(true)
					var f := Rules.forecast(s)
					same("|".join([f.damage, f.panic, f.dead, f.clears, ",".join(f.breaks), f.close]), m.forecast, name + ", forecast")
					var steps := Rules.end_turn(s) if n < 0 else Rules.play(s, n)
					same(s, held, name + ", the given state is unchanged")
					same(steps.map(_step), m.steps, name + ", steps")
					s = steps[-1].state
					states += steps.size()
					s.health = int(m.get("health", s.health))
			same(",".join(Rules.UNLOCKS.map(func(u: Dictionary) -> String: return u.id).filter(func(id: String) -> bool: return Rules.earned(s, id))), m.goals, name + ", goals")
			states += 1
			if failed > was:
				break
	print("Replayed %d runs and %d states from the web version." % [runs.size(), states])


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
