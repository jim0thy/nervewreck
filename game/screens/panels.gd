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


func _open(title: String, parts: Array, buttons: Array) -> void:
	_shopping = false
	sheet.open(title, parts, buttons)


## The main menu, on the title screen.
func home() -> void:
	var s: Dictionary = main.state
	var line := "**Fear makes you stronger, until it breaks you.**"
	var actions := []
	if main.can_resume():
		line = "**%s, %s.** Health %d of %d. Threat level %s." % [Data.DECKS[s.floor - 1].name, "room %d" % (s.at[0] + 1) if s.at else "at the way in", s.health, s.max, Data.LEVELS[s.level - 1].name]
		if s.status in ["won", "lost"]:
			line = "**Your last run is over.** Choose what to take from it."
		actions.append(["Continue", func() -> void: main.show_run(main.state)])
		if not s.status in ["won", "lost"]:
			actions.append(["New run", board])
	else:
		if main.carry:
			line = "You bring **%s** into your next run." % Words.prize(main.carry).name
		actions.append(["New run", board] if main.runs or main.taught else ["Start", main.learn])
	var back := func() -> void: pass # the title screen is still there behind the panel
	if main.runs:
		actions.append(["Today's ship", daily])
	actions.append(["Goals %d/%d" % [main.open.size(), Data.UNLOCKS.size()], locker.bind(back)])
	actions.append(["Collection", collection.bind("Cards", back)])
	var about := [["Back", back]]
	if not main.can_resume():
		about.append(["Play the first fight", main.learn])
	actions.append(["How to play", func() -> void: _open("How to play", _about(), about)])
	actions.append(["Settings", settings.bind(back)])
	main.title.open(line, actions)


## After the first fight: the rest of what a first run needs.
func taught() -> void:
	var words := ["**That is the game.** Fear makes you stronger, until it breaks you.",
		"**When you are done, end your turn.** The tag over a threat shows what it will do. The green bar is your health."]
	_open("You lived", words.map(func(line: String) -> Control: return Look.prose(line)) + _about(["**At", "Hold"]) + [Look.prose("Best with your ringer and sound on.")], [["Pick your crew", board], ["Main menu", main.home]])


## Every rule, or only the lines that start one of these ways.
func _about(only: Array = [""]) -> Array:
	return Array(Words.ABOUT.format({"limit": Rules.limit(main.state)}).split("\n")).filter(func(line: String) -> bool:
		return only.any(func(start: String) -> bool: return line.begins_with(start))).map(func(line: String) -> Control: return Look.prose(line))


## Boarding: pick three of the four crew, and how dangerous the ship is.
func board() -> void:
	var size: int = Data.RULES.crewSize
	var on: Array = main.state.started.duplicate() if main.started else []
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_meta("wide", 4)
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	var levels := _row(3)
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
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			main.level = i + 1
			_tick()
			refresh.call())
		levels.add_child(b)
	var parts := [Look.prose("Take three. Each brings four cards."), grid, levels, about]
	if main.carry:
		parts.append(_line(main.carry, true, "You bring " + Words.prize(main.carry).name, Words.about(main.carry)))
	if main.can_resume():
		parts.append(Look.prose("**This ends the run you left on the %s.**" % Data.DECKS[main.state.floor - 1].name.to_lower()))
	_open("Who goes in?", parts, [
		["", func() -> void: main.begin(Data.CREW.keys().filter(func(who: String) -> bool: return who in on))],
		["Back", main.home]])
	refresh.call()


func _paint_level(b: Button, on: bool) -> void:
	for look: String in ["normal", "hover", "pressed"]:
		var style: Cut = b.get_theme_stylebox(look)
		style.fill = Look.RED if on else Look.DIM
	b.queue_redraw()


func _tick() -> void:
	Sounds.play("pick")


func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	return row


