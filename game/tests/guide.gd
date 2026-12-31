extends SceneTree
## Checks of the mission commander, on the real game in a folder of its own:
##   godot --headless --fixed-fps 60 --path game -s tests/guide.gd
## Every lesson has to come when it fits, point at something, read well and stay out of the way of
## what it points at, on every shape of screen. Then a new player's first fight and first rooms.
## With "-- shots FOLDER", on a screen, it also saves a picture of every page.

const CREW := ["Marine", "Medic", "Engineer"]
const SIZES := {"phone": Vector2i(390, 844), "duo": Vector2i(466, 678), "tall": Vector2i(669, 951), "wide": Vector2i(951, 669)}
var failed := 0
var game: Control
var guide: Control
var shots := ""


func _init() -> void:
	_check.call_deferred()


func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failed += 1
		printerr("%s:\n  got    %s\n  wanted %s" % [what, got, want])


## Waits until something is true, for a few seconds at most.
func _until(what: Callable, seconds := 8.0) -> bool:
	var left := int(seconds * 60)
	while not what.call():
		if left <= 0:
			return false
		left -= 1
		await process_frame
	return true


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, false).timeout


func _shot(what: String) -> void:
	if shots:
		await _wait(0.45)
		# Only drawn for the pictures, which is much quicker. It needs --fixed-fps, and would
		# have to go if the game ever used particles on the graphics card.
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [shots, what])
		RenderingServer.render_loop_enabled = false


## The first run whose map has a room like this within reach at the start, standing in front of it.
func _at(like: Callable) -> Array:
	for n in 400:
		var s := Rules.new_run(n, CREW)
		for row: int in s.map.size():
			for lane: int in s.map[row].size():
				if like.call(s.map[row][lane]):
					s.at = [row - 1, 0] if row else []
					s.path = range(row).map(func(_i: int) -> int: return 0)
					return [s, lane]
	return []


func _in(like: Callable) -> Dictionary:
	var found := _at(like)
	return Rules.enter(found[0], found[1])


func _plain(room: Dictionary) -> bool:
	return room.type == "fight" and not room.get("hazard")


## A quiet corridor with one threat in it, about to make a move like this.
func _facing(like: Callable, over := {}) -> Dictionary:
	var s := _in(_plain)
	for id: String in Data.THREATS:
		var t := Turn._threat(s, id)
		for step: int in Data.THREATS[id].moves.size():
			t.step = step
			if like.call(id, Data.THREATS[id].moves[step]):
				t.charge = Rules.move(t).charge
				s.threats = [t]
				s.target = 0
				return s.merged(over, true)
	return {}


## A run in which each lesson fits.
func _case(id: String) -> Dictionary:
	var any := func(_id: String, _m: Dictionary) -> bool: return true
	var claw := func(_id: String, m: Dictionary) -> bool: return m.damage > 5 and not m.panic
	var scare := func(_id: String, m: Dictionary) -> bool: return m.panic > 10
	var has := func(key: String) -> Callable: return func(_id: String, m: Dictionary) -> bool: return m[key]
	match id:
		"last": return _facing(any, {"last": true, "health": 1})
		"dying": return _facing(claw, {"health": 2, "saved": true})
		"breaking": return _facing(scare, {"panic": 97})
		"lost":
			var s := _facing(scare, {"panic": 97})
			return Rules.end_turn(s)[-1].state
		"hello", "oxygen": return _in(_plain)
		"edge":
			var s := Rules.lesson()
			for card: String in ["adren", "burst"]:
				s = Rules.play(s, s.hand.find(card))[-1].state
			return s
		"nest": return _in(func(room: Dictionary) -> bool: return room.type == "nest")
		"boss": return _in(func(room: Dictionary) -> bool: return room.type == "bridge")
		"room": return _in(func(room: Dictionary) -> bool: return room.type == "fight" and room.get("hazard", "") != "")
		"end": return _facing(any, {"oxygen": 0, "hand": ["shotgun"]})
		"runner": return _facing(func(who: String, _m: Dictionary) -> bool: return who == "runner")
		"charge": return _facing(has.call("charge"))
		"panics": return _facing(has.call("panic"))
		"shells": return _facing(has.call("shell"))
		"fears": return _facing(has.call("fear"))
		"hits": return _facing(func(_id: String, m: Dictionary) -> bool: return m.hits > 1)
		"grows": return _facing(has.call("grow"))
		"chokes": return _facing(has.call("choke"))
		"heals": return _facing(has.call("heal"))
		"lays": return _facing(has.call("lay"))
		"block": return _facing(claw, {"hand": ["burst", "brace", "shotgun"]})
		"limit": return _facing(any, {"panic": 70})
		"close": return _facing(claw, {"panic": 92})
		"team", "list": return _facing(any, {"turn": 2})
		"device": return _facing(any, {"devices": ["turret"]})
		"read": return _facing(any, {"turn": 3})
		"map": return Rules.new_run(3, CREW)
		"hazard":
			var found := _at(func(room: Dictionary) -> bool: return room.get("hazard", "") != "")
			for n in 400:
				var s := Rules.new_run(n, CREW)
				if Rules.exits(s).any(func(at: Array) -> bool: return s.map[at[0]][at[1]].get("hazard", "") != ""):
					return s
				if s.map[0].size():
					var on := Rules.take(Rules.enter(s, 0), {})
					if Rules.exits(on).any(func(at: Array) -> bool: return on.map[at[0]][at[1]].get("hazard", "") != ""):
						return on
			return found[0]
		"shop": return _in(func(room: Dictionary) -> bool: return room.type == "shop")
		"prize": return _in(_plain).merged({"status": "cleared"}, true)
		"relic", "weld":
			for n in 400:
				var s := Rules.new_run(n, CREW)
				s.at = [s.map.find_custom(func(row: Array) -> bool: return row.any(func(r: Dictionary) -> bool: return r.type == "salvage")), 0]
				if s.at[0] < 0:
					continue
				s.at[1] = s.map[s.at[0]].find_custom(func(r: Dictionary) -> bool: return r.type == "salvage")
				s.cards += Data.CARDS.keys().filter(func(c: String) -> bool: return Data.CARDS[c].crew in CREW and not Data.CARDS[c].from and Data.plain(c) == c)
				s.status = "salvage"
				if Rules.offers(s).any(func(o: Dictionary) -> bool: return o.kind == id):
					return s
	return {}


