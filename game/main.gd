extends Control
## The whole game: which screen a run is on, its panels, records, unlocks and saving.

const SAVE := "user://run.dat"

var state: Dictionary:
	get: return fight.true_state()
var runs := 0
var playtime := 0.0
var level := 1
var best := {"hit": 0, "name": "", "chain": 0}
var open: Array = [] ## the prizes earned so far, which stay earned between runs
var _fresh: Array = [] # earned in this run
var _told := false # one notice for a new record is enough
var _started := false
var _last_touch := 0.0

@onready var fight: Control = $Fight
@onready var map: Control = $Map
@onready var sheet: Control = $Sheet
@onready var toast: Control = $Toast
@onready var sounds: Node = $Sounds
@onready var store: Node = $Store


func _ready() -> void:
	theme = Look.theme()
	Look.still = DisplayServer.accessibility_should_reduce_animation() == 1
	fight.sounds = sounds
	fight.gone = $Gone
	map.sounds = sounds
	toast.sounds = sounds
	# In a fight the strip sits over the crew, clear of the threats' next attacks.
	toast.place = func() -> float: return fight.gauge.global_position.y if state.status == "play" else 0.0
	fight.moved.connect(func() -> void:
		_progress()
		_save())
	fight.over.connect(_go)
	fight.menu_pressed.connect(_menu)
	map.menu_pressed.connect(_menu)
	map.entered.connect(func(lane: int) -> void:
		var s := Rules.enter(state, lane)
		sounds.play("signal" if s.status == "signal" else "door")
		sounds.buzz(60, 0.4)
		fight.show_run(s)
		_go())
	store.changed.connect(func() -> void:
		if sheet.visible and sheet.get_meta("shop", false):
			_shop())
	get_viewport().size_changed.connect(_fit_phone)
	_fit_phone()

	await get_tree().process_frame # the containers lay themselves out first
	var d := _load()
	if d:
		runs = d.runs
		playtime = d.playtime
		level = d.level
		best = d.best
		open = d.open
		sounds.muted = d.muted
		sounds.vibrate = d.vibrate
		fight.show_run(d.state)
		_started = true
		_go()
	else:
		fight.show_run(Rules.enter(Rules.new_run(1, ["Marine", "Medic", "Engineer"]), 0)) # something to look at behind the first screen
		fight.set_intro(true)
		_sheet("Nervewreck", [Look.prose("**Fear makes you stronger, until it breaks you.**", 25), Look.prose("Turn your ringer and your sound on.")] + _about(), [["Start", _board]], true)
	_beat()


## Keeps text and buttons clear of the notch and the home bar.
func _fit_phone() -> void:
	var above := 0.0
	var below := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_down := size.y / DisplayServer.window_get_size().y
		above = safe.position.y * scale_down
		below = maxf(0, size.y - safe.end.y * scale_down)
	fit(above, below)


func fit(above: float, below: float) -> void:
	var side := maxf(0, (size.x - 480) / 2)
	for part: Control in [fight, map, toast]:
		part.offset_left = side
		part.offset_right = -side
	for part: Control in [map, sheet]:
		part.above = above
		part.below = below
	toast.above = above
	fight.set_insets(above, below)
	$Crt.material.set_shader_parameter("height", size.y)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_last_touch = Time.get_ticks_msec()


# The run

func _begin(crew: Array) -> void:
	runs += 1
	playtime = 0
	_fresh = []
	_told = false
	_started = true
	fight.set_intro(false)
	fight.show_run(Rules.new_run(randi(), crew, level, open))
	_go()


## Shows whichever screen the run is waiting on.
func _go() -> void:
	_progress()
	_save()
	map.visible = state.status == "map"
	fight.visible = not map.visible
	match state.status:
		"map": map.open(state)
		"play": pass
		"won", "lost": _finish()
		_: _choose()