## Prizes, rests and signals: cards on the table, take one, or go through one more door.
func choose() -> void:
	var s: Dictionary = main.state
	var type: String = Rules.room(s).type
	var offers := Rules.offers(s)
	if not offers: # out of a nest without its relic
		var told := _room_words(s)
		if not s.pot:
			Sounds.play("door")
		_open(told[0], [Look.prose(told[1])] + ([Payday.new(s)] if s.pot else []), [["Go on", _leave.bind({})]])
		return
	var patch := {}
	if offers[-1].kind == "patch":
		patch = offers.pop_back()
	var row := _row(9)
	var why := Look.prose("Tap one to see what it does.")
	why.custom_minimum_size.y = 70 if sheet.short() else 96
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
		if not _is_moment(taken[0]):
			Sounds.play("relic")
			Sounds.feel("gain")
		_leave(taken[0])]]
	var hurt: int = s.max - s.health
	if patch and hurt > 0:
		buttons.append(["Patch up instead: +%d health" % mini(Data.RULES.patch, hurt), func() -> void:
			Sounds.play("calm")
			_leave(patch)])
	elif patch:
		buttons.append(["Leave them", _leave.bind({})])
	if Rules.can_push(s):
		buttons.append(["One more door", func() -> void:
			Sounds.play("door")
			main.show_run(Rules.push(s))])
	var words := _room_words(s)
	var parts := [Look.prose(words[1]), gap, row, why]
	var pay: Payday = null
	if s.pot and type in ["fight", "nest", "bridge"]:
		pay = Payday.new(s)
		parts.insert(1, pay)
	_open(words[0], parts, buttons)
	sheet.go.disabled = true
	if Rules.can_push(s):
		sheet.explain("A tough %s, and panic stays at %d. Win it for rare cards and a relic instead." % [Data.THREATS[Rules.beyond(s)].name, s.panic])
	if type in ["fight", "nest", "salvage", "bridge"] and not Look.still:
		_deal(row, pay)


## The title and the text for the room's choices.
func _room_words(s: Dictionary) -> Array:
	var health := "Health is %d of %d." % [s.health, s.max]
	var rested := "You catch your breath and recover %d. %s" % [Data.RULES.healAfterFight, health]
	var gone := " The %s is still gone." % " and the ".join(s.stats.breaks) if s.stats.breaks else ""
	match Rules.room(s).type:
		"fight" when s.pushed: return ["You made it back", "Rare cards and a relic, as promised. %s%s" % [health, gone]]
		"fight" when s.caught: return ["Runner caught", "It dropped everything it was carrying. %s%s" % [health, gone]]
		"bridge": return [Data.DECKS[s.floor - 1].name + " cleared", "The %s is down. Take something for the next deck. The lift ride gives you time to recover %d more.%s" % [Data.THREATS[Data.DECKS[s.floor - 1].boss].name, Data.RULES.liftHeal, gone]]
		"fight": return ["Room cleared", "%s Add a card, or use the time to patch up.%s" % [rested, gone]]
		"nest":
			var title: String = {"left": "You got out", "driven": "She drove you out"}.get(s.out, "Nest cleared")
			return [title, "%s %s%s%s" % [Words.haul(s), health if s.out else rested, " Choose which relic it was." if "relic" in s.haul else "", gone]]
		"salvage": return ["Salvage", "There is a workbench here. Weld two cards into one, or take what was left behind."]
		"airlock": return ["Airlock", "The doors hold. You have a few quiet minutes. " + health]
	var signal_: Dictionary = Data.SIGNALS[Rules.room(s).signal]
	return [signal_.title, signal_.text.format({"who": s.edge})]


