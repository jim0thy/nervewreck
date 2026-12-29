extends Control
## Choosing something, and the Trader: a whole screen of its own. Things lie on the table, the
## one you touch comes to you, and what you take flies to where it belongs.
## panels.gd decides what is on offer and what taking it does.

const ZOOM := 1.5 ## cards are drawn this big, and shown smaller until one is picked
const CARD := Vector2(112, 172) * ZOOM
const STRIP := 46.0 ## health, scrap and cards along the top
const TALK := { ## what the Trader says
	"hello": ["Look all you like. Looking is free.", "You are still breathing. Good for business.", "Everything here had an owner once.", "Quick. They heard you come in."],
	"sold": ["A fine choice.", "It is yours. No returns.", "That one kept its last owner alive. Mostly.", "Pleasure."],
	"nerve": ["Your nerve will do nicely.", "Scared? That spends too."],
	"stock": ["Fresh off the lower decks.", "I kept these back for you."],
}

var up := false
var busy := false ## something is being taken or paid for
var _s := {}
var _trade := false
var _title := ""
var _safe := Rect2(0, 0, 390, 844)
var _picks: Array[Pick] = []
var _spots := {} # pick: [place of its middle, size, speed]
var _on := -1 # the one that is picked
var _colour := Color("1a1626")
var _light := Color("1a1626")
var _t := 0.0
var _fresh := 0 # frames until the words know how tall they are
var _in := 0.0
var _scrap := 0.0 # the counter, on its way down or up
var _health := 0.0
var _cards := 0
var _bumps := {"scrap": 0.0, "health": 0.0, "cards": 0.0}
var _mood := "calm"
var _nod := 0.0
var _shake := 0.0
var _flash := Color(0, 0, 0, 0)
var _beam: Pick # a rare card about to turn over
var _bolts: Array = [] # scrap in the air: [from, to, age, what it does when it lands]
var _stars: Array = [] # [place, colour, age, size]
var _bits: Array = [] # [place, speed, colour, life]
var _pay: Payday
var _take := Callable()
var _back := Control.new()
var _table := Control.new() # what lies on it
var _head := Control.new()
var _over := Control.new() # everything that flies
var _say := Look.prose("", 18)
var _foot := VBoxContainer.new()
var _go: Button


func _ready() -> void:
	for sheet: Control in [_back, _table, _head, _over]:
		sheet.set_anchors_preset(PRESET_FULL_RECT)
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	_head.draw.connect(_draw_head)
	_over.draw.connect(_draw_over)
	add_child(_back)
	add_child(_head)
	add_child(_table)
	add_child(_say)
	add_child(_foot)
	add_child(_over)
	_foot.add_theme_constant_override("separation", 10)
	_foot.minimum_size_changed.connect(_layout)
	resized.connect(_layout)
	set_process(false)
	hide()


func fit(safe: Rect2) -> void:
	_safe = safe
	_layout()


## Prizes: take one, or do one of the other things. looks come from Words.dress(). take is called
## with the place of the one that was chosen, once it has flown home.
func offer(s: Dictionary, title: String, words: String, looks: Array, take: Callable, others: Array, note: String, pay: Payday, hidden: bool) -> void:
	_open(s, false, title)
	_take = take
	_say.text = words
	_pay = pay
	if pay:
		_table.add_child(pay)
	for i in looks.size():
		_lay(looks[i], i)
		_picks[i].flip = 0.0 if hidden and not Look.still else 1.0
	_buttons("Choose one", others, note)
	_layout(true)
	Sounds.play("slam3", 0.8)
	Sounds.feel("thud")
	_enter()


## The Trader's shelves. items are [look, price in scrap, what stops you or ""].
func trade(s: Dictionary, items: Array, buy: Callable, others: Array) -> void:
	var again := up and _trade and _picks.size() == items.size()
	if not again:
		_open(s, true, "Trader")
		_say.text = _line("hello")
		_mood = "calm"
	else:
		_s = s
		_cards = s.cards.size()
	_take = buy
	_buttons("Choose something", others, "")
	_on = -1
	for i in items.size():
		var look: Dictionary = items[i]
		if again:
			_picks[i].on = false
		if again and _picks[i].look.icon == look.icon and _picks[i].look.name == look.name:
			_picks[i].look = look
			_picks[i].stamp = 1.0 if look.sold else 0.0
			_picks[i].queue_redraw()
		elif again:
			_restock(i, look)
		else:
			_lay(look, i)
	_layout(not again)
	if not again:
		_enter()


