extends SceneTree
## Rule checks: godot --headless --path game -s tests/check_rules.gd
## With -- trace FILE it also replays FILE, which tests/trace.js wrote from the web
## prototype, and checks that every state matches.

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
		printerr("%s: got %s, wanted %s" % [what, got, want])


func fight(over: Dictionary, hand: Array) -> Dictionary:
	var s := Rules.new_fight(1)
	s.hand = hand
	s.merge(over, true)
	return s


func _check_rules() -> void:
	same([0, 39, 40, 64, 65, 89, 90, 99].map(Rules.mult), [1, 1, 2, 2, 3, 3, 5, 5], "curve")

	var s: Dictionary = Rules.play(fight({"panic": 85}, ["burst"]), 0)[-1].state
	same([s.panic, s.best], [93, 25], "panic lands before damage")

	s = Rules.play(fight({"panic": 92}, ["burst", "butt", "sedate"]), 0)[-1].state
	same([s.panic, s.crew, s.hand, s.best, s.edge], [50, ["Medic"], ["sedate"], 0, "Medic"], "a break")
	s.panic = 95
	s.hand = ["adren"]
	same(Rules.play(s, 0)[-1].state.status, "lost", "losing both crew")

	s = fight({"panic": 95, "edge": "Medic"}, [])
	same(Rules.forecast(s).breaks, ["Medic"], "whoever acted last breaks")
	same(Rules.forecast(s).damage, 20, "the Stalker uses your multiplier")
	s.block = 9
	same(Rules.forecast(s).damage, 11, "block")

	# Looking ahead never changes the fight, and no card is lost without a break.
	for n in 200:
		s = Rules.new_fight(n)
		while s.status == "play":
			var before := s.duplicate(true)
			var steps := Rules.end_turn(s) if s.hand.is_empty() or not Rules.can_play(s, 0) else Rules.play(s, 0)
			same(s, before, "the given state is unchanged")
			s = steps[-1].state
			var cards: int = s.hand.size() + s.deck.size() + s.discard.size()
			same(cards, 6 * s.crew.size(), "cards in play")


func _check_trace(path: String) -> void:
	var fights: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var states := 0
	for f: Dictionary in fights:
		var s := Rules.new_fight(int(f.seed))
		same(_key(s), f.start, "seed %d, start" % f.seed)
		for move: Dictionary in f.moves:
			s.target = int(move.target)
			var steps := Rules.end_turn(s) if move.card < 0 else Rules.play(s, int(move.card))
			same(steps.map(func(x: Dictionary) -> String: return x.text + _key(x.state)), move.steps, "seed %d" % f.seed)
			s = steps[-1].state
			states += steps.size()
	print("Replayed %d fights and %d states from the web prototype." % [fights.size(), states])


func _key(s: Dictionary) -> String:
	return "|".join([s.status, s.turn, s.health, s.block, s.oxygen, s.panic, s.edge, s.target,
		",".join(s.threats.map(func(t: Dictionary) -> String: return "%s:%d:%d" % [t.id, t.hp, t.step])),
		",".join(s.hand), ",".join(s.deck), ",".join(s.discard), ",".join(s.breaks), s.best, s.peak, s.turns_high])