## The Trader. Tap something to see what it does and what it costs, then buy it.
func trader() -> void:
	var s: Dictionary = main.state
	var grid := GridContainer.new()
	grid.columns = 3
	grid.set_meta("wide", 6)
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	var why := Look.prose("Tap something to see what it does. If you are short of scrap you can pay with nerve.")
	why.custom_minimum_size.y = 80
	var chosen := [-1]
	for i: int in s.shop.items.size():
		var item: Dictionary = s.shop.items[i]
		if item.kind == "remove":
			continue
		var look := Words.dress(s, item)
		var cost := Shop.price(s, item)
		look.merge({"tag": "Sold" if item.sold else "%d scrap" % cost, "from": [], "price": true, "sold": item.sold}, true)
		var p := Pick.new(look)
		p.pressed.connect(func() -> void:
			chosen[0] = i
			for other: Pick in grid.get_children():
				other.on = other == p
			var no := Shop.refusal(s, item)
			var words: String = look.why
			if no:
				words += " **%s.**" % no
			elif cost > s.scrap:
				words += " **You are %d short. Take it anyway, and your next fight starts at %d panic, not %d.**" % [cost - s.scrap, Shop.next_panic(s, item), s.next if s.next >= 0 else s.base]
			why.text = _headed(look.name, Look.prose(words).text, 27)
			sheet.go.disabled = no != ""
			sheet.go.text = no if no and no.length() < 22 else "Can't buy it" if no else "Pay with nerve" if cost > s.scrap else "Buy for %d scrap" % cost
			_tick())
		grid.add_child(p)
	var buttons := [["Choose something", func() -> void:
		var item: Dictionary = s.shop.items[chosen[0]]
		Sounds.play("fear" if Shop.price(s, item) > s.scrap else "scrap")
		if not _is_moment(item):
			Sounds.play("relic")
			Sounds.feel("gain")
		main.show_run(Shop.buy(s, chosen[0]))
		_celebrate(item)]]
	buttons.append(["Leave", _leave.bind({})])
	var shedding: int = s.shop.items.find_custom(func(item: Dictionary) -> bool: return item.kind == "remove")
	if not Shop.refusal(s, s.shop.items[shedding]) and Shop.price(s, s.shop.items[shedding]) <= s.scrap:
		buttons.append(["Lose a card: %d scrap" % Shop.price(s, s.shop.items[shedding]), shed.bind(shedding)])
	if Shop.can_reroll(s):
		buttons.append(["New stock: %d scrap" % Shop.reroll_price(s), func() -> void:
			Sounds.play("flip")
			main.show_run(Shop.reroll(s))])
	_open("Trader", [Look.prose("[font_size=27][color=#ffde7a]%d scrap[/color][/font_size]   Health %d of %d" % [s.scrap, s.health, s.max]), grid, why], buttons)
	sheet.go.disabled = true


## Pay to lose one card for good, so the good ones come up more often.
func shed(at: int) -> void:
	var s: Dictionary = main.state
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_meta("wide", 4)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var why := Look.prose("Fewer cards means the good ones come up more often.")
	why.custom_minimum_size.y = 74
	var chosen := [""]
	var ids := []
	for id: String in s.cards:
		if id in ids:
			continue
		ids.append(id)
		var n: int = s.cards.count(id)
		var b := Look.button(("Rare " if Data.CARDS[id].rare else "") + Data.CARDS[id].name + (" ×%d" % n if n > 1 else ""), "go")
		b.custom_minimum_size.y = 42
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
		_paint_level(b, false)
		b.pressed.connect(func() -> void:
			chosen[0] = id
			for other: Button in grid.get_children():
				_paint_level(other, other == b)
			why.text = _headed(Data.CARDS[id].name, Words.about(id), 24)
			sheet.go.disabled = false
			sheet.go.text = "Lose " + Data.CARDS[id].name
			_tick())
		grid.add_child(b)
	_open("Lose a card", [Look.prose("Pick one to leave behind for good."), grid, why], [
		["Choose a card", func() -> void:
			Sounds.play("choke")
			Sounds.play("scrap")
			main.show_run(Shop.buy(s, at, chosen[0]))],
		["Back", trader]])
	sheet.go.disabled = true


func _leave(offer: Dictionary) -> void:
	main.show_run(Rules.take(main.state, offer))
	_celebrate(offer)


## Whether taking this stops everything for a moment.
func _is_moment(offer: Dictionary) -> bool:
	return offer.get("kind", "") in ["weld", "relic", "upgrade"] or offer.has("relic")


func _celebrate(offer: Dictionary) -> void:
	if not _is_moment(offer):
		return
	if offer.kind != "weld":
		main.moment.relic(offer.get("relic", offer.id))
		return
	var stamp := ""
	if not offer.id in main.welded:
		main.welded.append(offer.id)
		main.save()
		stamp = "New weld, %d of %d" % [main.welded.size(), Data.CARDS.values().filter(func(c: Dictionary) -> bool: return c.from != []).size()]
	main.moment.weld(offer.id, stamp)