## Records and unlocks.
func _progress() -> void:
	if not _started:
		return
	var st: Dictionary = state.stats
	if st.best > best.hit:
		if best.hit and not _told:
			_told = true
			toast.add("", "New biggest hit", "%d with %s" % [st.best, st.bestName])
		best.hit = st.best
		best.name = st.bestName
	best.chain = maxi(best.chain, st.chain)
	for u: Dictionary in Rules.UNLOCKS:
		if not u.id in open and Rules.earned(state, u.id):
			open.append(u.id)
			_fresh.append(u.id)
			toast.add(u.id, "Unlocked: " + Words.prize(u.id).name, "It can turn up from your next run.")


## The heart runs on its own clock; the picture, sound and vibration all follow it.
func _beat() -> void:
	while is_inside_tree():
		var panic: int = state.panic
		var gap := 60.0 / minf(155, 50 + panic)
		if not fight.gauge.flat:
			fight.beat()
			sounds.beat(panic, gap)
			if Time.get_ticks_msec() - _last_touch < 30000: # idle time is not counted
				playtime += gap
		await get_tree().create_timer(gap).timeout


func _process(_delta: float) -> void:
	fight.locked = sheet.visible
	if fight.state:
		$Swirl.mood = 1 if map.visible else Rules.curve(fight.state.panic)


# Panels

func _sheet(title: String, parts: Array, actions: Array, intro := false, shop := false) -> void:
	sheet.set_meta("shop", shop)
	sheet.open(title, parts, actions, intro)


func _about() -> Array:
	return Array(Words.ABOUT.format({"limit": Rules.limit(state)}).split("\n")).map(func(line: String) -> Control: return Look.prose(line))


## Boarding: pick three of the four crew, and how dangerous the ship is.
func _board() -> void:
	fight.set_intro(false)
	var on: Array = state.started.duplicate() if _started else []
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	var levels := HBoxContainer.new()
	levels.add_theme_constant_override("separation", 6)
	var about := Look.label("", 19, Look.SOFT)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var refresh := func() -> void:
		for p: Pick in grid.get_children():
			p.on = p.look.crew in on
		for i in levels.get_child_count():
			_paint_level(levels.get_child(i), i + 1 == level)
		about.text = Rules.LEVELS[level - 1].text
		var more: int = Rules.RULES.crewSize - on.size()
		sheet.go.disabled = more > 0
		sheet.go.text = "Pick %d more" % more if more else "Board the ship"
	for who: String in Rules.CREW:
		var p := Pick.new({"crew": who, "name": who, "role": Rules.CREW[who].role})
		p.pressed.connect(func() -> void:
			if who in on:
				on.erase(who)
			else: # a fourth pick replaces the first
				if on.size() == Rules.RULES.crewSize:
					on.pop_front()
				on.append(who)
			_tick()
			refresh.call())
		grid.add_child(p)
	for i in Rules.LEVELS.size():
		var b := Look.button(Rules.LEVELS[i].name, "go")
		b.custom_minimum_size.y = 44
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(func() -> void:
			level = i + 1
			_tick()
			refresh.call())
		levels.add_child(b)
	_sheet("Who goes in?", [Look.prose("Take three. Each brings four cards."), grid, levels, about], [
		["", func() -> void: _begin(Rules.CREW.keys().filter(func(who: String) -> bool: return who in on))],
		["Unlocks: %d of %d" % [open.size(), Rules.UNLOCKS.size()], _locker.bind(_board)]])
	refresh.call()


func _paint_level(b: Button, on: bool) -> void:
	for look: String in ["normal", "hover", "pressed"]:
		var style: Cut = b.get_theme_stylebox(look)
		style.fill = Look.RED if on else Look.RAISE
		style.top = Look.WARN if on else Look.NONE
		style.bottom = Color("570f10") if on else Look.DARK
	b.queue_redraw()


func _tick() -> void:
	sounds.play("pick")
	sounds.buzz(10, 0.3)


