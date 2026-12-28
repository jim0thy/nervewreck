extends Control
## The one screen. The corridor is always at the top and panic always in the middle;
## only the panel at the bottom changes, between cards, doors and prizes.

const SAVE := "user://nervewreck.dat"
const PANEL := 342.0
const BAR := 72.0
const CARD := 112.0
const GAP := 6.0
const PRIZES := {
	"part": ["map-salvage", "A part to weld"], "relic": ["map-nest", "A relic"],
	"rest": ["map-airlock", "−%d panic" % Book.REST], "out": ["map-bridge", "The way out"],
}
const LESSONS := [
	["Playing a card adds the panic on its corner. More panic, more damage.", "Hold a card to see what it would do. Let go to play it."],
	["Stripes are what the threats will add. At 100, whoever is on edge breaks.", "The last one to play a card is on edge."],
	["Tap a threat to aim at it, and to see what else it can do.", "Play as many cards as you dare."],
]

var run: Run
var level := 0
var home := "Engineer" ## the one who isn't coming
var cleared := -1 ## the hardest level won
var record := 0 ## the biggest hit ever
var games := 0
var target := 0
var titled := true ## on the first screen

var frame := Control.new() ## a phone-shaped area in the middle of the window
var stage := Stage.new()
var bar := Bar.new()
var panel := Control.new()
var head := Control.new() ## the room, the relics and the pause button
var note := Control.new() ## a line or two over the crew
var effects := Effects.new()
var gone := ColorRect.new()
var paused := Control.new()
var sound := Sound.new()
var liquid := ColorRect.new()

var busy := false
var hurry := false
var _waiting: Callable ## a card let go while the last one was still landing
var _note := []
var _gone_words := ""
var _jolt := 0.0
var _pulse := 0.0
var _clock := 0.0
var _title_panic := 30.0
var _above := 0.0
var _below := 14.0


func _ready() -> void:
	Look.still = DisplayServer.accessibility_should_reduce_animation() == 1
	add_child(sound)
	liquid.material = ShaderMaterial.new()
	liquid.material.shader = preload("res://shaders/swirl.gdshader")
	var glass := ColorRect.new()
	glass.material = ShaderMaterial.new()
	glass.material.shader = preload("res://shaders/screen.gdshader")
	for part: Control in [liquid, frame, glass]:
		part.set_anchors_preset(PRESET_FULL_RECT)
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
	frame.set_anchors_preset(PRESET_TOP_LEFT)
	for part: Control in [stage, note, head, panel, bar, effects, paused, gone]:
		part.mouse_filter = MOUSE_FILTER_IGNORE
		frame.add_child(part)
	paused.mouse_filter = MOUSE_FILTER_STOP
	paused.hide()
	paused.z_index = 20
	effects.z_index = 10
	gone.z_index = 15
	gone.color = Color.BLACK
	gone.hide()
	gone.draw.connect(func() -> void: Look.text(gone, gone.size / 2, _gone_words, 34))
	head.draw.connect(_draw_head)
	note.draw.connect(_draw_note)
	stage.aimed.connect(_aim)
	get_viewport().size_changed.connect(_layout)
	_load()
	_layout()
	if run:
		titled = false
		_show_run()
	else:
		_title()