## Every card you have. In a fight, the ones that are still to be drawn stand out.
func deck(leave: String, back: Callable) -> void:
	var s: Dictionary = main.state
	var fighting: bool = s.status == "play"
	var grid := GridContainer.new()
	grid.columns = 4
	grid.set_meta("wide", 8)
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	var why := Look.prose("Tap a card to see what it does.")
	why.custom_minimum_size.y = 74
	for id: String in Data.CARDS: # always in the same order, so it says nothing about what comes next
		var n: int = s.cards.count(id)
		if not n:
			continue
		var tile := Tile.new(id, n, s.deck.count(id) if fighting else -1)
		tile.pressed.connect(func() -> void:
			for other: Tile in grid.get_children():
				other.on = other == tile
			why.text = _headed(("Rare " if Data.CARDS[id].rare else "") + Data.CARDS[id].name, Words.about(id), 27)
			_tick())
		grid.add_child(tile)
	var words := "%d cards." % s.cards.size()
	if fighting:
		words = "**%d of %d left to draw.** " % [s.deck.size(), s.cards.size()] + ("The dark ones are in your hand or already used." if s.deck else "Next time you draw, the used ones are shuffled back in.")
	_open("Your deck", [Look.prose(words), grid, why], [[leave, back]])


## Prizes start face down and turn over one at a time.
func _deal(row: HBoxContainer, pay: Payday) -> void:
	for p: Pick in row.get_children():
		p.down = true
	if pay:
		await pay.finished
	await get_tree().create_timer(0.2 if pay else 0.3).timeout
	for i in 3:
		if not is_instance_valid(row) or i >= row.get_child_count():
			return
		await row.get_child(i).turn(i)


## Every goal: the ones on show first, then what has been earned.
func locker(back: Callable) -> void:
	var best: Dictionary = main.best
	var record := "Biggest hit **%d**, %s. Longest chain **%d**." % [best.hit, best.name, best.chain] if best.hit else "Reach a goal in a run, and its prize can turn up from the next."
	var left: Array = main.goals()
	var hidden: int = Data.UNLOCKS.size() - main.open.size() - left.size()
	var parts := [Look.prose(record), _grid(1, 2, left.map(func(u: Dictionary) -> Control: return GoalRow.new(u, main.near.get(u.id, 0))), 30)]
	if hidden:
		parts.append(Look.prose("**%d more** come into view as you reach these." % hidden))
	if main.open:
		parts.append(Look.label("Earned", 27))
		parts.append(_grid(1, 2, main.open.map(func(id: String) -> Control: return _prize(id)), 30))
	_open("Goals", parts, [["Back", back]])


func _grid(columns: int, wide: int, parts: Array, gap := 7) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.set_meta("wide", wide)
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", mini(gap, 10))
	for part: Control in parts:
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(part)
	return grid


## Everything there is in the game, dark until you have met it.
func collection(tab: String, back: Callable) -> void:
	var usual := func(id: String) -> bool: return Data.plain(id) == id and not Data.CARDS[id].token
	var all := {
		"Cards": Data.CARDS.keys().filter(usual),
		"Relics": Data.RELICS.keys() + Data.UPGRADES.keys(),
		"Threats": Data.THREATS.keys(),
		"Crew": Data.CREW.keys() + Data.SUITS.keys(),
	}
	var known := func(id: String) -> bool: return id in main.found or id in main.welded or Data.CREW.has(id) or (Data.SUITS.has(id) and id in main.open)
	var tabs := _row(3)
	for name_: String in all:
		var b := Look.button(name_, "go")
		b.custom_minimum_size.y = 44
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		_paint_level(b, name_ == tab)
		b.pressed.connect(func() -> void:
			_tick()
			collection(name_, back))
		tabs.add_child(b)
	var why := Look.prose("Tap one to read about it." if tab != "Crew" else "Tap a suit you have earned to wear it.")
	why.custom_minimum_size.y = 74
	var tiles: Array = all[tab].map(func(id: String) -> Control:
		var tile := Tile.new(id, 1, -1, known.call(id))
		tile.on = tab == "Crew" and _worn(id)
		return tile)
	for tile: Tile in tiles:
		tile.pressed.connect(func() -> void:
			var id := tile.id
			if tab == "Crew" and known.call(id):
				var who: String = Data.SUITS[id].crew if Data.SUITS.has(id) else id
				main.suits = main.suits.filter(func(other: String) -> bool: return other != who) + ([who] if Data.SUITS.has(id) else [])
				main.save()
			for other: Tile in tiles:
				other.on = _worn(other.id) if tab == "Crew" else other == tile
			why.text = _headed(Words.prize(id).name if known.call(id) and not Data.CREW.has(id) and not Data.THREATS.has(id) else Data.THREATS[id].name if known.call(id) and Data.THREATS.has(id) else id if Data.CREW.has(id) else "Not found yet", _hint(id, known.call(id)), 27)
			_tick())
	var have: int = all[tab].filter(known).size()
	_open("Collection", [tabs, Look.prose("**%d of %d**" % [have, all[tab].size()]), _grid(4, 8, tiles), why], [["Back", back]])