func close() -> void:
	up = false
	busy = false
	hide()
	set_process(false)
	_clear()


func _clear() -> void:
	for old in _table.get_children():
		_table.remove_child(old)
		old.queue_free()
	_picks.clear()
	_spots.clear()
	_beam = null
	_pay = null
	_bolts.clear()
	_stars.clear()
	_bits.clear()
	_on = -1


func _open(s: Dictionary, trade_: bool, title: String) -> void:
	_clear()
	_s = s
	_trade = trade_
	_title = title
	_scrap = s.scrap
	_health = s.health
	_cards = s.cards.size()
	_t = 0
	_fresh = 3
	_in = 0
	_flash = Color(0, 0, 0, 0)
	_colour = Color("3a2a16") if trade_ else (Page.LIGHT[Page.setting(s)][0] as Color).darkened(0.3)
	_light = _colour
	up = true
	busy = false
	show()
	set_process(true)


func _lay(look: Dictionary, i: int) -> void:
	var p := Pick.new(look)
	p.size = CARD
	p.zoom = ZOOM
	p.pressed.connect(func() -> void: _touch(_picks.find(p)))
	_table.add_child(p)
	_picks.append(p)
	_spots[p] = [Vector2.ZERO, 1.0, Vector2.ZERO, i]


func _buttons(main_: String, others: Array, note: String) -> void:
	for old in _foot.get_children():
		_foot.remove_child(old)
		old.queue_free()
	_go = Look.button(main_, "go")
	_go.disabled = true
	_go.pressed.connect(_confirm)
	_foot.add_child(_go)
	if others:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_foot.add_child(row)
		for part: Array in others:
			var b := Look.button(part[0], "alt")
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.size_flags_stretch_ratio = maxf(6, part[0].length())
			b.add_theme_font_size_override("font_size", 19 if others.size() > 1 else 23)
			b.pressed.connect(func() -> void:
				if not busy:
					part[1].call())
			row.add_child(b)
			if note and part == others[-1]:
				b.add_theme_color_override("font_color", Look.GOLD)
	if note:
		var line := Look.prose(note, 16)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_foot.add_child(line)


# Where things go

func _layout(at_once := false) -> void:
	if not up:
		return
	var wide := Look.shape(_safe) != Look.PHONE
	var across := minf(_safe.size.x - 32, 620.0 if wide else 460.0)
	_foot.size.x = minf(across, 480)
	var tall := _foot.get_combined_minimum_size().y
	_foot.size = Vector2(minf(across, 480), tall)
	_foot.position = Vector2(_safe.get_center().x - _foot.size.x / 2, minf(_safe.end.y, size.y - 14) - tall - 2)
	if _trade:
		_lay_shop()
	else:
		_lay_prizes(across)
	if at_once:
		for p in _picks:
			var spot: Array = _spots[p]
			p.scale = Vector2.ONE * spot[1]
			p.position = spot[0] - CARD / 2 + (Vector2.ZERO if Look.still else Vector2(0, size.y))
			spot[2] = Vector2.ZERO
	_head.queue_redraw()


func _title_y() -> float:
	return _safe.position.y + STRIP + 40


