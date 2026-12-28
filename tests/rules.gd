extends SceneTree
## Checks the rules one at a time.
##   godot --headless --path . -s tests/rules.gd

var failed := 0
var done := 0


func _init() -> void:
	for m in get_method_list():
		if m.name.begins_with("test_"):
			call(m.name)
	print("%d checks, %d failed" % [done, failed])
	quit(1 if failed else 0)


func same(got: Variant, want: Variant, what: String) -> void:
	done += 1
	if got != want:
		failed += 1
		printerr("%s: got %s, wanted %s" % [what, got, want])


## A fight against these threats, with one card in each hand place.
func fight(threats: Array, hands: Dictionary, panic := 30) -> Run:
	var crew := hands.keys()
	for who: String in Book.CREW:
		if crew.size() < 3 and not who in crew:
			crew.append(who)
	var r := Run.begin(crew, 0, 7)
	r.doors = [{"threats": threats, "prize": "part"}]
	r.enter(0)
	for t: Dictionary in r.threats:
		t.hp = 100
		t.max = 100
		t.step = 0
	for who: String in hands:
		for i in hands[who].size():
			r.cards[who][i] = hands[who][i]
		r.hand[who] = [0, 1]
	r.panic = panic
	return r


func test_fear_comes_before_the_hit() -> void:
	var r := fight(["crawler"], {"Marine": [["shotgun"]]}, 55)
	r.play("Marine", 0, 0)
	same(r.panic, 66, "panic goes up")
	same(r.threats[0].hp, 100 - 9 * 4, "and the hit uses the new multiplier")
	same(r.edge, "Marine", "whoever acted is on edge")


func test_five_equal_parts() -> void:
	var r := fight(["crawler"], {})
	same([0, 19, 20, 40, 60, 80, 99].map(func(p: int) -> int: return r.times(p)), [1, 1, 2, 3, 4, 5, 5], "multiplier")


func test_welding_adds_up() -> void:
	var w := Book.sum(["shotgun", "flare", "brace"])
	same([w.hit, w.fear, w.guard, w.all], [12, 17, 14, true], "a weld is the sum of its parts")
	same(Book.title(["shotgun", "flare"]), "Burning Shotgun", "and is named after both")


func test_breaking() -> void:
	var r := fight(["crawler"], {"Marine": [["shotgun"]]}, 95)
	r.play("Marine", 0, 0)
	same(r.threats[0].hp, 100 - 9 * 5, "the last shot still lands")
	same([r.panic, r.lost, r.cards.has("Marine")], [50, ["Marine"], false], "then they are gone")
	same(r.stage, Run.FIGHT, "and the fight goes on")


func test_a_card_that_calms_can_save_you() -> void:
	var r := fight(["crawler"], {"Marine": [["shotgun", "brace"]], "Medic": [["defib", "sedate"]]}, 97)
	r.play("Medic", 0, 0)
	same(r.lost, [], "a card is finished before anyone breaks")
	same(r.panic, 97 + 6 - 13, "panic after both parts")


func test_the_android() -> void:
	var r := fight(["crawler"], {"Marine": [["butt"]], "Android": [["servo"]]}, 90)
	r.play("Marine", 0, 0)
	r.play("Android", 0, 0)
	same(r.threats[0].hp, 100 - 2 * 5 - 8, "is never multiplied")
	same(r.edge, "Marine", "and is never on edge")
	r.cards.erase("Medic")
	r.panic = 99
	r._panic(10)
	r._check()
	same(r.stage, Run.LOST, "and can't go on alone")


func test_machines_keep_working() -> void:
	var r := fight(["bloom"], {"Engineer": [["turret"]]}, 90)
	r.play("Engineer", 0, 0)
	same(r.threats[0].hp, 100, "nothing yet")
	r.end_turn()
	r.end_turn()
	same(r.threats[0].hp, 100 - 4 * 2, "once at the end of each turn, never multiplied")