func _worn(id: String) -> bool:
	return Data.SUITS[id].crew in main.suits if Data.SUITS.has(id) else Data.CREW.has(id) and not id in main.suits


## What the collection says about something, or where to look for it.
func _hint(id: String, known: bool) -> String:
	if known:
		if Data.CREW.has(id):
			return Data.CREW[id].role
		if Data.THREATS.has(id):
			var moves: Array = Data.THREATS[id].moves
			return "%s%d health. %s." % [Data.THREATS[id].rule + ". " if Data.THREATS[id].rule else "", Data.THREATS[id].hp, ", ".join(moves.map(func(m: Dictionary) -> String: return m.name))]
		return Words.about(id)
	var goal := Data.UNLOCKS.find_custom(func(u: Dictionary) -> bool: return u.id == id)
	if goal >= 0 and not id in main.open:
		var u: Dictionary = Data.UNLOCKS[goal]
		return "Goal: %s" % u.text if not u.has("after") or u.after in main.open else "A goal you can't see yet leads to it."
	if Data.CARDS.has(id):
		var from: Array = Data.CARDS[id].from
		if from:
			return "Weld %s." % " and ".join(from.map(func(part: String) -> String: return Data.CARDS[part].name if part in main.found else "something you haven't found"))
		return "A card for the %s." % Data.CARDS[id].crew
	if Data.THREATS.has(id):
		return "Still out there."
	return "Traders sell it." if Data.UPGRADES.has(id) else "Look in salvage rooms, nests and Traders."


## The same ship for everyone, for one day.
func daily() -> void:
	var day: int = main.day()
	var s := Rules.daily(day)
	var crew := _grid(3, 3, s.crew.map(func(who: String) -> Control:
		var p := Pick.new({"crew": who, "name": who, "role": Data.CREW[who].role})
		p.on = true
		return p), 9)
	var words := "Everyone gets the same crew and the same map today, on %s, with nothing locked. The next ship arrives at midnight, UTC." % Data.LEVELS[s.level - 1].name
	var record := "Your best today: **%d points**." % main.today.best if main.today.day == day and main.today.best else "Go as deep as you can. Rooms, bosses, kills and close calls all score."
	var parts := [Look.prose(words), crew, Look.prose(record)]
	if main.can_resume():
		parts.append(Look.prose("**This ends the run you left on the %s.**" % Data.DECKS[main.state.floor - 1].name.to_lower()))
	_open("Ship of %s" % Words.date(day), parts, [["Board the ship", main.begin_daily], ["Back", main.home]])


func _prize(id: String, before := "") -> Control:
	return _line(id, true, before + Words.prize(id).name, Words.about(id))


## A picture with a bold line and a plain one beside it. Dark if it isn't earned yet.
func _line(id: String, got: bool, title: String, words: String) -> Control:
	var row := _row(12)
	var icon := TextureRect.new()
	icon.texture = Look.prize_picture(id)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(50, 40)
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
	return "[font_size=%d][color=#fffaf0]%s[/color][/font_size]\n%s" % [font_size, title, words]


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
	var parts: Array = [Look.prose("**%s**" % Words.ending(s), 21), Report.new(s)]
	if s.daily:
		var line := " + ".join(Rules.score(s).map(func(part: Array) -> String: return "%s %d" % [part[0].to_lower(), part[1]]))
		parts.append(Look.prose("[font_size=30][color=#ffd02e]%d points[/color][/font_size]  Best today %d\n%s." % [Rules.total(s), maxi(main.today.best, Rules.total(s)), line[0].to_upper() + line.substr(1) if line else "Nothing scored"]))
	parts += main.fresh.map(_prize.bind("Unlocked: "))
	var near: Array = main.goals().slice(0, 3)
	if near:
		parts.append(Look.label("Within reach", 27))
		parts.append(_grid(1, 3, near.map(func(u: Dictionary) -> Control: return GoalRow.new(u, main.near.get(u.id, 0))), 20))
	parts.append(_table({
		"Threat level": "%s, %d of %d" % [Data.LEVELS[s.level - 1].name, s.level, Data.LEVELS.size()],
		"Playing time": "%d min" % maxi(1, roundi(main.playtime / 60)),
		"Your record hit": "%d, %s" % [best.hit, best.name] if best.hit else "none",
		"Longest chain": "%d card%s" % [st.chain, "" if st.chain == 1 else "s"],
		"Turns ended at 90 or more": "%d of %d" % [st.turnsHigh, s.turns],
		"Attacks broken": str(st.broken),
	}))
	var title := "You made it out" if won else "Nervewrecked"
	if s.daily:
		_open(title, parts, [["Try it again", func() -> void:
			main.over = true
			daily()], ["Copy result", func() -> void:
			DisplayServer.clipboard_set("Nervewreck, ship of %s: %d points, try %d. %s" % [Words.date(s.daily), Rules.total(s), main.today.tries, Words.ending(s)])
			main.toast.add("", "Copied", "Paste it to someone who thinks they can beat it.")
			finish()], ["Main menu", func() -> void:
			main.over = true
			main.save()
			main.home()]])
		return
	_open(title, parts, [["Again, same crew", keep.bind(true)], ["Change crew", keep.bind(false)]])