func _lay_prizes(across: float) -> void:
	var y := _title_y() + 40
	_say.size = Vector2(across, 0)
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var told := _say.get_content_height()
	var below := 0.0
	if _on < 0:
		_say.position = Vector2(_safe.get_center().x - across / 2, y)
		y += told + 12
	else: # what it does goes under it
		below = maxf(told, 96) + 14
		_say.position = Vector2(_safe.get_center().x - across / 2, _foot.position.y - below)
		y += 4
	if _pay:
		_pay.size.x = across
		_pay.position = Vector2(_safe.get_center().x - across / 2, y)
		y += _pay.custom_minimum_size.y + 12
	var room := Rect2(_safe.position.x + 14, y, _safe.size.x - 28, _foot.position.y - below - y - 14)
	var n := _picks.size()
	var each := minf(minf((room.size.x - 10 * (n - 1)) / n / CARD.x, (room.size.y - 10) / CARD.y), 1.0)
	var sizes := []
	for i in n:
		sizes.append(each)
	if _on >= 0: # it comes to you, and the others draw back
		var hero := minf(1.15 if wide_() else 1.0, (room.size.y - 6) / CARD.y)
		var left := (room.size.x - 10 * (n - 1) - hero * CARD.x) / maxi(1, n - 1) / CARD.x
		for i in n:
			sizes[i] = hero if i == _on else minf(each * 0.8, left)
	var full: float = sizes.reduce(func(sum: float, k: float) -> float: return sum + k * CARD.x, 0.0) + 12 * (n - 1)
	var x := room.get_center().x - full / 2
	for i in n:
		var w: float = sizes[i] * CARD.x
		_spots[_picks[i]][0] = Vector2(x + w / 2, room.position.y + room.size.y * 0.5)
		_spots[_picks[i]][1] = sizes[i]
		x += w + 12


func wide_() -> bool:
	return Look.shape(_safe) != Look.PHONE


## How much of the screen the Trader has, above the counter.
func _corner() -> float:
	return clampf(_safe.size.y * 0.29, 150, 270)


func _lay_shop() -> void:
	var top := _safe.position.y + STRIP + 4
	var counter := top + _corner()
	var face := _corner() * 1.02
	var left := _safe.position.x + face * 0.9 + 14
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_say.size = Vector2(minf(_safe.end.x - 24 - left, 420), 0)
	_say.position = Vector2(left + 6, top + 16)
	var n := _picks.size()
	var columns := n if Look.shape(_safe) == Look.WIDE else mini(3, n)
	var rows := ceili(n / float(columns))
	var room := Rect2(_safe.position.x + 12, counter + 16, _safe.size.x - 24, _foot.position.y - counter - 30)
	var each := minf(minf((room.size.x - 12 * (columns - 1)) / columns / CARD.x, (room.size.y - 14 * (rows - 1)) / rows / CARD.y), 0.95)
	var gap := Vector2(minf(34, (room.size.x - each * CARD.x * columns) / maxi(1, columns - 1)), minf(26, (room.size.y - each * CARD.y * rows) / maxi(1, rows)))
	for i in n:
		var row := i / columns
		var here := mini(columns, n - row * columns)
		var wide := here * each * CARD.x + (here - 1) * gap.x
		_spots[_picks[i]][0] = Vector2(room.get_center().x - wide / 2 + (i % columns) * (each * CARD.x + gap.x) + each * CARD.x / 2,
			room.position.y + each * CARD.y / 2 + row * (each * CARD.y + gap.y))
		_spots[_picks[i]][1] = each * (1.1 if i == _on else 1.0)


# What happens

## Things land on the table one by one, and prizes that lie face down turn over.
func _enter() -> void:
	_say.modulate.a = 1
	Motion.rise(_say, 0.2)
	if Look.still:
		return
	for i in _foot.get_child_count():
		Motion.rise(_foot.get_child(i), 0.3 + i * 0.07, 60)
	var mine := _picks.duplicate()
	for i in mine.size():
		_later(0.14 + i * 0.09, func() -> void:
			Sounds.play("deal"))
		_later(0.38 + i * 0.09, func() -> void:
			if mine == _picks:
				Sounds.play("stamp", 0.7))
	if not mine or mine[0].flip == 1.0:
		return
	busy = true
	if _pay and not _pay.done:
		await _pay.finished
	await _wait(0.3 if _pay else 0.55)
	for i in mine.size():
		if mine != _picks:
			return
		await _reveal(mine[i], i)
	busy = false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _later(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(what)


## One card turns over. A rare one makes you wait for it.
func _reveal(p: Pick, nth: int) -> void:
	var colour: Color = Look.CREW[p.look.crew][0]
	if p.look.rare:
		_beam = p
		Sounds.play("hush")
		Sounds.feel("warn")
		Music.duck(1.0)
		await _wait(0.62)
		if not is_instance_valid(p):
			return
	var t := p.create_tween()
	t.tween_property(p, "flip", 0.5, 0.08).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		var at: Vector2 = _spots[p][0]
		if p.look.rare:
			Sounds.play("rare")
			Sounds.play("slam5")
			Sounds.feel("kill")
			_flash = Color(Look.GOLD, 0.85)
			_shake = 1.0
			_star(at, Look.GOLD, 210)
			_burst(at, Look.GOLD, 40)
		else:
			Sounds.note("flip", nth * 3)
			Sounds.feel("tap")
			_star(at, colour, 105)
		_spots[p][2] += Vector2(0, -420))
	t.tween_property(p, "flip", 1.0, 0.1).set_ease(Tween.EASE_OUT)
	p.glare = 1.0
	t.tween_property(p, "glare", 0.0, 0.22)
	await t.finished
	if p.look.rare:
		_beam = null
		await _wait(0.2)


