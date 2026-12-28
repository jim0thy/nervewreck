class_name Run
## One run, from the first door to the Captain. All the rules are here, with no drawing or sound.
##
## Panic is the only number that matters. Playing cards raises it, threats raise it, and it
## multiplies your damage. At the limit, whoever acted last breaks and is gone for the run,
## and panic falls back to 50. With nobody left who can feel fear, the run is over.
##
## Anything that happens in a fight is added to `events`, so the screen can play it back.

enum { DOORS, FIGHT, PRIZE, WON, LOST }

const SAVED := ["seed", "level", "stage", "room", "panic", "started", "cards", "relics", "edge", "lost", "doors",
	"prize", "threats", "deck", "hand", "spent", "working", "guard", "turn", "played", "held", "best", "seconds"]

var seed := 0
var level := 0
var stage := DOORS
var room := 0 ## how many rooms are behind you
var panic := Book.START
var started: Array = [] ## the three who came aboard
var cards := {} ## for each crew member still here, their four cards, and each card is a list of parts
var relics: Array = []
var edge := "" ## who breaks at the limit: the last one to act who can
var lost: Array = []
var doors: Array = [] ## [{threats, prize}, ...]
var prize: Array = [] ## what you can choose from: part or relic ids

var threats: Array = [] ## [{id, hp, max, shell, step}, ...]
var deck := {} ## for each crew member, the cards still to come, as places in `cards`
var hand := {} ## two places each, with -1 for a card that has been played
var spent := {}
var working: Array = [] ## the Engineer's machines in this fight, as lists of parts
var guard := 0
var turn := 0
var played := 0 ## cards played this turn
var held := 0 ## the highest multiplier this turn, for Steady Nerve

var best := 0 ## the biggest hit
var seconds := 0.0
var events: Array = []


static func begin(crew: Array, at_level: int, from_seed: int) -> Run:
	var r := Run.new()
	r.seed = from_seed
	r.level = at_level
	r.started = crew.duplicate()
	for who: String in crew:
		r.cards[who] = Book.starters(who).map(func(id: String) -> Array: return [id])
	r.edge = r.nervous()[0]
	r._open_doors()
	return r


# Saving, and looking ahead.

func save() -> Dictionary:
	var d := {}
	for key: String in SAVED:
		var value: Variant = get(key)
		d[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return d


static func from(d: Dictionary) -> Run:
	var r := Run.new()
	for key: String in SAVED:
		if not d.has(key):
			return null # saved by a different version
		r.set(key, d[key])
	return r


func copy() -> Run:
	return from(save())


# What is true now.

func has(relic: String) -> bool:
	return relic in relics


## The crew who can break.
func nervous() -> Array:
	return cards.keys().filter(func(who: String) -> bool: return not Book.CREW[who].has("numb"))


func limit() -> int:
	return 120 if has("redline") else Book.LIMIT


func times(at := panic) -> int:
	return maxi(_step(at), held) + (lost.size() if has("tags") else 0)


func _step(at: int) -> int:
	return 5 if has("ice") and at < Book.PART else mini(at / Book.PART, 4) + 1


func living() -> Array:
	return threats.filter(func(t: Dictionary) -> bool: return t.hp > 0)


func card(who: String, slot: int) -> Array:
	var place: int = hand[who][slot]
	return cards[who][place] if place >= 0 else []


## What a card does if it is played now: its sum, with the hit as it will land.
func worth(who: String, parts: Array) -> Dictionary:
	var w := Book.sum(parts)
	w.base = w.hit
	w.times = 1 if Book.CREW[who].has("cold") else times(panic + w.fear)
	w.hit *= w.times
	return w


## What a threat does next, with the fear it adds when your multiplier is `by`.
func move(t: Dictionary, by := times()) -> Dictionary:
	var moves: Array = Book.THREATS[t.id].moves
	var m: Dictionary = moves[t.step % moves.size()].duplicate()
	var fear: float = (m.fear + m.get("grows", 0) * t.step) * (1 + Book.DREAD * (turn - 1))
	m.fear = roundi(fear * Book.LEVELS[level].fear) * (by if m.has("hunts") else 1)
	return m


## This run as it will be after the threats have moved.
func ahead() -> Run:
	var r := copy()
	r.end_turn()
	return r


# The way through the ship.

func _open_doors() -> void:
	stage = DOORS
	doors = []
	if room == Book.ROOMS.size():
		doors = [{"threats": ["captain"], "prize": "out"}]
		return
	for plan: Array in Book.ROOMS[room]:
		var packs: Array = Book.PACKS[plan[0]].filter(func(p: Array) -> bool: return doors.all(func(d: Dictionary) -> bool: return d.threats != p))
		doors.append({"threats": packs[_roll(packs.size())], "prize": plan[1]})


func enter(door: int) -> void:
	var chosen: Dictionary = doors[door]
	doors = [chosen]
	stage = FIGHT
	threats = []
	for id: String in chosen.threats:
		var hp := roundi(Book.THREATS[id].hp * Book.LEVELS[level].hp)
		var twins := threats.filter(func(t: Dictionary) -> bool: return t.id == id).size()
		threats.append({"id": id, "hp": hp, "max": hp, "shell": 0, "step": 0 if id == "bloom" else twins})
	working = [["drone"]] if has("battery") else []
	guard = 0
	turn = 0
	for who: String in cards:
		deck[who] = _shuffled(range(cards[who].size()))
		spent[who] = []
		hand[who] = []
	_start_turn()


## Room cleared. A part is for one crew member, and is welded to one of their cards.
func _win_room() -> void:
	room += 1
	if room > Book.ROOMS.size():
		stage = WON
		return
	match doors[0].prize:
		"part":
			prize = []
			var who := _shuffled(cards.keys())
			for i in 3:
				var pool: Array = Book.of(who[i % who.size()]).filter(func(id: String) -> bool: return not id in prize)
				prize.append(pool[_roll(pool.size())])
		"relic":
			prize = _shuffled(Book.RELICS.keys().filter(func(id: String) -> bool: return not has(id))).slice(0, 3)
		"rest":
			prize = []
	stage = PRIZE


## The panic lost by leaving this room without a part or a relic.
func relief() -> int:
	return Book.REST if doors[0].prize == "rest" else Book.BREATH


func breathe() -> void:
	panic = maxi(0, panic - relief())
	_open_doors()


func weld(id: String, place: int) -> void:
	cards[Book.PARTS[id].crew][place].append(id)
	_open_doors()


func take(relic: String) -> void:
	relics.append(relic)
	_open_doors()


# The fight.

func _start_turn() -> void:
	turn += 1
	played = 0
	held = 0
	if not has("skin"):
		guard = 0
	for who: String in cards:
		hand[who] = []
		while hand[who].size() < Book.HAND:
			if deck[who].is_empty():
				deck[who] = _shuffled(spent[who])
				spent[who] = []
			if deck[who].is_empty():
				break
			hand[who].append(deck[who].pop_back())
	events.append({"kind": "deal"})


func play(who: String, slot: int, target: int) -> void:
	var parts := card(who, slot)
	var place: int = hand[who][slot]
	hand[who][slot] = -1
	played += 1
	if not Book.CREW[who].has("numb"):
		edge = who
	for again in 2 if has("chorus") and played == 3 else 1:
		if again and living().is_empty():
			break
		var w := worth(who, parts)
		if w.fear:
			_panic(w.fear)
		if Book.CREW[who].has("stays"):
			working.append(parts)
			events.append({"kind": "build", "who": who})
		else:
			_act(w, target)
	if not Book.CREW[who].has("stays"):
		spent[who].append(place)
	_check()


## Everything a card or a machine does after its fear.
func _act(w: Dictionary, target: int) -> void:
	if w.hit:
		var at: Array = range(threats.size()) if w.all else [target]
		for i: int in at:
			if threats[i].hp <= 0 and not w.all:
				i = first()
			if i >= 0 and threats[i].hp > 0:
				_hit(i, w)
	if w.guard:
		guard += w.guard
		events.append({"kind": "guard", "amount": w.guard, "guard": guard})
	if w.calm:
		_panic(-w.calm)


## The first threat still alive, or -1.
func first() -> int:
	return threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0)