func _layout() -> void:
	var view := get_viewport_rect().size
	if OS.has_feature("ios"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_down := view.y / DisplayServer.window_get_size().y
		_above = safe.position.y * scale_down
		_below = maxf(14, view.y - safe.end.y * scale_down)
	frame.size = Vector2(minf(view.x, 480), view.y)
	frame.position = Vector2((view.x - frame.size.x) / 2, 0)
	var w := frame.size.x
	var y := view.y - _below - PANEL
	stage.position = Vector2(0, 0)
	stage.size = Vector2(w, y - BAR)
	bar.position = Vector2(0, y - BAR)
	bar.size = Vector2(w, BAR)
	panel.position = Vector2(0, y)
	panel.size = Vector2(w, PANEL)
	head.position = Vector2(0, _above)
	head.size = Vector2(w, 40)
	note.position = Vector2(0, y - BAR - 50)
	note.size = Vector2(w, 50)
	for part: Control in [effects, gone, paused]:
		part.position = Vector2.ZERO
		part.size = frame.size
	stage.arrange()
	if is_node_ready() and not busy:
		_show_run() if not titled else _title()


func _process(delta: float) -> void:
	if titled: # panic rises and falls by itself on the first screen
		_title_panic = 50 + 47 * sin(Time.get_ticks_msec() / 2600.0)
		bar.panic = int(_title_panic)
		bar.then = bar.panic
		bar.next = bar.panic
	elif run and not busy and run.stage == Run.FIGHT:
		run.seconds += delta
	var panic := bar.panic
	var gap := lerpf(1.25, 0.42, clampf((panic - 20) / 80.0, 0, 1))
	_clock += delta
	if _clock > gap and not gone.visible and not paused.visible:
		_clock = 0
		_pulse = 1
		bar.beat()
		sound.beat(panic, gap)
	_pulse = move_toward(_pulse, 0, delta * 3)
	stage.pulse = _pulse * panic / 100.0
	stage.red = lerpf(stage.red, clampf((panic - 45) / 45.0, 0, 1), 1 - exp(-delta * 4))
	_jolt = move_toward(_jolt, 0, delta * 45)
	var off := Vector2.ZERO if Look.still or not _jolt else Vector2(randf_range(-_jolt, _jolt), randf_range(-_jolt, _jolt))
	stage.position = off
	panel.position.x = -off.x * 0.6
	var cold := Color("05080c")
	var shade: Color = Look.mood(panic)[1]
	liquid.material.set_shader_parameter("inks", PackedVector3Array(range(4).map(func(i: int) -> Vector3:
		var c := cold.lerp(shade, [0.05, 0.25, 0.5, 0.75][i])
		return Vector3(c.r, c.g, c.b))))
	liquid.material.set_shader_parameter("time", 0.0 if Look.still else Time.get_ticks_msec() / 1000.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		sound.wake()
		if busy:
			hurry = true


# What is on the panel.

func _clear_panel() -> void:
	for part in panel.get_children():
		part.queue_free()


func _put(part: Control, area: Rect2) -> void:
	part.position = area.position
	part.size = area.size
	panel.add_child(part)


## The wide button along the bottom, always in the same place.
func _button(words: String, shades: Array, does: Callable) -> void:
	_put(Tap.button(words, shades, does), Rect2(10, PANEL - 54, panel.size.x - 20, 54))


func _words(area: Rect2, words: String, font_size := 24, colour := Look.TEXT, align := Look.MIDDLE) -> void:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: Look.prose(c, Vector2(area.size.x / 2 if align == Look.MIDDLE else 0.0, 0), words, font_size, area.size.x, colour, align))
	_put(c, area)


## The places for n things side by side.
func _places(n: int, y: float, tall: float, gap := GAP) -> Array:
	var w := (panel.size.x - 20 - gap * (n - 1)) / n
	return range(n).map(func(i: int) -> Rect2: return Rect2(10 + (w + gap) * i, y, w, tall))


func _show_run() -> void:
	_clear_panel()
	say([])
	stage.crew = run.started
	bar.tags = run.lost.size() if run.has("tags") else 0
	bar.ice = run.has("ice")
	bar.limit = run.limit()
	if run.stage == Run.FIGHT and stage.threats.size() != run.threats.size():
		stage.fill(run.threats.map(func(t: Dictionary) -> String: return t.id))
	elif run.stage != Run.FIGHT:
		stage.fill([])
	_sync()
	match run.stage:
		Run.DOORS: _doors()
		Run.FIGHT: _hand()
		Run.PRIZE: _prize()
		_: _ending()
	head.queue_redraw()


## Makes the top of the screen match the rules, once everything has finished moving.
func _sync() -> void:
	stage.here = run.cards.keys()
	stage.edge = run.edge
	stage.working = run.working if run.stage == Run.FIGHT else []
	bar.guard = run.guard if run.stage == Run.FIGHT else 0
	if run.stage == Run.FIGHT:
		if run.threats[target].hp <= 0:
			target = run.first()
		for i in stage.threats.size():
			if stage.threats[i].hp > 0 and run.threats[i].hp <= 0:
				stage.threats[i].fall()
	_look_ahead(null)


## Shows what will happen: with this card played, and then once the threats have moved.
func _look_ahead(card: Card) -> void:
	bar.panic = run.panic
	bar.then = run.panic
	bar.next = run.panic
	bar.doomed = ""
	bar.by_card = false
	if run.stage != Run.FIGHT:
		return
	var played := run
	if card:
		played = run.copy()
		played.play(card.who, card.slot, target)
		bar.then = played.panic
		if played.lost.size() > run.lost.size():
			bar.doomed = played.lost[-1]
			bar.by_card = true
			bar.then = run.limit()
	bar.next = bar.then
	if played.stage == Run.FIGHT and not bar.by_card:
		var later := played.ahead()
		bar.next = later.panic
		if later.lost.size() > played.lost.size():
			bar.doomed = later.lost[-1]
	bar.guard = played.guard if played.stage == Run.FIGHT else run.guard
	for i in stage.threats.size():
		var t: Dictionary = run.threats[i]
		var shown := stage.threats[i]
		shown.hp = t.hp
		shown.most = t.max
		shown.shell = t.shell
		shown.after = played.threats[i].hp
		shown.aimed = i == target and run.living().size() > 1
		shown.move = played.move(played.threats[i]) if not bar.by_card else run.move(t)
		shown.raw = roundi(shown.move.fear / float(maxi(1, played.times() if not bar.by_card else run.times())))


func _hand() -> void:
	var columns := _places(3, 0, 0)
	for i in 3:
		var who: String = run.started[i]
		var here := who in run.cards
		var place: Rect2 = columns[i]
		var plate := Control.new()
		plate.mouse_filter = MOUSE_FILTER_IGNORE
		plate.draw.connect(func() -> void:
			var on_edge: bool = who == run.edge and here
			Look.box(plate, Rect2(Vector2.ZERO, plate.size), Look.RED if on_edge else Look.CREW[who][1] if here else Look.INK)
			Look.text(plate, plate.size / 2, who + " on edge" if on_edge else who if here else who + " is gone", 18, Look.TEXT if here else Color("6fa0a6")))
		_put(plate, Rect2(place.position + Vector2(0, 5), Vector2(place.size.x, 23)))
		if not here:
			continue
		if run.hand[who].is_empty():
			_machines(place)
		for slot in run.hand[who].size():
			var spot := Vector2(place.position.x, 38 + slot * (CARD + 10))
			if run.hand[who][slot] < 0:
				continue
			var card := Card.make(who, run.card(who, slot), run.worth(who, run.card(who, slot)))
			card.slot = slot
			card.peeked.connect(_peek)
			card.played.connect(_play)
			panel.add_child(card)
			card.place(spot, Vector2(place.size.x, CARD), 0.03 * (i * 2 + slot))
	_faces()
	_button("End turn", Look.ORANGE, _end_turn)
	if games == 0 and run.room == 0 and run.turn <= LESSONS.size():
		say(LESSONS[run.turn - 1])


## Once the Engineer has built everything, their column lists what it all does each turn.
func _machines(column: Rect2) -> void:
	var list := Control.new()
	list.mouse_filter = MOUSE_FILTER_IGNORE
	list.draw.connect(func() -> void:
		var tall := minf(56, list.size.y / maxf(1, run.working.size()))
		for i in run.working.size():
			var w := Book.sum(run.working[i])
			var at := Vector2(0, i * tall)
			Look.box(list, Rect2(at, Vector2(list.size.x, tall - 4)), Look.CREW.Engineer[1], Look.CREW.Engineer[0])
			list.draw_texture_rect(Look.picture("card-" + run.working[i][0]), Rect2(at + Vector2(2, (tall - 36) / 2), Vector2(40, 32)), false)
			var words := []
			if w.hit: words.append(["%d%s" % [w.hit, " all" if w.all else ""], Color.WHITE])
			if w.guard: words.append(["%d guard" % w.guard, Look.STEEL])
			if w.calm: words.append(["−%d calm" % w.calm, Look.MINT])
			for j in words.size():
				Look.text(list, at + Vector2(list.size.x - 8, tall / 2 - 2 + (j - (words.size() - 1) / 2.0) * 15), words[j][0], 18, words[j][1], Look.RIGHT))
	_put(list, Rect2(column.position.x, 38, column.size.x, CARD * 2 + 10))


## Brings the numbers on the cards up to date.
func _faces() -> void:
	for card in panel.get_children():
		if card is Card and not card.is_queued_for_deletion() and card.mouse_filter != MOUSE_FILTER_IGNORE:
			var before: int = card.worth.hit
			card.worth = run.worth(card.who, run.card(card.who, card.slot))
			if card.worth.hit > before:
				card.jump()
			var played := run.copy() # a kill can save you, so only trying it tells
			played.play(card.who, card.slot, target)
			card.deadly = played.lost.size() > run.lost.size()
			card.heat = maxi(0, run.times() - 2) if not Book.CREW[card.who].has("cold") else 0


func _doors() -> void:
	_words(Rect2(10, 8, panel.size.x - 20, 24), "Choose a door" if run.doors.size() > 1 else "The last door")
	var places := _places(run.doors.size(), 38, 232, 10)
	for i in run.doors.size():
		var door: Dictionary = run.doors[i]
		var paint := func(t: Tap) -> void:
			Look.box(t, Rect2(Vector2.ZERO, t.size), Look.GREY[1], Look.SOFT, Look.INK)
			var inside := Rect2(6, 6, t.size.x - 12, 134)
			t.draw_rect(inside, Look.INK)
			t.draw_rect(Rect2(inside.position.x, inside.end.y - 24, inside.size.x, 24), Color("0b1219"))
			var n: int = door.threats.size()
			for j in n:
				var p := Look.picture(door.threats[j] + "-cold")
				var figure := Vector2(p.get_width() / 4, p.get_height())
				var x := inside.get_center().x + (j - (n - 1) / 2.0) * minf(62, (inside.size.x - 80) / maxf(1, n - 1))
				var from := maxf(inside.position.x, x - figure.x / 2)
				var to := minf(inside.end.x, x + figure.x / 2)
				var top := minf(figure.y, inside.size.y)
				t.draw_texture_rect_region(p, Rect2(from, inside.end.y - 4 - top + 4, to - from, top), Rect2(from - (x - figure.x / 2), 0, to - from, top), Color(0.72, 0.78, 0.85))
			t.draw_rect(Rect2(inside.get_center().x - 1, inside.position.y, 2, 10), Look.GREY[1])
			var names := PackedStringArray()
			for id: String in Book.THREATS:
				var many: int = door.threats.count(id)
				if many:
					names.append(Book.THREATS[id].name + (" ×%d" % many if many > 1 else ""))
			Look.prose(t, Vector2(t.size.x / 2, 146), ", ".join(names), 21, t.size.x - 14, Look.TEXT, Look.MIDDLE)
			Look.box(t, Rect2(6, t.size.y - 42, t.size.x - 12, 36), Look.GREY[0])
			var prize: Array = PRIZES[door.prize]
			var wide := Look.measure(prize[1], 21) + 34
			Look.icon(t, prize[0], Vector2((t.size.x - wide) / 2, t.size.y - 37))
			Look.text(t, Vector2((t.size.x - wide) / 2 + 34, t.size.y - 24), prize[1], 21, Look.GOLD, Look.LEFT)
		_put(Tap.make(paint, _enter.bind(i)), places[i])
	_words(Rect2(10, 284, panel.size.x - 20, 50), "Your panic comes in with you.", 21, Look.SOFT)


func _prize() -> void:
	var breathe := func() -> void:
		run.breathe()
		sound.play("calm")
		_moved_on()
	if run.prize.is_empty():
		_words(Rect2(20, 60, panel.size.x - 40, 100), "Nothing in here but quiet.", 30)
		_button("Breathe out: −%d panic" % run.relief(), Look.BLUE, breathe)
	elif Book.RELICS.has(run.prize[0]):
		_words(Rect2(10, 8, panel.size.x - 20, 24), "Take a relic")
		for i in run.prize.size():
			var id: String = run.prize[i]
			var row := Tap.make(func(t: Tap) -> void: _paint_relic(t, id), func() -> void:
				run.take(id)
				sound.play("relic")
				sound.buzz(60, 0.5)
				_moved_on())
			_put(row, Rect2(10, 36 + i * 81, panel.size.x - 20, 75))
		_button("Or take a breath: −%d panic" % run.relief(), Look.GREY, breathe)
	else:
		_words(Rect2(10, 8, panel.size.x - 20, 24), "Take a part to weld to a card")
		var places := _places(run.prize.size(), 44, CARD)
		for i in run.prize.size():
			var id: String = run.prize[i]
			var who: String = Book.PARTS[id].crew
			var card := Card.make(who, [id], run.worth(who, [id]))
			card.worth.hit = card.worth.base # its plain numbers, as nobody is playing it yet
			card.played.connect(func(_c: Card, _at: float) -> void: _weld(id))
			panel.add_child(card)
			card.place(places[i].position, places[i].size, i * 0.05)
			_words(Rect2(places[i].position + Vector2(0, CARD + 8), Vector2(places[i].size.x, 24)), who, 20, Look.CREW[who][2])
		_words(Rect2(16, 196, panel.size.x - 32, 80), "A welded card does everything both parts did, and still takes up one place in your hand.", 20, Look.SOFT)
		_button("Or take a breath: −%d panic" % run.relief(), Look.GREY, breathe)


func _paint_relic(t: Tap, id: String) -> void:
	Look.box(t, Rect2(Vector2.ZERO, t.size), Look.GREY[0], Look.GREY[1], Look.INK)
	t.draw_texture_rect(Look.picture("card-" + id), Rect2(2, (t.size.y - 64) / 2, 80, 64), false)
	Look.text(t, Vector2(88, 16), Book.RELICS[id].name, 24, Look.GOLD, Look.LEFT)
	Look.prose(t, Vector2(88, 28), Book.RELICS[id].text, 19, t.size.x - 96)


## The four cards of one crew member, each as it would be with this part welded on.
func _weld(id: String) -> void:
	sound.play("pick")
	_clear_panel()
	var who: String = Book.PARTS[id].crew
	_words(Rect2(10, 8, panel.size.x - 20, 24), "Weld %s to which card?" % Book.PARTS[id].name)
	for i in 4:
		var parts: Array = run.cards[who][i] + [id]
		var card := Card.make(who, parts, run.worth(who, parts))
		card.worth.hit = card.worth.base
		card.played.connect(func(_c: Card, _at: float) -> void:
			run.weld(id, i)
			sound.play("weld")
			sound.buzz(120, 0.7)
			effects.sparks(card.global_position + card.size / 2, Look.GOLD, 30, 160)
			await get_tree().create_timer(0.35).timeout
			_moved_on())
		panel.add_child(card)
		var spots := _places(2, 42 + (i / 2) * (CARD + 10), CARD, 10)
		card.place(spots[i % 2].position, spots[i % 2].size, i * 0.04)
	_button("Back", Look.GREY, _show_run)


func _title() -> void:
	titled = true
	_clear_panel()
	say([])
	stage.fill(["captain"], true)
	stage.crew = Book.CREW.keys().filter(func(w: String) -> bool: return w != home)
	stage.here = stage.crew
	stage.edge = ""
	stage.working = []
	bar.doomed = ""
	bar.guard = 0
	bar.limit = Book.LIMIT
	bar.tags = 0
	bar.ice = false
	head.queue_redraw()
	_words(Rect2(10, 6, panel.size.x - 20, 24), "Who stays behind?")
	var places := _places(4, 32, 116)
	for i in 4:
		var who: String = Book.CREW.keys()[i]
		var paint := func(t: Tap) -> void:
			var stays := who == home
			var shades: Array = Look.CREW[who]
			Look.box(t, Rect2(Vector2.ZERO, t.size), Look.GREY[1] if stays else Look.TEXT)
			t.draw_rect(Rect2(3, 3, t.size.x - 6, t.size.y - 6), shades[1])
			var wide := minf(62, (t.size.x - 6) / 1.5)
			t.draw_texture_rect_region(Look.picture(who + "-front"), Rect2(3, 3, t.size.x - 6, 88), Rect2(32 - wide / 2, 0, wide, 88 / 1.5), Color(0.3, 0.3, 0.35) if stays else Color.WHITE)
			t.draw_rect(Rect2(3, 88, t.size.x - 6, t.size.y - 91), Look.INK if stays else shades[0])
			Look.text(t, Vector2(t.size.x / 2, 101), "Stays" if stays else who, 19, Look.SOFT if stays else Look.TEXT)
		_put(Tap.make(paint, func() -> void:
			home = who
			sound.play("pick")
			_title()), places[i])
	_words(Rect2(14, 154, panel.size.x - 28, 44), "%s: %s%s" % [home, Book.CREW[home].text, " Hardest to leave behind." if home == "Medic" else ""], 19, Look.SOFT)
	var levels := _places(4, 206, 36)
	for i in 4:
		var paint := func(t: Tap) -> void:
			var shades: Array = Look.ORANGE if i == level else Look.GREY
			Look.box(t, Rect2(Vector2.ZERO, t.size), shades[0], shades[1], shades[2])
			Look.text(t, t.size / 2, Book.LEVELS[i].name, 19, Look.GOLD if i <= cleared and i != level else Look.TEXT)
		_put(Tap.make(paint, func() -> void:
			level = i
			sound.play("pick")
			_title()), levels[i])
	_words(Rect2(14, 250, panel.size.x - 28, 24), Book.LEVELS[level].text, 19, Look.SOFT)
	_button("Go in", Look.BLUE, func() -> void:
		run = Run.begin(stage.crew.duplicate(), level, randi() & 0x7fffffff)
		titled = false
		sound.play("door")
		_moved_on())


func _ending() -> void:
	var won := run.stage == Run.WON
	if won:
		cleared = maxi(cleared, run.level)
	_words(Rect2(10, 14, panel.size.x - 20, 60), "You got out" if won else "Nobody left", 48, Look.GOLD if won else Look.TEXT)
	var lines := ["%s: %s" % [Book.LEVELS[run.level].name, "the Captain is dead." if won else "%d of %d rooms." % [run.room, Book.ROOMS.size() + 1]]]
	lines.append("%d:%02d in the dark." % [int(run.seconds) / 60, int(run.seconds) % 60])
	lines.append("Biggest hit: %d%s" % [run.best, ". Your best yet." if run.best >= record and run.best > 0 else ". Your record is %d." % record])
	if won and not run.lost.is_empty():
		lines.append("Lost: %s." % ", ".join(run.lost))
	for i in lines.size():
		_words(Rect2(10, 84 + i * 27, panel.size.x - 20, 26), lines[i], 23, Look.SOFT)
	if won and run.level < Book.LEVELS.size() - 1:
		_words(Rect2(10, 210, panel.size.x - 20, 26), "%s is waiting." % Book.LEVELS[run.level + 1].name, 24)
	_button("Go again", Look.BLUE, func() -> void:
		if won:
			level = mini(run.level + 1, Book.LEVELS.size() - 1)
		run = null
		_save()
		_title())


func _moved_on() -> void:
	_save()
	_show_run()


func _enter(door: int) -> void:
	run.enter(door)
	run.events.clear()
	target = 0
	sound.play("door")
	sound.buzz(60, 0.4)
	effects.flash(Look.INK, 1.0)
	_moved_on()
	sound.play(run.threats[0].id, 0.7)


# Playing.

func _aim(index: int) -> void:
	if busy or not run or run.stage != Run.FIGHT:
		return
	target = index
	sound.play("pick", 0.6)
	_look_ahead(null)
	var kind: Dictionary = Book.THREATS[run.threats[index].id]
	var moves := PackedStringArray()
	var habits := []
	for m: Dictionary in kind.moves:
		moves.append(m.name)
		if m.has("hunts"): habits.append("Hunts: your own multiplier applies to it.")
		if m.has("pierces"): habits.append("Guard doesn't stop its screams." if run.threats[index].id == "screamer" else "Guard doesn't stop Reel in.")
		if m.has("grows"): habits.append("Grows faster than the others.")
		if m.has("shell") and run.threats[index].id == "crawler": habits.append("Its shell soaks up %d damage." % m.shell)
	say(["%s: %s" % [kind.name, ", ".join(moves)], habits[0] if habits else ""])


func _peek(card: Card) -> void:
	if busy:
		return
	_look_ahead(card if card.held else null)
	if card.held:
		sound.play("pick", 0.5)


func _play(card: Card, at: float) -> void:
	if busy:
		_waiting = _play.bind(card, at)
		return
	if run.stage != Run.FIGHT or not is_instance_valid(card) or run.hand.get(card.who, []).size() <= card.slot or run.hand[card.who][card.slot] < 0:
		return
	if card.deadly and not card.has_meta("sure"):
		card.set_meta("sure", true)
		say(["This would break the %s." % (card.who if not Book.CREW[card.who].has("numb") else run.edge), "Play it again if you mean it."])
		return
	if at >= 0:
		var aimed := stage.near(at)
		if run.threats[aimed].hp > 0:
			target = aimed
	var to := stage.threats[target].heart() if card.worth.hit and not Book.CREW[card.who].has("stays") else stage.post(card.who)
	run.play(card.who, card.slot, target)
	card.throw(to)
	_perform()


func _end_turn() -> void:
	if busy:
		_waiting = _end_turn
		return
	if run.stage != Run.FIGHT:
		return
	for card in panel.get_children():
		if card is Card:
			card.throw(card.global_position + card.size / 2 + Vector2(0, 200))
	run.end_turn()
	_perform()


## Plays back what the rules say happened. A tap anywhere hurries it along.
func _perform() -> void:
	busy = true
	hurry = false
	say([])
	record = maxi(record, run.best)
	if run.stage == Run.WON or run.stage == Run.LOST:
		games += 1
	_save()
	var events := run.events.duplicate()
	run.events.clear()
	bar.then = bar.panic
	bar.next = bar.panic
	bar.doomed = ""
	stage.edge = run.edge if run.lost.size() == run.started.size() - stage.here.size() else stage.edge
	var worked := -1
	for i in events.size():
		var e: Dictionary = events[i]
		match e.kind:
			"panic":
				await _feel(e)
			"hit":
				await _strike(e, i + 1 < events.size() and events[i + 1].kind == "hit")
			"guard":
				bar.guard = e.guard
				sound.play("guard")
				effects.pop(bar.global_position + Vector2(bar.size.x * 0.4, -10), "+%d guard" % e.amount, 26, Look.STEEL)
				await _hold(0.12)
			"build":
				stage.working = run.working
				stage.work(run.working.size() - 1)
				sound.play("device")
				sound.buzz(40, 0.5)
				await _hold(0.15)
			"work":
				worked += 1
				stage.work(worked)
				sound.play("device", 0.5, worked * 2)
				await _hold(0.1)
			"move":
				await _threaten(e)
			"break":
				await _break(e)
	for s in stage.threats:
		s.white(false)
	var fresh := events.any(func(e: Dictionary) -> bool: return e.kind == "deal") # a new turn
	if run.stage != Run.FIGHT:
		if run.stage == Run.WON or run.stage == Run.PRIZE:
			sound.play("hush")
		await _hold(0.7)
		busy = false
		_show_run()
	elif fresh or events.any(func(e: Dictionary) -> bool: return e.kind == "break"):
		busy = false
		_show_run()
	else:
		busy = false
		_sync()
		_faces()
	if _waiting:
		var next := _waiting
		_waiting = Callable()
		if run.stage == Run.FIGHT and not fresh:
			next.call()


func _hold(seconds: float) -> void:
	while seconds > 0 and not hurry:
		await get_tree().process_frame
		seconds -= get_process_delta_time()


## Panic moves. Crossing into a new part of the bar is an event of its own.
func _feel(e: Dictionary) -> void:
	var before := bar.panic / Book.PART
	bar.panic = e.panic
	bar.then = e.panic
	bar.next = e.panic
	var after := mini(4, e.panic / Book.PART)
	if after > before:
		bar.burst()
		sound.play("surge%d" % [2, 2, 2, 3, 5][after], 0.8)
		sound.buzz(50 + after * 20, 0.3 + after * 0.15)
		effects.sparks(bar.spot(), Look.MOOD[after][0], 8 + after * 6, 60 + after * 40)
		for card in panel.get_children():
			if card is Card and not Book.CREW[card.who].has("cold"):
				card.jump()
		await _hold(0.16)
	else:
		sound.play("fear" if e.change > 0 else "calm", 0.6)
		await _hold(0.1)


## The base number lands, the multiplier slams into it, and it counts up.
func _strike(e: Dictionary, more: bool) -> void:
	var t := stage.threats[e.target]
	var at := t.heart()
	var power := clampf(e.amount / 60.0, 0, 1)
	var label := effects.write(at, str(e.base), 52, Look.TEXT)
	if e.times > 1 and not hurry and not Look.still:
		sound.play("tick")
		await _hold(0.09)
		effects.fly(bar.spot(), at, "×%d" % e.times, Look.MOOD[mini(4, bar.panic / Book.PART)][0])
		await _hold(0.13)
		sound.play("slam%d" % (2 if e.times < 3 else 3 if e.times < 5 else 5))
		var steps := 7
		for i in range(1, steps + 1):
			label.text = str(roundi(lerpf(e.base, e.amount, i / float(steps))))
			label.scale = Vector2.ONE * (1 + power * 0.9 * i / steps)
			sound.play("tick", 0.5, i * 2)
			await _hold(0.025)
	label.text = str(e.amount)
	label.add_theme_color_override("font_color", Look.GOLD if e.times > 2 else Color.WHITE)
	effects.leave(label, 0.15)
	sound.shot(power)
	effects.sparks(at, Look.GOLD, 6 + int(power * 30), 80 + power * 200)
	_jolt = maxf(_jolt, 3 + power * 12)
	t.hp = e.hp
	t.after = e.hp
	t.shell = e.shell
	if e.hp > 0:
		t.flinch()
		if not more:
			await _hold(0.16)
		return
	# Everything stops for a moment on a killing blow.
	t.white(true)
	if not Look.still:
		await get_tree().create_timer(0.05 if hurry else 0.1).timeout
	effects.shatter(t, stage.red > 0.5)
	effects.sparks(at, Look.RED, 26, 220)
	t.fall()
	sound.play("shatter")
	sound.play("die", 0.7)
	sound.buzz(180, 1.0)
	if e.over > 0:
		effects.pop(at + Vector2(0, 50), "Overkill +%d" % e.over, 28, Look.GOLD, 0.4)
	await _hold(0.25)


func _threaten(e: Dictionary) -> void:
	var t := stage.threats[e.target]
	t.lunge()
	t.shell = e.shell
	sound.play(t.id, 0.8)
	effects.pop(t.heart() - Vector2(0, 40), e.name, 30, Look.TEXT)
	await _hold(0.14)
	_jolt = 6
	sound.buzz(70, 0.6)
	effects.flash(Look.RED, 0.25)
	if e.stopped:
		sound.play("guard", 0.8)
		effects.pop(bar.global_position + Vector2(bar.size.x * 0.4, -10), "Stopped %d" % e.stopped, 26, Look.STEEL)
	bar.guard = e.guard
	await _hold(0.22)


## Dead air: no picture, no sound, no heartbeat.
func _break(e: Dictionary) -> void:
	bar.flat = true
	bar.panic = run.limit()
	sound.play("die")
	await _hold(0.1)
	sound.dead_air(1.8)
	sound.buzz(500, 1.0)
	_gone_words = ""
	gone.show()
	gone.queue_redraw()
	await get_tree().create_timer(0.7).timeout
	_gone_words = "The %s is gone." % e.who
	gone.queue_redraw()
	await get_tree().create_timer(1.3).timeout
	gone.hide()
	bar.flat = false
	bar.panic = e.panic
	stage.here = stage.here.filter(func(w: String) -> bool: return w != e.who)
	stage.edge = run.edge
	hurry = false


# The words around the edges.

func say(lines: Array) -> void:
	_note = lines
	note.queue_redraw()


func _draw_note() -> void:
	if _note.is_empty():
		return
	note.draw_rect(Rect2(Vector2.ZERO, note.size), Color(Look.INK, 0.86))
	for i in _note.size():
		var font := 21 if i == 0 else 19
		while Look.measure(_note[i], font) > note.size.x - 12:
			font -= 1
		Look.text(note, Vector2(note.size.x / 2, 15 + i * 21), _note[i], font, Look.TEXT if i == 0 else Look.SOFT)


func _draw_head() -> void:
	for part in head.get_children():
		part.queue_free()
	if titled:
		Look.text(head, Vector2(head.size.x / 2, 34), "Nervewreck", 72, Look.TEXT, Look.MIDDLE, 4)
		Look.text(head, Vector2(head.size.x / 2, 76), "Fear makes you stronger, until it breaks you.", 21, Look.SOFT)
		return
	if not run:
		return
	var x := 10.0
	x += Look.text(head, Vector2(x, 18), "Room %d of %d" % [mini(run.room + 1, Book.ROOMS.size() + 1), Book.ROOMS.size() + 1], 22, Look.SOFT, Look.LEFT) + 8
	for id: String in run.relics:
		var relic := Tap.make(func(t: Tap) -> void: t.draw_texture_rect(Look.picture("card-" + id), Rect2(0, 2, 40, 32), false),
			func() -> void: say([Book.RELICS[id].name, Book.RELICS[id].text]))
		relic.position = Vector2(x, 0)
		relic.size = Vector2(38, 36)
		head.add_child(relic)
		x += 38
	var pause := Tap.make(func(t: Tap) -> void:
		for i in 2:
			t.draw_rect(Rect2(20 + i * 12, 11, 7, 20), Look.INK)
			t.draw_rect(Rect2(18 + i * 12, 9, 7, 20), Look.TEXT), _pause)
	pause.position = Vector2(head.size.x - 54, 0)
	pause.size = Vector2(54, 44)
	head.add_child(pause)


func _pause() -> void:
	if busy:
		return
	for part in paused.get_children():
		part.queue_free()
	paused.show()
	var w := paused.size.x
	var bottom := paused.size.y - _below
	var page := Control.new()
	page.size = paused.size
	page.mouse_filter = MOUSE_FILTER_IGNORE
	page.draw.connect(func() -> void:
		page.draw_rect(Rect2(Vector2.ZERO, page.size), Color(Look.INK, 0.93))
		Look.text(page, Vector2(w / 2, _above + 60), "Paused", 52, Look.TEXT, Look.MIDDLE, 3)
		var y := _above + 110
		for line: String in [
			"Panic is everything. It multiplies your damage, up to ×5.",
			"Cards add the panic on their corner. Play as many as you dare.",
			"At 100, whoever played last breaks. They and their cards are gone, and panic drops to 50.",
			"Guard stops panic before it reaches you, until your next turn.",
			"Every kill takes away %d panic. The longer a fight lasts, the more each threat adds." % Book.RELIEF,
			"The Engineer's machines work every turn. Their numbers, and the Android's, never multiply.",
			"Your crew are your lives. Nobody left who can feel fear, and the run is over.",
		]:
			page.draw_rect(Rect2(24, y + 6, 6, 6), Look.RED)
			y = Look.prose(page, Vector2(40, y), line, 21, w - 64, Look.TEXT) + 10
		Look.text(page, Vector2(w / 2, bottom - 204), "Your run is saved after every card.", 19, Look.SOFT))
	paused.add_child(page)
	var resume := Tap.button("Carry on", Look.BLUE, paused.hide)
	var hush := Tap.button("Sound: off" if sound.muted else "Sound: on", Look.GREY, func() -> void:
		sound.muted = not sound.muted
		_save()
		_pause(), 24)
	var leave := Tap.button("Give up this run", Look.GREY, func() -> void:
		paused.hide()
		run = null
		_save()
		_title(), 24)
	for part: Array in [[resume, 54, 54.0], [hush, 114, 50.0], [leave, 174, 50.0]]:
		part[0].position = Vector2(24, bottom - part[1])
		part[0].size = Vector2(w - 48, part[2])
		paused.add_child(part[0])


# Saving.

func _save() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_var({"run": run.save() if run else {}, "level": level, "home": home, "cleared": cleared, "record": record, "games": games, "muted": sound.muted})


func _load() -> void:
	var file := FileAccess.open(SAVE, FileAccess.READ)
	if not file:
		return
	var d: Variant = file.get_var()
	if d is Dictionary:
		level = d.get("level", 0)
		home = d.get("home", home)
		cleared = d.get("cleared", -1)
		record = d.get("record", 0)
		games = d.get("games", 0)
		sound.muted = d.get("muted", false)
		if d.get("run"):
			run = Run.from(d.run)