## A card is touched: it comes forward and says what it does. Touch it again to take it.
func _touch(i: int) -> void:
	if busy or i < 0:
		return
	if i == _on and not _go.disabled:
		_confirm()
		return
	_on = i
	for other in _picks:
		other.on = other == _picks[i]
	var p := _picks[i]
	p.move_to_front()
	var look: Dictionary = p.look
	Sounds.play("pick")
	Sounds.note("tick", [0, 3, 5, 7, 10, 12][i % 6], 0.7)
	Sounds.feel("tap")
	_spots[p][2] += Vector2(0, -300)
	_light = (Look.GOLD if look.rare else Look.CREW[look.crew][0] if look.crew else Color("4a7a9a")).darkened(0.42)
	if _trade:
		_light = _light.lerp(Color("3a2a16"), 0.55)
		_mood = "calm"
		_nod = 1.0
	_say.text = "%s\n%s" % [Look.loud(look.name, 27, Look.GOLD if look.rare else Look.TEXT), look.why]
	Motion.rise(_say, 0.0, 14)
	_go.disabled = look.get("no", "") != ""
	_go.text = look.do if look.has("do") else look.name if look.verb == "Choose" else "%s %s" % [look.verb, look.name]
	var room := _foot.size.x - 40
	_go.add_theme_font_size_override("font_size", mini(32, int(32 * room / Look.measure(_go.text, 32, true))))
	Motion.bump(_go, 1.05)
	_layout()


func _confirm() -> void:
	if busy or _on < 0:
		return
	busy = true
	var i := _on
	var p := _picks[i]
	if _trade:
		await _pay_for(p)
	else:
		for other in _picks: # the rest fall away
			if other != p:
				_spots[other][0] += Vector2(signf(other.position.x - p.position.x) * 60, size.y)
		Sounds.play("whoosh", 0.8)
	if not is_instance_valid(p) or not up:
		return
	if p.look.moment: # that has a screen of its own
		_take.call(i)
		busy = false
		return
	Sounds.play("relic")
	Sounds.feel("gain")
	if p.look.crew and p.look.has("card"):
		await _send_home(p)
	else:
		_star(_middle(p), Look.GREEN if p.look.icon == "bandage" else Look.GOLD, 150)
		p.glare = 0.8
		p.create_tween().tween_property(p, "glare", 0.0, 0.3)
		await _wait(0.4)
	busy = false
	_take.call(i)


func _middle(p: Pick) -> Vector2:
	return p.position + CARD / 2