func _check() -> void:
	var args := OS.get_cmdline_user_args()
	shots = args[1] if args.size() > 1 and args[0] == "shots" else ""
	RenderingServer.render_loop_enabled = shots == ""
	var mail: GDScript = load("res://cloud.gd")
	mail.folder = "user://check-guide/"
	DirAccess.make_dir_recursive_absolute(mail.folder)
	DirAccess.remove_absolute(mail.folder + "run.dat")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	guide = game.get_node("Guide")
	await _until(func() -> bool: return game._loaded)
	game.seen = true
	await _first()
	var only: Array = Array(args.slice(2)) if shots else []
	for shape: String in (["phone"] if shots and not only else SIZES.keys()):
		root.size = SIZES[shape] * (2 if shots else 1) # pictures are for people
		root.content_scale_size = SIZES[shape]
		await process_frame
		await process_frame
		for id: String in Words.COMMANDER:
			if not only or id in only:
				await _lesson(id, shape)
	DirAccess.remove_absolute(mail.folder + "run.dat")
	print("All commander checks passed." if failed == 0 else "%d checks failed." % failed)
	quit(1 if failed else 0)


## One lesson, with every other one already given.
func _lesson(id: String, shape: String) -> void:
	var what := "%s on a %s" % [id, shape]
	var s := _case(id)
	same(s.is_empty(), false, "A run for " + what)
	if s.is_empty():
		return
	game.started = true
	game.over = false
	guide.up = false
	guide.hide()
	guide.on = true
	guide.heard = Words.COMMANDER.keys().filter(func(other: String) -> bool: return other != id)
	guide._turn = []
	game.fight._drawn = []
	game.sheet.close()
	game.sheet.hide()
	game.show_run(s)
	if not await _until(func() -> bool: return guide.up):
		same("nothing", "the lesson", what)
		return
	same(guide.lesson, id, what)
	var n := 0
	while guide.up:
		n += 1
		await process_frame
		await process_frame
		same(guide._pages[0][1].contains("{"), false, "Words left out of " + what)
		same(guide._lines.size() <= 6, true, "%s runs to %d lines" % [what, guide._lines.size()])
		var shapes: Array = guide._shapes()
		var crew_hidden: bool = guide._pages[0][0] == "crew" and not game.fight.crew.visible
		same(shapes.is_empty() or shapes.any(func(shape: PackedVector2Array) -> bool: return shape.is_empty()), guide._pages[0][0] == "" or crew_hidden, "Something to point at in " + what)
		for outline: PackedVector2Array in shapes:
			same(outline.size() >= 3 and Geometry2D.convex_hull(outline).size() - 1 == outline.size(), true, "A shape with no dents in " + what)
			var middle := Vector2.ZERO
			for p in outline:
				middle += p / outline.size()
			same(guide._covers(middle), false, "He covers what he points at in " + what)
		same(Rect2(Vector2.ZERO, game.size).encloses(guide._box), true, "All of him on the screen in " + what)
		same(game.fight.can_act(), false, "The fight waits for " + what)
		await _shot("%s-%s-%d" % [shape, id, n])
		guide._next.pressed.emit()
	await process_frame
	same([id in guide.heard, guide.up], [true, false], "Once only: " + what)
	# The same again, but doing what he says instead of pressing Next.
	guide.heard.erase(id)
	guide._turn = []
	if not Array(Words.COMMANDER[id][-1][0].split("+", false)).any(func(part: String) -> bool: return part in guide.PRESSED) or not await _until(func() -> bool: return guide.up):
		return
	while guide._pages.size() > 1:
		guide._go_on()
	await process_frame
	await process_frame
	if guide._shapes(true).is_empty(): # no card to play next outside the first fight
		return guide._go_on()
	_press(Vector2(game.size.x / 2, 2), true) # somewhere dark
	_press(Vector2(game.size.x / 2, 2), false)
	same(guide.up, true, "The dark does nothing in " + what)
	var thing: PackedVector2Array = guide._shapes(true)[-1]
	var at: Vector2 = (thing[0] + thing[2]) / 2
	var last: String = Words.COMMANDER[id][-1][0].get_slice("+", Words.COMMANDER[id][-1][0].count("+"))
	var before: int = game.state.hash()
	_press(at, true)
	same([guide.up, id in guide.heard], [false, true], "A press closes him: " + what)
	match last:
		"hand", "shield", "next":
			same(game.fight.hand.pick >= 0, true, "The card is picked up: " + what)
			_drag(at, at - Vector2(0, 90))
			_press(at - Vector2(0, 90), false)
			same(game.state.hash() != before, true, "The same swipe plays it: " + what)
		"end", "out":
			_press(at, false)
			same(game.state.hash() != before, true, "The button works: " + what)
		"foe":
			_press(at, false)
			same(game.fight.intel.shown >= 0, true, "The threat's attacks open: " + what)
		"exits", "marked":
			_press(at, false)
			same(game.map._picked.is_empty(), false, "The room is picked: " + what)
		"picks":
			_press(at, false)
			same(game.prizes._on >= 0, true, "The prize is picked: " + what)
	await _until(func() -> bool: return not game.fight.playback.busy and game.fight.playback.landing.is_empty(), 20.0)
	await _wait(1.3) # a room that is over says so a moment later
	await _until(func() -> bool: return not game.wipe.busy)


