extends SceneTree
## Rule checks: godot --headless --path game -s tests/rules.gd
## They include 400 whole runs that have to go exactly as they did when they were recorded.
## After a change to the rules that is meant, add -- record to record them again.

const CREW := ["Marine", "Medic", "Engineer"]
const RECORDED := "res://tests/runs.txt"
var failed := 0


func _init() -> void:
	_check_rules()
	_check_runs()
	print("All rule checks passed." if failed == 0 else "%d checks failed." % failed)
	quit(1 if failed else 0)


func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failed += 1
		if failed < 8:
			printerr("%s:\n  got    %s\n  wanted %s" % [what, got, want])


func foe(id: String, over := {}) -> Dictionary:
	var t := {"id": id, "hp": 100, "max": 100, "power": 1, "fright": 0, "step": 0, "phase": 1, "heard": 0, "shell": 0, "charge": 0, "guard": 1.0, "mark": 0, "holds": "", "stunned": false, "turned": false, "fled": false}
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
	# The others pick up two of the cards of whoever breaks, and pick them up again after the next break.
	s = last(Rules.play(fight({"panic": 95}, ["burst"]), 0))
	same([s.cards.slice(-2), s.deck.slice(-2)], [["burst@Medic", "shotgun@Engineer"], ["burst@Medic", "shotgun@Engineer"]], "picked up")
	same([Data.CARDS["burst@Medic"].damage, Data.CARDS["burst@Medic"].crew], [Data.CARDS.burst.damage, "Medic"], "the same card in other hands")
	s.merge({"panic": 95, "hand": ["adren"]}, true)
	s = last(Rules.play(s, 0))
	same([s.crew, s.cards.slice(-3)], [["Engineer"], ["burst@Engineer", "sedate@Engineer", "dress@Engineer"]], "picked up again")
	# With someone lost there can be too few cards: those played this turn come back once.
	var few := {"crew": ["Medic", "Engineer"], "deck": [], "discard": [], "played": ["sedate", "turret"]}
	s = fight(few, ["adren", "adren"])
	same(Rules.draws(s, "adren"), 2, "enough to draw")
	s = last(Rules.play(s, 0))
	s.hand.sort()
	same([s.hand, s.played, Rules.draws(s, "adren")], [["adren", "sedate", "turret"], ["adren"], 0], "drawing what was played")
	s = last(Rules.play(s, 0))
	same(s.hand.size(), 2, "only once a turn")
	_check_cards()
	_check_tension()
	_check_run()
	_check_goals()
	# Every card, relic, rest, threat and attack mark has its picture.
	for id: String in Data.CARDS.keys() + Data.RELICS.keys() + Data.RESTS.keys() + Data.UPGRADES.keys() + ["bandage"]:
		same(ResourceLoader.exists("res://art/card-%s.png" % Data.plain(id)), true, "picture of " + id)
	for id: String in ["relic", "scrap", "heal", "air"]:
		same(ResourceLoader.exists("res://art/egg-%s.png" % id) and ResourceLoader.exists("res://art/mark-haul-%s.png" % id), true, "picture of an egg with " + id)
	for id: String in Threat.POSED:
		for pose: String in ["hit", "hurt"]:
			same(ResourceLoader.exists("res://art/%s-%s.png" % [id, pose]), true, id + " " + pose)
	for id: String in Data.THREATS:
		same(ResourceLoader.exists("res://art/%s.png" % id), true, "picture of " + id)
		same(ResourceLoader.exists("res://sounds/%s.wav" % id), true, "sound of " + id)