## The card comes up to your face for a moment, then goes to your deck.
func _send_home(p: Pick) -> void:
	var it := p
	if _trade: # the shelf keeps its sold sign
		it = Pick.new(p.look.merged({"sold": false}, true))
		it.look.erase("price")
		it.size = CARD
		it.zoom = ZOOM
		it.position = p.position
		it.scale = p.scale
		_over.add_child(it)
	else:
		_spots.erase(p)
	var home := _deck_spot()
	if not Look.still:
		_light = Look.CREW[p.look.crew][0].darkened(0.3)
		var t := it.create_tween()
		t.tween_property(it, "position", Vector2(_safe.get_center().x, _safe.position.y + _safe.size.y * 0.42) - CARD / 2, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.parallel().tween_property(it, "scale", Vector2(1.25, 1.25), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_callback(func() -> void:
			_star(_middle(it), Look.CREW[p.look.crew][0], 230)
			_burst(_middle(it), Look.GOLD, 26)
			Sounds.play("slam3")
			_shake = 0.6)
		t.tween_property(it, "scale", Vector2(1.3, 1.3), 0.3)
		t.tween_property(it, "position", home - CARD / 2, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		t.parallel().tween_property(it, "scale", Vector2(0.12, 0.12), 0.24).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(it, "rotation", 0.6, 0.24)
		await t.finished
	it.hide()
	_cards += 1
	_bumps.cards = 1.0
	_star(home, Look.GOLD, 52)
	Sounds.play("deal")
	Sounds.note("link", 7)
	Sounds.feel("tap")
	if it != p:
		it.queue_free()
	await _wait(0.26)


## Scrap flies out of your pocket, one piece at a time, and the stamp comes down.
func _pay_for(p: Pick) -> void:
	var cost: int = p.look.price
	var have: int = mini(cost, _s.scrap)
	var pieces := mini(have, 12)
	var from := _purse_spot()
	if cost > have:
		_mood = "keen"
		_say.text = "%s\n%s" % [Look.loud("Paid with nerve", 27, Look.WARN), _line("nerve")]
		Sounds.play("fear")
		Sounds.feel("warn")
		_flash = Color(Look.RED, 0.6)
		_shake = 0.7
	if not Look.still:
		for i in pieces:
			_bolts.append([from, _middle(p) + Vector2(randf_range(-26, 26), randf_range(-30, 30)), -i * 0.05, func() -> void:
				Sounds.note("tick", mini(i, 9) * 1.5)
				_spots[p][2] += Vector2(randf_range(-60, 60), 120)])
		if pieces:
			Sounds.play("scrap")
			create_tween().tween_property(self, "_scrap", float(_s.scrap - have), pieces * 0.05 + 0.1)
		await _wait(pieces * 0.05 + 0.3)
		if not is_instance_valid(p):
			return
		var t := p.create_tween()
		t.tween_property(p, "stamp", 1.0, 0.1).set_ease(Tween.EASE_IN)
		await t.finished
	p.stamp = 1.0
	_scrap = _s.scrap - have
	Sounds.play("slam3")
	Sounds.play("stamp")
	Sounds.feel("thud")
	_shake = maxf(_shake, 0.8)
	_star(_middle(p), Look.RED, 120)
	if cost <= have:
		_mood = "glad"
		_say.text = "%s\n%s" % [Look.loud("Sold", 27, Look.GOLD), _line("sold")]
	_nod = 1.0
	Motion.rise(_say, 0.0, 12)
	await _wait(0.3)


## The Trader puts something new in this place.
func _restock(i: int, look: Dictionary) -> void:
	var p := _picks[i]
	if i == 0 or _mood != "glad":
		_mood = "glad"
		_say.text = _line("stock")
		create_tween().tween_property(self, "_scrap", float(_s.scrap), 0.3)
	if Look.still:
		p.look = look
		p.stamp = 0
		p.queue_redraw()
		return
	var t := p.create_tween()
	t.tween_interval(i * 0.09)
	t.tween_callback(func() -> void: Sounds.note("flip", i * 2))
	t.tween_property(p, "flip", 0.0, 0.1)
	t.tween_callback(func() -> void:
		p.look = look
		p.stamp = 0
		p.on = false
		_spots[p][2] += Vector2(0, -350))
	t.tween_interval(0.12)
	t.tween_property(p, "flip", 1.0, 0.16)
	t.tween_callback(func() -> void: _star(_middle(p), Look.CREW[look.crew][0], 80))


func _line(kind: String) -> String:
	return TALK[kind].pick_random()


# Moving and drawing

func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	if _fresh:
		_fresh -= 1
		_layout(true)
		return
	_t += delta
	_in = 1.0 if Look.still else minf(1, _in + delta * 5)
	_colour = _colour.lerp(_light, 1 - exp(-delta * 7))
	_nod = move_toward(_nod, 0, delta * 2.6)
	_shake = move_toward(_shake, 0, delta * 3.2)
	_flash.a = move_toward(_flash.a, 0, delta * 3)
	_health = move_toward(_health, _s.health, delta * 30)
	for key: String in _bumps:
		_bumps[key] = move_toward(_bumps[key], 0, delta * 4)
	for p: Pick in _spots:
		_follow(p, delta)
	for bolt: Array in _bolts:
		bolt[2] += delta
		if bolt[2] > 0.26:
			bolt[3].call()
	_bolts = _bolts.filter(func(bolt: Array) -> bool: return bolt[2] <= 0.26)
	for star: Array in _stars:
		star[2] += delta
	_stars = _stars.filter(func(star: Array) -> bool: return star[2] < 0.34)
	for bit: Array in _bits:
		bit[0] += bit[1] * delta
		bit[1] += Vector2(0, 700) * delta
		bit[3] -= delta
	_bits = _bits.filter(func(bit: Array) -> bool: return bit[3] > 0)
	if _trade:
		_say.position.x = _safe.position.x + _corner() * 0.918 + 20
	var jolt := Vector2(sin(_t * 91), cos(_t * 77)) * 11 * _shake if not Look.still else Vector2.ZERO
	_table.position = jolt
	_head.position = jolt * 0.5
	_back.queue_redraw()
	_head.queue_redraw()
	_over.queue_redraw()


func _follow(p: Pick, delta: float) -> void:
	var spot: Array = _spots[p]
	var to: Vector2 = spot[0] - CARD / 2
	if Look.still:
		p.position = to
		p.scale = Vector2.ONE * spot[1]
		return
	if _t < 0.1 + spot[3] * 0.09: # they come one by one
		return
	var gap := to - p.position
	spot[2] += (gap * 300 - spot[2] * 25) * delta
	p.position += spot[2] * delta
	p.scale = p.scale.lerp(Vector2.ONE * spot[1] * (1.12 if p == _beam else 1.0), 1 - exp(-delta * 14))
	var tremble := sin(_t * 70) * 0.035 if p == _beam else 0.0
	var rest := sin(_t * 1.3 + spot[3] * 1.9) * 0.012 if not p.on else sin(_t * 2.1) * 0.02
	p.rotation = lerpf(p.rotation, rest + clampf(spot[2].x * 0.0003, -0.2, 0.2), 1 - exp(-delta * 14)) + tremble
	var dim := 0.5 if _beam and p != _beam else 0.72 if _on >= 0 and not p.on and not _trade else 1.0
	p.modulate = p.modulate.lerp(Color(dim, dim, dim), 1 - exp(-delta * 12))


func _star(at: Vector2, colour: Color, wide: float) -> void:
	if not Look.still:
		_stars.append([at, colour, 0.0, wide, randf() * TAU])


func _burst(at: Vector2, colour: Color, count: int) -> void:
	if Look.still:
		return
	for i in count:
		_bits.append([at, Vector2.from_angle(randf() * TAU) * randf_range(140, 560) - Vector2(0, 160), colour if i % 3 else Color.WHITE, randf_range(0.4, 0.8)])


func _purse_spot() -> Vector2:
	return _safe.position + Vector2(_safe.size.x * 0.5 - 14, STRIP / 2 + 4)


func _deck_spot() -> Vector2:
	return Vector2(_safe.end.x - 36, _safe.position.y + STRIP / 2 + 6)


func _draw_back() -> void:
	var land := ease(_in, 0.4)
	_back.draw_rect(Rect2(Vector2.ZERO, size), Color(_colour.darkened(0.25), land))
	var middle := Vector2(_safe.get_center().x, _safe.position.y + _safe.size.y * 0.48)
	if _on >= 0 and not _trade and _on < _picks.size():
		middle = _middle(_picks[_on])
	if _beam:
		middle = _middle(_beam)
	var far := size.length() * 1.5
	_back.draw_set_transform(middle, 0.0 if Look.still else _t * 0.06)
	_back.draw_texture_rect(Look.picture("rays"), Rect2(-far / 2, -far / 2, far, far), false, Color(1, 1, 1, (0.5 if _trade else 1.0) * land))
	_back.draw_set_transform(Vector2.ZERO)
	if not Look.still:
		for i in 14: # dust in the light
			var drift := fmod(_t * (0.02 + 0.012 * (i % 5)) + i * 0.137, 1.0)
			var at := Vector2(fmod(i * 0.381, 1.0) * size.x + sin(_t + i) * 14, size.y * (1 - drift))
			_back.draw_circle(at, 1.5 + i % 3, Color(Look.TEXT, 0.22 * sin(drift * PI) * land))
	if _beam: # light leaks out from under it
		var k := 0.6 + 0.4 * sin(_t * 40)
		for i in 10:
			var a := TAU * i / 10 + _t * 1.4
			_back.draw_colored_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(a - 0.09) * far, middle + Vector2.from_angle(a + 0.09) * far]), Color(Look.GOLD, 0.3 * k + 0.12))
	if _trade:
		_draw_shop()


