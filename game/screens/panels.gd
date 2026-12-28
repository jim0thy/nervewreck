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
		actions.append(["New run" if main.runs else "Start", board if main.runs else intro])
	var back := func() -> void: pass # the title screen is still there behind the panel
	actions.append(["How to play", func() -> void: _open("How to play", _about(), [["Back", back]])])
	actions.append(["Unlocks %d/%d" % [main.open.size(), Data.UNLOCKS.size()], locker.bind(back)])
	actions.append(["Settings", settings.bind(back)])
	main.title.open(line, actions)


## The few rules a first run needs.
func intro() -> void:
	_open("Before you board", [Look.prose("Turn your ringer and your sound on.")] + _about(["**Panic", "**At", "Hold"]), [["Pick your crew", board], ["Back", main.home]])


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
	Sounds.buzz(10, 0.3)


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
			Sounds.buzz(60, 0.5)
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
			Sounds.buzz(60, 0.4)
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
			Sounds.buzz(60, 0.5)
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
	var why := "The Captain is down. The ship is quiet, and you walk out of it." if won else "The threats got you." if s.health <= 0 \
		else "Only the Android is left to file the report." if s.crew else "Nobody is left to hold the line."
	var parts: Array = [Look.prose(why)] + main.fresh.map(_prize.bind("Unlocked: "))
	if not main.fresh:
		var left := Data.UNLOCKS.filter(func(u: Dictionary) -> bool: return not u.id in main.open)
		if left:
			parts.append(_line(left[0].id, false, "Next to unlock", left[0].text))
	parts.append(_table({
		"Threat level": "%s, %d of %d" % [Data.LEVELS[s.level - 1].name, s.level, Data.LEVELS.size()],
		"Reached": "%s, room %d" % [Data.DECKS[s.floor - 1].name, s.at[0] + 1],
		"Playing time": "%d min" % maxi(1, roundi(main.playtime / 60)),
		"Biggest hit": "%d, %s" % [st.best, st.bestName] if st.best else "none",
		"Your record": "%d, %s" % [best.hit, best.name] if best.hit else "none",
		"Longest chain": "%d card%s" % [st.chain, "" if st.chain == 1 else "s"],
		"Turns ended at 90 or more": "%d of %d" % [st.turnsHigh, s.turns],
		"Turns ended below 40": "%d of %d" % [st.turnsLow, s.turns],
		"Attacks broken": str(st.broken),
		"Crew broken": ", ".join(st.breaks) if st.breaks else "none",
	}))
	_open("You made it out" if won else "Nervewrecked", parts, [["Take one thing with you", keep]])


## Every run leaves something for the next one.
func keep() -> void:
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
		Sounds.buzz(200, 0.7)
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
		["Unlocks", locker.bind(menu)],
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
	_open("Settings", [Look.prose("With the music off, the heartbeat still follows your panic.")], [
		["Turn music on" if Music.muted else "Turn music off", switch.bind(Music, "muted")],
		["Turn all sound on" if Sounds.muted else "Turn all sound off", switch.bind(Sounds, "muted")],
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