func _hit(i: int, w: Dictionary) -> void:
	var t: Dictionary = threats[i]
	var amount: int = w.hit
	var soaked := mini(t.shell, amount)
	var over: int = amount - soaked - t.hp
	t.shell -= soaked
	t.hp = maxi(0, t.hp - amount + soaked)
	best = maxi(best, amount)
	events.append({"kind": "hit", "target": i, "base": w.get("base", amount), "times": w.get("times", 1), "amount": amount, "over": over, "hp": t.hp, "shell": t.shell})
	if t.hp > 0:
		return
	_panic(-22 if has("exhale") else -Book.RELIEF)
	if has("spill") and over > 0 and first() >= 0:
		_hit(first(), {"hit": over})


func _panic(change: int) -> void:
	if has("steady"):
		held = maxi(held, _step(panic))
	panic = maxi(0, panic + change)
	events.append({"kind": "panic", "change": change, "panic": panic})


## After every card and every move: has someone broken, and is the room clear?
func _check() -> void:
	if panic >= limit():
		var who := edge
		panic = Book.AFTER_BREAK
		held = 0
		lost.append(who)
		for pile: Dictionary in [cards, deck, hand, spent]:
			pile.erase(who)
		if Book.CREW[who].has("stays"):
			working = working.filter(func(parts: Array) -> bool: return Book.PARTS[parts[0]].crew != who)
		events.append({"kind": "break", "who": who, "panic": panic})
		if nervous().is_empty():
			stage = LOST
			return
		edge = nervous()[0]
	if living().is_empty() and stage == FIGHT:
		_win_room()


## The machines work, then each threat moves.
func end_turn() -> void:
	held = 0
	for who: String in cards:
		spent[who].append_array(hand[who].filter(func(place: int) -> bool: return place >= 0))
		hand[who] = []
	for parts: Array in working.duplicate():
		if living().is_empty():
			break
		var w := Book.sum(parts)
		events.append({"kind": "work", "parts": parts})
		_act(w, first())
	_check()
	var hunted := times() # everything they do is settled by how frightened you are now
	for i in threats.size():
		if stage != FIGHT:
			return
		var t: Dictionary = threats[i]
		if t.hp <= 0:
			continue
		var m := move(t, hunted)
		t.step += 1
		t.shell = m.get("shell", 0)
		var stopped := 0 if m.has("pierces") else mini(guard, m.fear)
		guard -= stopped
		events.append({"kind": "move", "target": i, "name": m.name, "stopped": stopped, "guard": guard, "shell": t.shell})
		if m.fear > stopped:
			_panic(m.fear - stopped)
		_check()
	if stage == FIGHT:
		_start_turn()


# Luck. The seed moves on with every roll, so a saved run always plays out the same way.

func _roll(sides: int) -> int:
	seed = (seed * 1103515245 + 12345) & 0x7fffffff
	return (seed >> 8) % sides


func _shuffled(list: Array) -> Array:
	var a := list.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := _roll(i + 1)
		var kept: Variant = a[i]
		a[i] = a[j]
		a[j] = kept
	return a