func _draw_shop() -> void:
	var top := _safe.position.y + STRIP + 4
	var counter := top + _corner()
	var wall := Rect2(0, 0, size.x, counter)
	var picture := Look.picture("scene-stall")
	var k := maxf(wall.size.x / 600, wall.size.y / 340)
	_back.draw_rect(wall, Color("8a5e24"))
	_back.draw_texture_rect_region(picture, wall, Rect2(Vector2(750, 425) - wall.size / k * 1.25, wall.size / k * 2.5))
	var slide := (1 - ease(_in, 0.3)) * -260
	var tall := _corner() * 1.06
	var wide := tall * 250 / 235
	var breath := 0.0 if Look.still else sin(_t * 1.7) * 0.01
	var nod := sin(_nod * PI) * 9
	_back.draw_texture_rect(Look.picture("trader-" + _mood), Rect2(_safe.position.x - 14 + slide - wide * breath / 2, counter - tall * (1 + breath) + 5 + nod, wide * (1 + breath), tall * (1 + breath)), false)
	# What the Trader says
	var box := Rect2(_say.position - Vector2(14, 12), Vector2(_safe.end.x - _say.position.x + 4, maxf(64, _say.get_content_height() + 24)))
	box.size.x = minf(box.size.x, _say.size.x + 28)
	var mouth := Vector2(box.position.x, minf(box.end.y - 14, counter - _corner() * 0.4))
	var talk := Look.cut(box, 5)
	Look.draw_shape(_back, PackedVector2Array([mouth + Vector2(4, -14), mouth + Vector2(4, 12), mouth + Vector2(-20, 6)]), Look.PANEL, Look.INK, 5)
	Look.draw_shape(_back, talk, Look.PANEL, Look.INK, 4, 4)
	_back.draw_colored_polygon(PackedVector2Array([mouth + Vector2(6, -11), mouth + Vector2(6, 9), mouth + Vector2(-14, 5)]), Look.PANEL)
	# The counter, and a shelf under each row
	_back.draw_rect(Rect2(0, counter, size.x, size.y - counter), Color("1c1420"))
	_back.draw_texture_rect(Look.picture("rays"), Rect2(size.x / 2 - size.y * 0.7, counter - size.y * 0.35, size.y * 1.4, size.y * 1.4), false, Color(1, 0.8, 0.5, 0.35))
	_plank(counter, 13)
	var rows := {}
	for p: Pick in _picks:
		var spot: Array = _spots[p]
		rows[roundi(spot[0].y)] = spot[0].y + CARD.y * _picks[0 if _on != 0 or _picks.size() < 2 else 1].scale.y / 2
	for y: float in rows.values():
		_plank(y + 1, 8)