## Every run leaves something for the next one. Then it starts, or first you pick a crew.
func keep(same: bool) -> void:
	var s: Dictionary = main.state
	var grid := GridContainer.new()
	grid.columns = 3
	grid.set_meta("wide", 6)
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	var why := Look.prose("Tap one to see what it does.")
	why.custom_minimum_size.y = 74
	var chosen := [""]
	for id: String in Rules.keepsakes(s):
		var p := Pick.new(Words.dress(s, {"kind": "upgrade" if Data.UPGRADES.has(id) else "relic", "id": id}))
		p.pressed.connect(func() -> void:
			chosen[0] = id
			for other: Pick in grid.get_children():
				other.on = other == p
			why.text = _headed(p.look.name, Words.about(id), 27)
			sheet.go.disabled = false
			sheet.go.text = "Take " + p.look.name
			_tick())
		grid.add_child(p)
	var words := "Your next run starts with it."
	if s.carried:
		words += " The %s you brought is worn out." % Words.prize(s.carried).name
	_open("Take one thing", [Look.prose(words), grid, why], [["Choose one", func() -> void:
		main.carry = chosen[0]
		main.over = true
		main.save()
		Sounds.play("rare")
		Sounds.feel("gain")
		if same:
			main.begin(s.started)
		else:
			board()], ["Back", finish]])
	sheet.go.disabled = true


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
	var owned: Array = s.relics.map(func(id: String) -> Control: return Look.prose("**%s.** %s" % [Data.RELICS[id].name, Data.RELICS[id].text]))
	owned += s.upgrades.map(func(id: String) -> Control: return Look.prose("**%s.** %s" % [Data.UPGRADES[id].name, Data.UPGRADES[id].text]))
	if not owned:
		owned.append(Look.prose("No relics yet. Salvage rooms, nests and Traders have them."))
	var buttons := [
		["Keep playing", func() -> void: pass],
		["Your deck", deck.bind("Back", menu)],
		["How to play", func() -> void: _open("How to play", _about(), [["Back", menu]])],
		["Settings", settings.bind(menu)],
		["Goals", locker.bind(menu)],
		["Collection", collection.bind("Cards", menu)],
	]
	if store.ON:
		buttons.append(["Try the shop", shop])
	buttons.append(["Main menu", main.home])
	_open("Paused", owned, buttons)


## back opens the panel this one was opened from.
func settings(back: Callable) -> void:
	var switch := func(what: Node, setting: String) -> void:
		what.set(setting, not what.get(setting))
		main.save()
		settings(back)
	_open("Settings", [Look.prose("Fights run %s. With the music off, the heartbeat still follows your panic." % ("fast" if main.fast else "at normal speed"))], [
		["Turn music on" if Music.muted else "Turn music off", switch.bind(Music, "muted")],
		["Turn all sound on" if Sounds.muted else "Turn all sound off", switch.bind(Sounds, "muted")],
		["Fights at normal speed" if main.fast else "Speed up fights", switch.bind(main, "fast")],
		["Turn vibration off" if Sounds.vibrate else "Turn vibration on", switch.bind(Sounds, "vibrate")],
		["Back", back],
	])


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