func _check_goals() -> void:
	var seen: Array = []
	for u: Dictionary in Data.UNLOCKS:
		for table: Dictionary in [Data.CARDS, Data.RELICS, Data.SIGNALS]:
			if table.has(u.id):
				same(table[u.id].get("extra", false), true, u.id + " is locked at first")
		same(Words.prize(u.id).name != "", true, u.id + " has a name")
		same(not u.has("after") or u.after in seen, true, u.id + " comes after its own goal")
		same(Rules.earned(fight({}, []), u.id), false, u.id + " takes some doing")
		seen.append(u.id)
	var extras := func(table: Dictionary) -> Array: return table.keys().filter(func(id: String) -> bool: return table[id].get("extra", false) and Data.plain(id) == id)
	for id: String in extras.call(Data.CARDS) + extras.call(Data.RELICS) + extras.call(Data.SIGNALS):
		same(id in seen, true, id + " can be earned")
	for id: String in Data.SUITS:
		same(ResourceLoader.exists("res://art/%s-b.png" % Data.SUITS[id].crew), true, "picture of " + id)
	same(Rules.earned(fight({"stats": Rules.new_run(1, CREW).stats.merged({"best": 60}, true)}, []), "spill"), true, "a goal reached")
	# The relics that only goals bring.
	var egg := func(over := {}) -> Dictionary: return foe("egg", over)
	var s := last(Rules.end_turn(fight({"relics": ["slowburn"], "panic": 60, "threats": [egg.call()]}, [])))
	same(s.threats[0].hp, 97, "Slow Burn")
	s = last(Rules.end_turn(fight({"relics": ["held"], "panic": 0, "health": 40, "threats": [foe("crawler")]}, ["burst", "sedate", "flare"])))
	var bare := last(Rules.end_turn(fight({"panic": 0, "health": 40, "threats": [foe("crawler")]}, ["burst", "sedate", "flare"])))
	same(s.health - bare.health, mini(6, 40 - bare.health), "Held Breath")
	s = last(Rules.end_turn(fight({"relics": ["barbs"], "block": 99, "threats": [foe("crawler")]}, [])))
	same(s.threats[0].hp, 92, "Barbed Plate")
	s = last(Rules.play(fight({"relics": ["crowbar"], "panic": 0, "threats": [egg.call()]}, ["burst"]), 0))
	same(s.threats[0].hp, 100 - Data.CARDS.burst.damage * 2, "Crowbar")
	s = last(Rules.play(fight({"relics": ["scav"], "panic": 0, "health": 20, "threats": [foe("crawler", {"step": 2, "charge": 1})]}, ["burst"]), 0))
	same([s.threats[0].stunned, s.health], [true, 23], "Scavenger")
	s = fight({"relics": ["echo"], "panic": 0, "oxygen": 9, "threats": [foe("crawler")], "deck": ["brace", "brace", "brace"]}, ["shotgun", "shotgun", "burst"])
	s = last(Rules.play(s, 2))
	var before: int = s.hand.size()
	s = last(Rules.play(s, 0))
	s = last(Rules.play(s, 0))
	same([before, s.hand.size()], [2, 1], "Echo, once a turn")
	# The first fight goes the same way for everyone, and ends in a kill at x5.
	s = Rules.lesson()
	var times: Array = []
	for id: String in Rules.LESSON:
		same(Rules.lesson_card(s), id, "the next card")
		s = last(Rules.play(s, s.hand.find(id)))
		times.append(Rules.curve(s.panic))
	same([s.status, times, s.panic, s.stats.breaks], ["cleared", [3, 3, 5], 96, []], "the first fight")
	# The same ship for everyone, and another one tomorrow.
	same(Rules.daily(20000), Rules.daily(20000), "today's ship")
	same(Rules.daily(20000).map != Rules.daily(20001).map, true, "tomorrow's ship")
	same(range(4).map(func(i: int) -> int: return Rules.daily(20000 + i).crew.size()), [3, 3, 3, 3], "its crew")
	s = fight({"floor": 2, "at": [3, 0], "kills": 4, "status": "lost"}, [])
	same(Rules.total(s), (Data.ROWS.size() + 3) * Data.DAILY.room + Data.DAILY.boss + 4 * Data.DAILY.kill, "its score")