func _plank(y: float, tall: float) -> void:
	_back.draw_rect(Rect2(-4, y, size.x + 8, tall + 7), Look.INK)
	_back.draw_rect(Rect2(-4, y + 3, size.x + 8, tall), Color("a0662c"))
	_back.draw_rect(Rect2(-4, y + 3, size.x + 8, tall * 0.35), Color("d89a54"))


## Health, scrap and cards, and the title.
func _draw_head() -> void:
	var y := _safe.position.y + STRIP / 2 + 4
	_head.draw_rect(Rect2(-20, -20, size.x + 40, _safe.position.y + STRIP + 22), Look.INK)
	_head.draw_line(Vector2(-20, _safe.position.y + STRIP + 2), Vector2(size.x + 20, _safe.position.y + STRIP + 2), Look.GOLD, 3)
	var x := _safe.position.x + 16
	var k := 1 + 0.4 * float(_bumps.health)
	for part: Rect2 in [Rect2(x + 7, y - 11, 8, 22), Rect2(x, y - 4, 22, 8)]:
		_head.draw_rect(part, Look.GREEN)
	Look.text(_head, Vector2(x + 30, y), "%d/%d" % [roundi(_health), _s.max], int(26 * k), Look.MINT, HORIZONTAL_ALIGNMENT_LEFT, 0)
	if not _pay:
		var at := _purse_spot()
		k = 1 + 0.4 * float(_bumps.scrap)
		_head.draw_texture_rect(Look.picture("mark-haul-scrap"), Rect2(at - Vector2(14, 14) * k, Vector2(28, 28) * k), false)
		Look.text(_head, at + Vector2(20, 0), str(roundi(_scrap)), int(32 * k), Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 0)
	var deck := _deck_spot()
	k = 1 + 0.5 * float(_bumps.cards)
	_head.draw_set_transform(deck, 0, Vector2(k, k))
	for i in 3:
		Look.rounded(_head, Rect2(-16 + i * 3, -14 - i * 2, 24, 32), Look.EMBER if i == 2 else Look.TEXT, Look.INK, 2, 4)
	Look.inked(_head, Vector2(2, -1), str(_cards), 24, Look.GOLD, 6)
	_head.draw_set_transform(Vector2.ZERO)
	if _trade:
		return
	var land := 1.0 if Look.still else clampf(_t / 0.14, 0, 1)
	var big := mini(56, int(56 * (_safe.size.x - 50) / Look.measure(_title, 56, true)))
	var grow := lerpf(2.2, 1, land * land) + (0.0 if Look.still else 0.08 * maxf(0, 1 - absf(_t - 0.2) / 0.08))
	_head.draw_set_transform(Vector2(_safe.get_center().x, _title_y()), -0.03, Vector2(grow, grow))
	Look.inked(_head, Vector2.ZERO, _title, big, Color(Look.TEXT, land), 13)
	_head.draw_set_transform(Vector2.ZERO)