func test_guard_and_what_goes_through_it() -> void:
	var r := fight(["crawler"], {"Marine": [["brace"]]})
	r.play("Marine", 0, 0)
	r.end_turn()
	same(r.panic, 31, "guard stops a claw")
	same(r.guard, 0, "and is gone by the next turn")
	r = fight(["screamer"], {"Marine": [["brace"]]})
	r.play("Marine", 0, 0)
	r.end_turn()
	same(r.panic, 31 + roundi(6 * Book.LEVELS[0].fear), "but not a scream")


func test_the_stalker_hunts() -> void:
	var r := fight(["stalker"], {}, 30)
	var calm: int = r.move(r.threats[0]).fear
	r.panic = 85
	same(r.move(r.threats[0]).fear, calm / 2 * 5, "your multiplier is its multiplier")


func test_kills() -> void:
	var r := fight(["crawler", "crawler"], {"Marine": [["flare"]]}, 30)
	r.threats[0].hp = 1
	r.play("Marine", 0, 1)
	same(r.panic, 35 - Book.RELIEF, "a kill calms you")
	r.threats[1].hp = 1
	r.hand.Marine = [0, -1]
	r.play("Marine", 0, 0)
	same([r.stage, r.room, r.prize.size()], [Run.PRIZE, 1, 3], "and the last one clears the room")


func test_relics() -> void:
	var r := fight(["crawler"], {"Marine": [["shotgun"]]}, 95)
	r.relics = ["redline"]
	r.play("Marine", 0, 0)
	same([r.panic, r.lost], [106, []], "Red Line")
	r = fight(["crawler"], {"Medic": [["sedate"], ["rivet"]]}, 85)
	r.relics = ["steady"]
	r.play("Medic", 0, 0)
	r.play("Medic", 1, 0)
	same(r.threats[0].hp, 100 - 5 * 5, "Steady Nerve")
	r = fight(["crawler", "crawler"], {"Marine": [["breach"]]}, 90)
	r.panic = 70
	r.relics = ["spill"]
	r.threats[0].hp = 10
	r.play("Marine", 0, 0)
	same(r.threats[1].hp, 100 - (12 * 5 - 10), "Spillover")


func test_looking_ahead_changes_nothing() -> void:
	var r := fight(["stalker", "bloom"], {"Marine": [["shotgun"]]}, 60)
	var before := var_to_str(r.save())
	var later := r.ahead()
	same(var_to_str(r.save()), before, "a look ahead leaves the run alone")
	r.end_turn()
	same(var_to_str(r.save()), var_to_str(later.save()), "and is always right")


func test_every_run_ends() -> void:
	# Cards at random, for a few hundred runs: nothing may stick, and panic must stay on the bar.
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for n in 300:
		var crew := Book.CREW.keys()
		crew.remove_at(n % 4)
		var r := Run.begin(crew, n % 4, n)
		var steps := 0
		while r.stage != Run.WON and r.stage != Run.LOST and steps < 2000:
			steps += 1
			match r.stage:
				Run.DOORS: r.enter(luck.randi() % r.doors.size())
				Run.PRIZE:
					if r.prize.is_empty(): r.breathe()
					elif Book.RELICS.has(r.prize[0]): r.take(r.prize[0])
					else: r.weld(r.prize[0], luck.randi() % 4)
				Run.FIGHT:
					var who: String = r.cards.keys()[luck.randi() % r.cards.size()]
					var slot := luck.randi() % 2
					if slot < r.hand[who].size() and r.hand[who][slot] >= 0:
						r.play(who, slot, luck.randi() % r.threats.size())
					elif luck.randf() < 0.3:
						r.end_turn()
			if r.panic < 0 or r.panic >= r.limit():
				same(r.panic, "0 to the limit", "panic in run %d" % n)
				return
		if steps >= 2000:
			same(steps, "fewer", "steps in run %d" % n)
	done += 1