## One check for each thing only some cards do.
func _check_cards() -> void:
	var big := func(over := {}) -> Dictionary: return foe("crawler", over)
	var hurts := func(id: String, over: Dictionary, target := {}) -> int:
		var x := fight({"panic": 0, "threats": [big.call(target)]}.merged(over, true), [id])
		return x.threats[0].hp - last(Rules.play(x, 0)).threats[0].hp
	same([hurts.call("firing", {}), hurts.call("firing", {"chain": 3})], [4, 10], "more for each card played")
	same([hurts.call("arc", {"panic": 60}), hurts.call("arc", {"panic": 60, "devices": ["vent", "vent"]})], [3, 9], "more for each device")
	same([hurts.call("cornered", {}), hurts.call("cornered", {"health": 20})], [4, 9], "more when hurt")
	same([hurts.call("finish", {}), hurts.call("finish", {}, {"hp": 50})], [5, 10], "double at half health")
	same([hurts.call("drillarm", {}, {"shell": 30}), hurts.call("rivet", {}, {"shell": 30})], [9, 0], "through a shell")
	var s := last(Rules.play(fight({"panic": 0, "threats": [big.call({"step": 2, "charge": 12})]}, ["shock"]), 0))
	same([s.threats[0].stunned, s.threats[0].hp], [true, 96], "breaks attacks three times as well")
	s = last(Rules.play(fight({"panic": 0, "threats": [big.call()]}, ["weak", "rivet"]), 0))
	s = last(Rules.play(s, 0))
	same([s.threats[0].hp, last(Rules.end_turn(s)).threats[0].mark], [89, 0], "a weak spot, for one turn")
	s = fight({"panic": 0, "threats": [big.call(), foe("egg", {"step": 3})]}, ["decoy", "decoy"])
	s.oxygen = 4
	s = last(Rules.play(s, 0))
	same(Rules.forecast(s).damage, 0, "a decoy")
	s.target = 1
	s = last(Rules.end_turn(last(Rules.play(s, 0))))
	same([s.threats[1].id, Rules.move(s.threats[1]).hatch], ["egg", true], "an egg waits a turn")
	# A Distress Call stuns everything, once a fight. A Scream breaks attacks on all sides.
	s = fight({"panic": 40, "threats": [big.call({"step": 2, "charge": 18}), foe("screamer")]}, ["distress"])
	same([Rules.aims("distress"), Rules.aims("decoy")], [false, true], "nothing to aim at")
	s = last(Rules.play(s, 0))
	same([s.panic, s.spent, s.threats.map(func(t: Dictionary) -> bool: return t.stunned), Rules.forecast(s).damage, Rules.forecast(s).panic], [70, ["distress"], [true, true], 0, 70], "a distress call")
	s = last(Rules.play(fight({"panic": 95, "threats": [big.call()]}, ["distress"]), 0))
	same([s.crew.has("Medic"), s.threats[0].stunned], [false, false], "a distress call that breaks its caller")
	s = last(Rules.play(fight({"panic": 0, "threats": [big.call({"step": 2, "charge": 10}), big.call({"step": 2, "charge": 11})]}, ["scream"]), 0))
	same(s.threats.map(func(t: Dictionary) -> Array: return [t.hp, t.charge, t.stunned]), [[98, 0, true], [98, 1, false]], "a scream")
	s = last(Rules.play(fight({"panic": 0, "threats": [big.call()]}, ["o2"]), 0))
	same([s.oxygen, last(Rules.end_turn(s)).oxygen], [2, 5], "an oxygen tank")
	s = Rules.new_run(1, CREW)
	s.cards += ["scream", "radio", "o2"]
	same(Words.payslip({"pot": {"fight": 3, "close": 2, "break": 1}}), [["Attack broken", 1], ["Close call", 2], ["Room cleared", 3]], "a payslip")
	same(Data.SCRAP.keys().filter(func(id: String) -> bool: return not id in Words.PAID_FOR), ["over", "per", "most", "vault"], "everything that pays has a name")
	same(["distress", "fireball"].map(func(id: String) -> bool: return Rules.can_weld(s, id)), [true, true], "what they weld into")
	s.cards.erase("radio")
	same(["radio", "scream", "breach"].map(func(id: String) -> bool: return Rules.completes(s, id)), [true, false, false], "the missing half")
	var found := range(400).filter(func(i: int) -> bool:
		s.seed = i * 7919
		return Rules.found_cards(s).any(func(o: Dictionary) -> bool: return o.id == "radio")).size()
	same(found > 140 and found < 230, true, "found more often: %d in 400" % found)
	s = last(Rules.play(fight({"panic": 0, "health": 2, "threats": [big.call()]}, ["grit", "cry", "numb"]), 0))
	same([s.health, s.status], [1, "play"], "never your last health")
	s.panic = 40
	s = last(Rules.play(s, 0))
	s = last(Rules.play(s, 0))
	same([s.oxygen, s.panic, s.block], [3, 55, 9], "air and numbness")
	s = last(Rules.end_turn(fight({"panic": 0, "devices": ["scrubber"], "threats": [big.call()]}, [])))
	same(s.oxygen, 4, "an air scrubber")
	for id: String in Data.CARDS:
		if id.ends_with("+"):
			var usual: Dictionary = Data.CARDS[id.trim_suffix("+")].duplicate(true)
			usual.merge({"rare": true, "core": false}, true)
			same(Data.CARDS[id] == usual, false, "%s is better" % id)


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
	# Rooms with a rule of their own.
	var at := func(type: String, over: Dictionary, hand: Array) -> Dictionary:
		var x := fight(over, hand)
		x.map = [[{"type": type, "to": [0]}.merged(over.get("room", {}))]]
		x.at = [0, 0]
		return x
	s = last(Rules.end_turn(at.call("fight", {"room": {"hazard": "steam"}, "panic": 50, "threats": [foe("egg")]}, [])))
	same(s.panic, 58, "steam")
	s = last(Rules.end_turn(at.call("fight", {"room": {"hazard": "cold"}, "panic": 50, "threats": [foe("egg")]}, [])))
	same(s.panic, 38, "cold")
	s = last(Rules.play(at.call("fight", {"room": {"hazard": "thin"}, "oxygen": 2, "threats": [foe("egg", {"hp": 1}), foe("egg")]}, ["burst"]), 0))
	same([s.oxygen, last(Rules.end_turn(s)).oxygen], [3, 2], "thin air")
	s = last(Rules.play(at.call("fight", {"room": {"hazard": "fuel"}, "panic": 60, "threats": [foe("stalker"), foe("egg")]}, ["shotgun"]), 0))
	same([s.threats[0].hp, s.threats[1].hp], [67, 94], "fuel")
	s = last(Rules.end_turn(at.call("fight", {"room": {"hazard": "breach"}, "turn": 4, "threats": [foe("egg")]}, [])))
	same(s.health, 36, "a hull breach")
	s = at.call("nest", {"threats": [foe("egg", {"step": 2}), foe("egg", {"hp": 0})]}, [])
	for _i in 2:
		s = last(Rules.end_turn(s))
	same(s.threats.map(func(t: Dictionary) -> String: return t.id), ["hatchling", "egg"], "an egg hatches")
	# A nest is a raid: take prizes out of the eggs, and get out in time.
	s = Turn.start_fight(at.call("nest", {}, []), [])
	var holds: Array = s.threats.map(func(t: Dictionary) -> String: return t.holds)
	holds.sort()
	same([holds, Rules.matron_in(s), Rules.can_leave(s)], [["air", "heal", "relic", "scrap", "scrap", "scrap"], 5, true], "a nest")
	var clutch := [foe("egg", {"hp": 1, "holds": "scrap"}), foe("egg", {"hp": 1, "holds": "air"}), foe("egg", {"hp": 1, "holds": "heal"}), foe("egg", {"holds": "relic"})]
	s = last(Rules.play(at.call("nest", {"health": 20, "threats": clutch}, ["flare"]), 0))
	same([s.haul, s.oxygen, s.health, s.kills, s.pot], [["scrap", "air", "heal"], 4, 28, 0, {"egg": 4}], "prizes out of eggs")
	same(Rules.offers(last(Rules.leave(s))), [], "no relic, no choice")
	s.haul.append("relic")
	s = last(Rules.leave(s))
	same([s.status, s.out, s.scrap, s.health, Rules.offers(s).size()], ["cleared", "left", 4, 28, 3], "getting out")
	s = last(Rules.leave(at.call("nest", {"health": 1, "last": true}, [])))
	same([s.status, s.last, s.pot], ["cleared", false, {}], "getting out on the last breath")
	s = at.call("nest", {"turn": 5, "threats": [foe("egg", {"step": 0})]}, [])
	same([Rules.forecast(s).driven, Rules.forecast(s).damage], [true, Data.NEST.blow], "she is nearly back")
	s = last(Rules.end_turn(s))
	same([s.status, s.out, s.health], ["cleared", "driven", 40 - Data.NEST.blow], "she is back")
	same([Rules.can_leave(fight({}, [])), Rules.leave(fight({}, []))], [false, []], "no way out of a corridor")
	# Bosses: a rule each, and a second form at half health.
	s = last(Rules.end_turn(at.call("bridge", {"room": {"threats": ["matron"]}, "threats": [foe("matron", {"step": 1})]}, [])))
	same(s.threats.map(func(t: Dictionary) -> String: return t.id), ["matron", "egg"], "the Matron lays")
	s = last(Rules.play(at.call("bridge", {"room": {"threats": ["choir"]}, "panic": 0, "threats": [foe("choir", {"hp": 53})]}, ["burst", "brace"]), 1))
	same([s.threats[0].heard, Rules.move(s.threats[0]).damage], [1, 7], "the Choir listens")
	s = last(Rules.play(s, 0))
	same([s.threats.size(), s.threats[0].phase, s.kills, Rules.forecast(s).damage], [3, 2, 0, 0], "the Choir splits")
	same(Rules.move(last(Rules.end_turn(s)).threats[0]).name, "Discord", "its second form starts from the top")
	s = last(Rules.end_turn(at.call("bridge", {"room": {"threats": ["captain"]}, "threats": [foe("captain")], "turn": 1}, [])))
	same([s.barred, Rules.cost(s, "sedate"), Rules.cost(s, "burst")], ["Medic", 2, 1], "the Captain's orders")
	# What carries over into the next run.
	s = Rules.new_run(1, CREW, 1, [], "vest")
	same([s.upgrades, s.max, s.health], [["vest"], 50, 50], "carried over")
	s.relics = ["ice", "tags", "skin"]
	same(Rules.keepsakes(s), ["skin", "tags", "ice"], "something else next time")
	same(Rules.keepsakes(Rules.new_run(1, CREW)).size(), 3, "always three")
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
	same([s.pot, s.scrap], [{"fight": Data.SCRAP.fight, "savings": 3}, 43 + Data.SCRAP.fight], "pay")
	s = last(Rules.play(fight({"panic": 80, "threats": [foe("crawler", {"hp": 5})]}, ["shotgun"]), 0))
	same(s.pot, {"overkill": 1, "fight": Data.SCRAP.fight}, "overkill pays")
	# The Trader.
	s = fight({"status": "map"}, [])
	while not s.shop:
		s = Rules.take(Rules.enter(s, Rules.exits(s)[0][1]), {}) if Rules.exits(s)[0][0] != 3 else Rules.enter(s, 0)
	same(s.shop.items.map(func(o: Dictionary) -> String: return o.kind), ["card", "card", "weld", "relic", "upgrade", "heal", "remove"], "on the shelves")
	s.merge({"scrap": 10, "health": 10}, true)
	var relic := Shop.buy(s, 3)
	same([relic.scrap, relic.next, relic.relics.size(), relic.shop.items[3].sold], [0, s.base + (Data.PRICES.relic - 10) * Data.PRICES.nerve, 1, true], "paying with nerve")
	same(Shop.refusal(relic, relic.shop.items[3]), "Sold", "sold once")
	same([Shop.buy(s, 5).health, Shop.buy(s, 5).scrap], [10 + Data.PRICES.bandage, 10 - Data.PRICES.heal], "bandages")
	same(Shop.buy(s, 6, "flare").cards.has("flare"), false, "a card lost")
	var again := Shop.reroll(s)
	same([again.scrap, Shop.reroll_price(again), again.shop.items.slice(4) == s.shop.items.slice(4)], [8, 3, true], "a reroll")
	same(Shop.price(s.merged({"upgrades": ["deal"]}, true), s.shop.items[3]), ceili(Data.PRICES.relic * 0.75), "Old Friends")
	# Three decks. The lift heals and forgets what a rest changed on the last one.
	s = Rules.new_run(5, CREW)
	s.merge({"at": [8, 0], "status": "cleared", "health": 20, "base": 65, "rush": 1}, true)
	s = Rules.take(s, {})
	same([s.floor, s.at, s.path, s.base, s.rush, s.health, s.status], [2, [], [], 40, 0, 32, "map"], "the lift")
	same(s.map[8][0].threats, ["choir"], "the second boss")
	for floor in [1, 3]:
		s = fight({"floor": floor, "at": [8, 0], "threats": [foe("captain", {"hp": 1})]}, ["burst"])
		same(last(Rules.play(s, 0)).status, "won" if floor == 3 else "cleared", "deck %d ends" % floor)


func _check_runs() -> void:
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
			if i % 2 and s.turns < 250:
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
					if Rules.can_leave(s) and rand.call(9) == 0:
						card = -1
						steps = Rules.leave(s)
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
		",".join(s.threats.map(func(t: Dictionary) -> String: return "%s:%s:%d:%d:%d:%d:%d:%d:%s:%s" % [t.id, t.holds, t.hp, t.step, t.shell, t.charge, t.phase, t.heard, t.stunned, t.fled])),
		s.floor, s.max, s.scrap, s.pushed, s.caught, s.saved, s.last, s.barred, s.out, ",".join(s.haul)]
	for k: String in ["crew", "hand", "deck", "discard", "played", "spent", "devices", "cards", "relics", "upgrades", "path"]:
		parts.append(",".join(s[k]))
	parts.append(",".join(s.stats.breaks))
	for k: String in ["best", "bestName", "peak", "turnsHigh", "turnsLow", "multi", "team", "chain", "close", "broken"]:
		parts.append(s.stats[k] if s.stats[k] else 0)
	return "|".join(parts)