## Prizes, rests and signals: cards on the table, take one.
func _choose() -> void:
	var s := state
	var room := Rules.room(s)
	var list := Rules.offers(s)
	var patch: Array = list.filter(func(o: Dictionary) -> bool: return o.kind == "patch")
	list = list.filter(func(o: Dictionary) -> bool: return o.kind != "patch")
	var gone := " The %s is still gone." % " and the ".join(s.stats.breaks) if s.stats.breaks else ""
	var rested := "You catch your breath and recover %d. Health is %d of %d." % [Rules.RULES.healAfterFight, s.health, Rules.RULES.health]
	var title := ""
	var words := ""
	match room.type:
		"fight":
			title = "Room cleared"
			words = "%s Add a card, or use the time to patch up.%s" % [rested, gone]
		"nest":
			title = "Nest cleared"
			words = "%s Take a relic.%s" % [rested, gone]
		"salvage":
			title = "Salvage"
			words = "There is a workbench here. Weld two cards into one, or take what was left behind."
		"airlock":
			title = "Airlock"
			words = "The doors hold. You have a few quiet minutes. Health is %d of %d." % [s.health, Rules.RULES.health]
		"signal":
			title = Rules.SIGNALS[room.signal].title
			words = Rules.SIGNALS[room.signal].text.format({"who": s.edge})

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var why := Look.prose("Tap one to see what it does.")
	why.custom_minimum_size.y = 96
	var taken := [-1]
	for i in list.size():
		var p := Pick.new(Words.dress(s, list[i]))
		p.pressed.connect(func() -> void:
			taken[0] = i
			for other: Pick in row.get_children():
				other.on = other == p
			why.text = "[font_size=27][color=#e4f6ee]%s[/color][/font_size]\n%s" % [p.look.name, p.look.why]
			sheet.go.disabled = false
			sheet.go.text = p.look.name if p.look.verb == "Choose" else "%s %s" % [p.look.verb, p.look.name]
			_tick())
		row.add_child(p)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	var actions := [["Choose one", func() -> void:
		var o: Dictionary = list[taken[0]]
		sounds.play("weld" if o.kind == "weld" else "relic")
		sounds.buzz(60, 0.5)
		_leave(o)]]
	if patch and s.health < Rules.RULES.health:
		actions.append(["Patch up instead: +%d health" % mini(Rules.RULES.patch, Rules.RULES.health - s.health), func() -> void:
			sounds.play("calm")
			_leave(patch[0])])
	elif patch:
		actions.append(["Leave them", _leave.bind({})])
	_sheet(title, [Look.prose(words), gap, row, why], actions)
	sheet.go.disabled = true
	if room.type in ["fight", "nest", "salvage"] and not Look.still:
		_deal(row)


func _leave(offer: Dictionary) -> void:
	fight.show_run(Rules.take(state, offer))
	_go()


## Prizes start face down and turn over one at a time.
func _deal(row: HBoxContainer) -> void:
	for p: Pick in row.get_children():
		p.down = true
	await get_tree().create_timer(0.3).timeout
	for i in 3:
		if not is_instance_valid(row) or i >= row.get_child_count():
			return
		await row.get_child(i).turn(sounds, i)


## Everything that can be earned, and how.
func _locker(back: Callable) -> void:
	var record := "Biggest hit **%d**, %s. Longest chain **%d**." % [best.hit, best.name, best.chain] if best.hit else "Finish a goal in a run, and its prize can turn up from the next."
	var rows := Rules.UNLOCKS.map(func(u: Dictionary) -> Control:
		var got: bool = u.id in open
		var p := Words.prize(u.id)
		return _line(u.id, got, p.name if got else "Locked", p.text if got and p.has("text") else Words.sentence(p) if got else u.text))
	_sheet("Unlocks", [Look.prose(record)] + rows, [["Back", back]])


