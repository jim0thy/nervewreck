extends Node
## What each panel says and does: boarding, prizes, the menu, unlocks, the shop and the end.
## A button is [label, Callable], and pressing one closes the panel first.

@onready var main: Control = get_parent()
@onready var sheet: Control = $"../Sheet"
@onready var store: Node = $"../Store"
var _shopping := false


func _ready() -> void:
	store.changed.connect(func() -> void:
		if sheet.visible and _shopping:
			shop())


func _open(title: String, parts: Array, buttons: Array, big := false) -> void:
	_shopping = false
	sheet.open(title, parts, buttons, big)


func intro() -> void:
	_open("Nervewreck", [Look.prose("**Fear makes you stronger, until it breaks you.**", 25), Look.prose("Turn your ringer and your sound on.")] + _about(), [["Start", board]], true)


func _about() -> Array:
	return Array(Words.ABOUT.format({"limit": Rules.limit(main.state)}).split("\n")).map(func(line: String) -> Control: return Look.prose(line))


## Boarding: pick three of the four crew, and how dangerous the ship is.
func board() -> void:
	main.fight.set_intro(false)
	var size: int = Data.RULES.crewSize
	var on: Array = main.state.started.duplicate() if main.started else []
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_meta("wide", 4)
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	var levels := _row(6)
	var about := Look.label("", 19, Look.SOFT)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var refresh := func() -> void:
		for p: Pick in grid.get_children():
			p.on = p.look.crew in on
		for i in levels.get_child_count():
			_paint_level(levels.get_child(i), i + 1 == main.level)
		about.text = Data.LEVELS[main.level - 1].text
		sheet.go.disabled = on.size() < size
		sheet.go.text = "Pick %d more" % (size - on.size()) if sheet.go.disabled else "Board the ship"
	for who: String in Data.CREW:
		var p := Pick.new({"crew": who, "name": who, "role": Data.CREW[who].role})
		p.pressed.connect(func() -> void:
			if who in on:
				on.erase(who)
			else:
				on.append(who)
				if on.size() > size:
					on.pop_front() # a fourth pick replaces the first
			_tick()
			refresh.call())
		grid.add_child(p)
	for i in Data.LEVELS.size():
		var b := Look.button(Data.LEVELS[i].name, "go")
		b.custom_minimum_size.y = 44
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(func() -> void:
			main.level = i + 1
			_tick()
			refresh.call())
		levels.add_child(b)
	_open("Who goes in?", [Look.prose("Take three. Each brings four cards."), grid, levels, about], [
		["", func() -> void: main.begin(Data.CREW.keys().filter(func(who: String) -> bool: return who in on))],
		["Unlocks: %d of %d" % [main.open.size(), Data.UNLOCKS.size()], locker.bind(board)]])
	refresh.call()


func _paint_level(b: Button, on: bool) -> void:
	for look: String in ["normal", "hover", "pressed"]:
		var style: Cut = b.get_theme_stylebox(look)
		style.fill = Look.RED if on else Look.RAISE
		style.top = Look.WARN if on else Look.NONE
		style.bottom = Look.BLOOD if on else Look.DARK
	b.queue_redraw()


func _tick() -> void:
	Sounds.play("pick")
	Sounds.buzz(10, 0.3)


func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	return row