func _press(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	root.push_input(event, true)


func _drag(from: Vector2, to: Vector2) -> void:
	for k: float in [0.3, 0.6, 1.0]:
		var event := InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = from.lerp(to, k)
		event.global_position = event.position
		event.relative = (to - from) * 0.3
		root.push_input(event, true)


## A new player, from New game to the second room. He has to come up by himself.
func _first() -> void:
	game.title._list.show()
	game.learn()
	same(await _until(func() -> bool: return guide.up), true, "He says hello")
	same(guide.lesson, "hello", "His first words")
	var hand: Array = game.state.hand.duplicate()
	game.fight._end_turn()
	game.fight._pick(1)
	same([game.state.hand, game.fight.hand.pick], [hand, -1], "Nothing can be played while he talks")
	await _pages()
	for card: String in Rules.LESSON:
		if card == "shotgun":
			same(await _until(func() -> bool: return guide.up), true, "A word about the edge")
			await _pages()
		await _until(func() -> bool: return game.fight.can_act())
		same(guide.up, false, "He is quiet before " + card)
		game.fight._run(Rules.play(game.state, game.state.hand.find(card)), card)
	same(await _until(func() -> bool: return guide.up, 20.0), true, "He explains the ship")
	same([guide.lesson, game.runs], ["map", 1], "The first run")
	await _pages()
	game.show_run(Rules.enter(game.state, 0))
	var told := []
	for turn in 3: # let them attack, and see what he says about it
		while await _until(func() -> bool: return guide.up, 2.5):
			told.append(guide.lesson)
			await _pages()
		if game.fight.can_act():
			game.fight._run(Rules.end_turn(game.state))
			await _until(func() -> bool: return not game.fight.playback.busy, 20.0)
	print("In the first room he spoke of: ", ", ".join(told))
	same("oxygen" in told and told.size() <= 7, true, "Not too much at once")
	# Turned off, he says nothing.
	guide.again()
	same(await _until(func() -> bool: return guide.up), true, "He starts over")
	guide._off.pressed.emit()
	same([guide.up, game.guided, await _until(func() -> bool: return guide.up, 4.5)], [false, false, false], "Turned off")


func _pages() -> void:
	while guide.up:
		await _wait(0.05)
		guide._next.pressed.emit()
	await process_frame