## A picture with a bold line and a plain one beside it. Dark if it isn't earned yet.
func _line(id: String, got: bool, title: String, words: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = Look.card_picture(id)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	if not got:
		icon.material = preload("res://shaders/locked.tres")
	var text := Look.prose("[font_size=22][color=#e4f6ee]%s[/color][/font_size]\n%s" % [title, words])
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(icon)
	row.add_child(text)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	return row


func _finish() -> void:
	var s := state
	var st: Dictionary = s.stats
	var won: bool = s.status == "won"
	var played: int = s.level
	if won and level == played and level < Rules.LEVELS.size():
		level += 1 # a win offers the next level up
		_save()
	var why := "The Captain is down, and the lift to the next deck is open." if won else "The threats got you." if s.health <= 0 \
		else "Only the Android is left to file the report." if s.crew else "Nobody is left to hold the line."
	var parts := [Look.prose(why)]
	for id: String in _fresh:
		var p := Words.prize(id)
		parts.append(_line(id, true, "Unlocked: " + p.name, p.text if p.has("text") else Words.sentence(p)))
	if _fresh.is_empty():
		var left := Rules.UNLOCKS.filter(func(u: Dictionary) -> bool: return not u.id in open)
		if left:
			parts.append(_line(left[0].id, false, "Next to unlock", left[0].text))
	var table := GridContainer.new()
	table.columns = 2
	table.add_theme_constant_override("v_separation", 3)
	for line: Array in [
		["Threat level", "%s, %d of %d" % [Rules.LEVELS[played - 1].name, played, Rules.LEVELS.size()]],
		["Reached", "%s, room %d of %d" % [Rules.ROOMS[Rules.room(s).type].name, s.at[0] + 1, s.map.size()]],
		["Playing time", "%d min" % maxi(1, roundi(playtime / 60))],
		["Biggest hit", "%d, %s" % [st.best, st.bestName] if st.best else "none"],
		["Your record", "%d, %s" % [best.hit, best.name] if best.hit else "none"],
		["Longest chain", "%d cards" % st.chain],
		["Turns ended at 90 or more", "%d of %d" % [st.turnsHigh, s.turns]],
		["Turns ended below 40", "%d of %d" % [st.turnsLow, s.turns]],
		["Crew broken", ", ".join(st.breaks) if st.breaks else "none"],
	]:
		var name_label := Look.label(line[0], 19, Look.SOFT)
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		table.add_child(name_label)
		var value := Look.label(line[1])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		table.add_child(value)
	parts.append(table)
	_sheet("Deck cleared" if won else "Dead air", parts, [["Try %s" % Rules.LEVELS[played].name if won and played < Rules.LEVELS.size() else "Go again", _board]])


func _menu() -> void:
	var count := {}
	for id: String in state.cards:
		count[id] = count.get(id, 0) + 1
	var cards := count.keys().map(func(id: String) -> String:
		return ("Rare " if Rules.CARDS[id].has("rare") else "") + Rules.CARDS[id].name + (" ×%d" % count[id] if count[id] > 1 else ""))
	var owned: Array = state.relics.map(func(id: String) -> Control: return Look.prose("**%s.** %s" % [Rules.RELICS[id].name, Rules.RELICS[id].text]))
	owned.append(Look.prose("**Your cards.** %s." % ", ".join(cards)))
	_sheet("Paused", owned, [
		["Keep playing", func() -> void: pass],
		["How to play", func() -> void: _sheet("How to play", _about(), [["Back", _menu]])],
		["Turn sound on" if sounds.muted else "Turn sound off", func() -> void:
			sounds.muted = not sounds.muted
			_save()
			_menu()],
		["Turn vibration off" if sounds.vibrate else "Turn vibration on", func() -> void:
			sounds.vibrate = not sounds.vibrate
			_save()
			_menu()],
		["Unlocks", _locker.bind(_menu)],
		["Try the shop", _shop],
		["Start a new run", _board],
	])


func _shop() -> void:
	var where := "This is a pretend shop, because this isn't an iPhone." if store.pretend else "This asks Apple's test shop. No money moves."
	var parts := [Look.prose("You own the full game." if store.unlocked else "One payment, no adverts, no subscription."), Look.prose(where)]
	if store.message:
		parts.append(Look.prose("**%s**" % store.message))
	var actions := []
	if not store.unlocked and not store.busy:
		if store.price:
			actions.append(["Buy for %s" % store.price, store.buy])
		actions.append(["Restore a purchase", store.restore])
	actions.append(["Back", _menu])
	_sheet("Full game", parts, actions, false, true)


# Saving. The run is saved after every move, so it can be left at any time.

func _save() -> void:
	if not _started:
		return
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_var({"v": 1, "state": state, "runs": runs, "playtime": playtime, "level": level, "best": best, "open": open, "muted": sounds.muted, "vibrate": sounds.vibrate})


func _load() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var data: Variant = FileAccess.open(SAVE, FileAccess.READ).get_var()
	return data if data is Dictionary and data.get("v") == 1 else {}