## Prizes, rests and signals: cards on the table, take one.
func choose() -> void:
	var s: Dictionary = main.state
	var type: String = Rules.room(s).type
	var offers := Rules.offers(s)
	var patch := {}
	if offers[-1].kind == "patch":
		patch = offers.pop_back()
	var row := _row(9)
	var why := Look.prose("Tap one to see what it does.")
	why.custom_minimum_size.y = 96
	var taken := [{}]
	for offer: Dictionary in offers:
		var p := Pick.new(Words.dress(s, offer))
		p.pressed.connect(func() -> void:
			taken[0] = offer
			for other: Pick in row.get_children():
				other.on = other == p
			why.text = _headed(p.look.name, p.look.why, 27)
			sheet.go.disabled = false
			sheet.go.text = p.look.name if p.look.verb == "Choose" else "%s %s" % [p.look.verb, p.look.name]
			_tick())
		row.add_child(p)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	var buttons := [["Choose one", func() -> void:
		Sounds.play("weld" if taken[0].kind == "weld" else "relic")
		Sounds.buzz(60, 0.5)
		_leave(taken[0])]]
	var hurt: int = Data.RULES.health - s.health
	if patch and hurt > 0:
		buttons.append(["Patch up instead: +%d health" % mini(Data.RULES.patch, hurt), func() -> void:
			Sounds.play("calm")
			_leave(patch)])
	elif patch:
		buttons.append(["Leave them", _leave.bind({})])
	var words := _room_words(s)
	_open(words[0], [Look.prose(words[1]), gap, row, why], buttons)
	sheet.go.disabled = true
	if type in ["fight", "nest", "salvage"] and not Look.still:
		_deal(row)


## The title and the text for the room's choices.
func _room_words(s: Dictionary) -> Array:
	var health := "Health is %d of %d." % [s.health, Data.RULES.health]
	var rested := "You catch your breath and recover %d. %s" % [Data.RULES.healAfterFight, health]
	var gone := " The %s is still gone." % " and the ".join(s.stats.breaks) if s.stats.breaks else ""
	match Rules.room(s).type:
		"fight": return ["Room cleared", "%s Add a card, or use the time to patch up.%s" % [rested, gone]]
		"nest": return ["Nest cleared", "%s Take a relic.%s" % [rested, gone]]
		"salvage": return ["Salvage", "There is a workbench here. Weld two cards into one, or take what was left behind."]
		"airlock": return ["Airlock", "The doors hold. You have a few quiet minutes. " + health]
	var signal_: Dictionary = Data.SIGNALS[Rules.room(s).signal]
	return [signal_.title, signal_.text.format({"who": s.edge})]


func _leave(offer: Dictionary) -> void:
	main.show_run(Rules.take(main.state, offer))


## Prizes start face down and turn over one at a time.
func _deal(row: HBoxContainer) -> void:
	for p: Pick in row.get_children():
		p.down = true
	await get_tree().create_timer(0.3).timeout
	for i in 3:
		if not is_instance_valid(row) or i >= row.get_child_count():
			return
		await row.get_child(i).turn(i)


## Everything that can be earned, and how.
func locker(back: Callable) -> void:
	var best: Dictionary = main.best
	var record := "Biggest hit **%d**, %s. Longest chain **%d**." % [best.hit, best.name, best.chain] if best.hit else "Finish a goal in a run, and its prize can turn up from the next."
	var rows := Data.UNLOCKS.map(func(u: Dictionary) -> Control:
		return _prize(u.id) if u.id in main.open else _line(u.id, false, "Locked", u.text))
	var grid := GridContainer.new()
	grid.set_meta("wide", 2)
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 10)
	for line: Control in rows:
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(line)
	_open("Unlocks", [Look.prose(record), grid], [["Back", back]])


func _prize(id: String, before := "") -> Control:
	return _line(id, true, before + Words.prize(id).name, Words.about(id))


## A picture with a bold line and a plain one beside it. Dark if it isn't earned yet.
func _line(id: String, got: bool, title: String, words: String) -> Control:
	var row := _row(12)
	var icon := TextureRect.new()
	icon.texture = Look.card_picture(id)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not got:
		icon.material = preload("res://shaders/locked.tres")
	var text := Look.prose(_headed(title, words, 22))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(icon)
	row.add_child(text)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _headed(title: String, words: String, font_size: int) -> String:
	return "[font_size=%d][color=#e4f6ee]%s[/color][/font_size]\n%s" % [font_size, title, words]