func _draw_over() -> void:
	for star: Array in _stars:
		var t: float = star[2] / 0.34
		var out: float = star[3] * (0.5 + 0.6 * ease(t, 0.3))
		if t < 0.5:
			var points := PackedVector2Array()
			for i in 26: # only its rim, so that what is behind it stays in sight
				points.append(star[0] + Vector2.from_angle(star[4] + TAU * i / 26) * out * (1.0 if i % 2 else 0.72))
			points.append(points[0])
			_over.draw_polyline(points, Look.INK, 15 * (1 - t), true)
			_over.draw_polyline(points, Look.TEXT if t < 0.15 else star[1], 8 * (1 - t), true)
		else:
			_over.draw_arc(star[0], out, 0, TAU, 36, Color(star[1], 2 - 2 * t), 6 * (1 - t) + 1, true)
	for bolt: Array in _bolts:
		if bolt[2] < 0:
			continue
		var t: float = bolt[2] / 0.26
		var at: Vector2 = bolt[0].lerp(bolt[1], t * t) + Vector2(sin(t * PI) * 50, 0)
		_over.draw_set_transform(at, t * 7, Vector2.ONE * lerpf(0.8, 1.25, t))
		_over.draw_texture_rect(Look.picture("mark-haul-scrap"), Rect2(-13, -13, 26, 26), false)
	_over.draw_set_transform(Vector2.ZERO)
	for bit: Array in _bits:
		var way: Vector2 = bit[1].normalized() * 11 * minf(1, bit[3] * 2.5)
		if way.length() > 0.5:
			_over.draw_colored_polygon(PackedVector2Array([bit[0] + way, bit[0] + way.orthogonal() * 0.35, bit[0] - way * 0.6, bit[0] - way.orthogonal() * 0.35]), bit[2])
	if _flash.a > 0:
		_over.draw_rect(Rect2(Vector2.ZERO, size), Color(_flash, _flash.a * (0.3 if Look.still else 1.0)))
	# It opens on a flash of light.
	if _t < 0.16 and not Look.still:
		_over.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.8 * (1 - _t / 0.16)))