## The end of a run, won or lost.
func finish() -> void:
	var s: Dictionary = main.state
	var st: Dictionary = s.stats
	var best: Dictionary = main.best
	var won: bool = s.status == "won"
	var harder: bool = won and s.level < Data.LEVELS.size()
	if harder and main.level == s.level:
		main.level += 1 # a win offers the next level up
		main.save()
	var why := "The Captain is down, and the lift to the next deck is open." if won else "The threats got you." if s.health <= 0 \
		else "Only the Android is left to file the report." if s.crew else "Nobody is left to hold the line."
	var parts: Array = [Look.prose(why)] + main.fresh.map(_prize.bind("Unlocked: "))
	if not main.fresh:
		var left := Data.UNLOCKS.filter(func(u: Dictionary) -> bool: return not u.id in main.open)
		if left:
			parts.append(_line(left[0].id, false, "Next to unlock", left[0].text))
	parts.append(_table({
		"Threat level": "%s, %d of %d" % [Data.LEVELS[s.level - 1].name, s.level, Data.LEVELS.size()],
		"Reached": "%s, room %d of %d" % [Data.ROOMS[Rules.room(s).type].name, s.at[0] + 1, s.map.size()],
		"Playing time": "%d min" % maxi(1, roundi(main.playtime / 60)),
		"Biggest hit": "%d, %s" % [st.best, st.bestName] if st.best else "none",
		"Your record": "%d, %s" % [best.hit, best.name] if best.hit else "none",
		"Longest chain": "%d cards" % st.chain,
		"Turns ended at 90 or more": "%d of %d" % [st.turnsHigh, s.turns],
		"Turns ended below 40": "%d of %d" % [st.turnsLow, s.turns],
		"Crew broken": ", ".join(st.breaks) if st.breaks else "none",
	}))
	_open("Deck cleared" if won else "Dead air", parts, [["Try %s" % Data.LEVELS[s.level].name if harder else "Go again", board]])


func _table(lines: Dictionary) -> GridContainer:
	var table := GridContainer.new()
	table.columns = 2
	table.set_meta("wide", 4)
	table.add_theme_constant_override("h_separation", 30)
	table.add_theme_constant_override("v_separation", 3)
	for title: String in lines:
		var left := Look.label(title, 19, Look.SOFT)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(left)
		var right := Look.label(lines[title])
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		table.add_child(right)
	return table


func menu() -> void:
	var s: Dictionary = main.state
	var cards := []
	for id: String in s.cards:
		var n: int = s.cards.count(id)
		var line: String = ("Rare " if Data.CARDS[id].rare else "") + Data.CARDS[id].name + (" ×%d" % n if n > 1 else "")
		if not line in cards:
			cards.append(line)
	var owned: Array = s.relics.map(func(id: String) -> Control: return Look.prose("**%s.** %s" % [Data.RELICS[id].name, Data.RELICS[id].text]))
	owned.append(Look.prose("**Your cards.** %s." % ", ".join(cards)))
	_open("Paused", owned, [
		["Keep playing", func() -> void: pass],
		["How to play", func() -> void: _open("How to play", _about(), [["Back", menu]])],
		["Turn sound on" if Sounds.muted else "Turn sound off", _switch.bind("muted")],
		["Turn vibration off" if Sounds.vibrate else "Turn vibration on", _switch.bind("vibrate")],
		["Unlocks", locker.bind(menu)],
		["Try the shop", shop],
		["Start a new run", board],
	])


func _switch(setting: String) -> void:
	Sounds.set(setting, not Sounds.get(setting))
	main.save()
	menu()


func shop() -> void:
	var where := "This is a pretend shop, because this isn't an iPhone." if store.pretend else "This asks Apple's test shop. No money moves."
	var parts := [Look.prose("You own the full game." if store.unlocked else "One payment, no adverts, no subscription."), Look.prose(where)]
	if store.message:
		parts.append(Look.prose("**%s**" % store.message))
	var buttons := []
	if not store.unlocked and not store.busy:
		if store.price:
			buttons.append(["Buy for %s" % store.price, store.buy])
		buttons.append(["Restore a purchase", store.restore])
	buttons.append(["Back", menu])
	_open("Full game", parts, buttons)
	_shopping = true
