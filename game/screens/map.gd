extends Part
## The way up through one deck. Tap a room to see what is in it, then enter it: the crew walk
## there before the door opens.

signal entered(lane: int)
signal menu_pressed

const PLAN := Vector2(390, 560)

var _safe := Rect2(0, 0, 390, 844) # the part of the screen that nothing covers
var _shape := Look.PHONE
var _zoom := 1.0
var _s := {}
var _exits: Array = []
var _picked: Array = []
var _go := Look.button("Choose a room", "go")
var _menu := Look.button("Menu", "alt")
var _title := ""
var _words := ""
var _t := 0.0 # since the map came up
var _since := 0.0 # since a room was picked
var _walk := -1.0 # how far the crew have come to the next room, or -1
var _steps := 0
var _ground := layer(_draw_ground, true) # the stars and the ship, which don't move


func _ready() -> void:
	add_child(_go)
	add_child(_menu)
	_go.pressed.connect(_set_off)
	_menu.pressed.connect(func() -> void: menu_pressed.emit())
	resized.connect(_layout)


func fit(safe: Rect2) -> void:
	_safe = safe
	_shape = Look.shape(safe)
	_layout()


func _layout() -> void:
	var room := _room()
	var plan := Vector2(PLAN.y, PLAN.x) if _shape == Look.WIDE else PLAN
	_zoom = clampf(minf(room.size.x / plan.x, room.size.y / plan.y), 0.6, 1.5 if _shape == Look.WIDE else 1.2)
	_menu.size = Vector2(70, 38)
	_menu.position = Vector2(_safe.end.x - 80, _safe.position.y + 4)
	_go.size = Vector2(_safe.size.x - 28 if _shape == Look.PHONE else 310.0, 58)
	_go.position = Vector2(_safe.end.x - 14 - _go.size.x, _foot() - 68)
	queue_redraw()
	_ground.queue_redraw()


## Where the words and the button are measured from.
func _foot() -> float:
	return size.y - maxf(0, size.y - _safe.end.y - 12)


func open(s: Dictionary) -> void:
	_s = s
	_exits = Rules.exits(s)
	_picked = []
	_title = "Where next?" if s.at else "Pick a way in"
	_words = "%s. %d cards." % [", ".join(s.crew), s.cards.size()] if s.at else "The %s waits on the bridge, at the far end." % Data.THREATS[Data.DECKS[s.floor - 1].boss].name
	_go.disabled = true
	_go.text = "Choose a room"
	_t = 0
	_walk = -1
	queue_redraw()
	_ground.queue_redraw()
	show()


func _set_off() -> void:
	if _walk >= 0 or _picked.is_empty():
		return
	if Look.still:
		entered.emit(_picked[1])
		return
	_walk = 0
	_steps = 0


func spot(row: int, lane: int) -> Vector2:
	var rows: int = _s.map.size()
	var plan := _plan()
	var across: float = 0.5 if _s.map[row].size() == 1 else [0.19, 0.5, 0.81][lane]
	var along := (row + 0.5) / rows
	return plan.position + plan.size * (Vector2(along, across) if _shape == Look.WIDE else Vector2(across, 1 - along))


## Where the ship is. On a wide screen it lies on its side, with the bridge to the right.
func _plan() -> Rect2:
	var plan := (Vector2(PLAN.y, PLAN.x) if _shape == Look.WIDE else PLAN) * _zoom
	return Rect2((_room().get_center() - plan / 2).round(), plan)


## The space between the words at the top and the panel at the bottom.
func _room() -> Rect2:
	var top := _safe.position.y + Look.PURSE + 34
	return Rect2(_safe.position.x, top, _safe.size.x, _panel() - 8 - top)


## The top edge of the panel that says what is in a room.
func _panel() -> float:
	return _foot() - (176 if _shape == Look.PHONE else 100)


func _process(delta: float) -> void:
	if not visible:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_since += delta
	if _walk >= 0:
		var before := _walk
		_walk += delta / 0.5
		if int(minf(_walk, 1) * 4) > _steps:
			_steps += 1
			Sounds.play("tap", 0.8, 1.0 + _steps * 0.08)
		if _walk >= 1 and before < 1:
			Sounds.feel("tap")
			entered.emit(_picked[1])
	refresh([0 if Look.still else Time.get_ticks_msec() / 33, _picked])


## How far a room has popped up, from 0 to 1 with a little over.
func _popped(row: int) -> float:
	if Look.still:
		return 1.0
	var t := clampf((_t - 0.12 - row * 0.045) / 0.24, 0, 1) - 1
	return maxf(0.01, 1 + 2.7 * t * t * t + 1.7 * t * t)


func _draw_ground() -> void:
	if _s.is_empty():
		return
	_draw_space()
	var plan := _plan()
	if _shape == Look.WIDE:
		_ground.draw_set_transform(Vector2(plan.end.x, plan.position.y), PI / 2)
		_ground.draw_texture_rect(_deck(), Rect2(Vector2.ZERO, PLAN * _zoom), false)
		_ground.draw_set_transform(Vector2.ZERO)
	else:
		_ground.draw_texture_rect(_deck(), plan, false)


func _draw() -> void:
	if _s.is_empty():
		return
	Look.purse(self, _safe, size.x, _s.health, _s.max, _s.scrap, -1, {}, _s.next if _s.next >= 0 else _s.base)
	var x := _safe.position.x + 16
	var y := _safe.position.y + Look.PURSE + 22
	x += 9 + Look.text(self, Vector2(x, y), Data.DECKS[_s.floor - 1].name, 28, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(self, Vector2(x, y + 2), "Deck %d of %d. %s" % [_s.floor, Data.DECKS.size(), Data.LEVELS[_s.level - 1].name], 17, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	var here: int = _s.at[0] if _s.at else -1
	for pass_nr in 3: # faint ways first, then the ones you can take, then the ones you took
		for row: int in _s.map.size():
			if _popped(row) < 0.5:
				continue
			for lane: int in _s.map[row].size():
				var went: bool = row < _s.path.size() and _s.path[row] == lane
				for to: int in _s.map[row][lane].to:
					var kind := 2 if went and row + 1 < _s.path.size() and _s.path[row + 1] == to else 1 if went and here == row else 0
					if kind == pass_nr:
						_draw_way(spot(row, lane), spot(row + 1, to), kind)
	for row: int in _s.map.size():
		for lane: int in _s.map[row].size():
			_draw_room(row, lane, here)
	_draw_crew()
	_draw_panel()


## The crew stand by the room they are in, and hop along to the next.
func _draw_crew() -> void:
	if not _s.at and _walk < 0:
		return
	var to := spot(_picked[0], _picked[1]) if _picked else Vector2.ZERO
	var at := spot(_s.at[0], _s.at[1]) if _s.at else to + (Vector2(-90, 0) if _shape == Look.WIDE else Vector2(0, 90))
	var hop := 0.0
	if _walk >= 0:
		at = at.lerp(to, ease(minf(_walk, 1), -1.6))
		hop = absf(sin(_walk * PI * 4)) * 11
	var land := _popped(_s.at[0]) if _s.at else 1.0
	var n: int = _s.crew.size()
	for i in n:
		var bob := 0.0 if Look.still else sin(_t * 3 + i * 1.7) * 1.2
		var side := 34.0 * _zoom * land
		var up := 0.0 if _walk < 0 else hop if i % 2 == 0 else 11 - hop
		var middle := at + Vector2((i - (n - 1) / 2.0) * 21, -21 - up + bob) * _zoom
		draw_circle(middle + Vector2(0, 1), side * 0.52, Look.INK, true, -1, true)
		draw_circle(middle, side * 0.44, Look.CREW[_s.crew[i]][0].darkened(0.35), true, -1, true)
		draw_texture_rect(Look.face(_s.crew[i], 0), Rect2(middle - Vector2(side * 0.58, side * 0.5), Vector2(side * 1.16, side * 1.08)), false)


## What is in the picked room, with a look at who is waiting there.
func _draw_panel() -> void:
	var y := _panel()
	Look.draw_shape(self, PackedVector2Array([Vector2(-20, y + 8), Vector2(size.x + 20, y - 6), Vector2(size.x + 20, size.y + 20), Vector2(-20, size.y + 20)]), Look.PANEL)
	draw_line(Vector2(-20, y + 1), Vector2(size.x + 20, y - 13), Look.INK, 6, true)
	draw_line(Vector2(-20, y + 8), Vector2(size.x + 20, y - 6), Look.GOLD, 5, true)
	var land := 1.0 if Look.still else clampf(_since / 0.16, 0, 1)
	var pictures := []
	if _picked:
		var room: Dictionary = _s.map[_picked[0]][_picked[1]]
		pictures = ["egg"] if room.type == "nest" else room.get("threats", []).slice(0, 3)
		if not pictures:
			pictures = ["map-" + room.type]
	var x := _safe.position.x + 16
	var side := 54.0 if pictures.size() > 2 else 66.0
	for i in pictures.size():
		_draw_portrait(pictures[i], Vector2(x + side / 2, y + 52), side, i)
		x += side + 8
	draw_set_transform(Vector2.ZERO)
	if pictures:
		x += 6
	var wide := (_safe.end.x - 16 if _shape == Look.PHONE else _go.position.x - 20) - x
	var slide := Vector2((1 - land) * 24, 0)
	var big := mini(34, int(34 * wide / Look.measure(_title, 34, true)))
	var lines := Look.wrap(_words, 18, wide)
	var top := y + 52 - (lines.size() * 20 + 34) / 2.0 + 15
	Look.text(self, Vector2(x, top) + slide, _title, big, Color(Look.TEXT, land), HORIZONTAL_ALIGNMENT_LEFT, 2, true)
	for i in lines.size():
		Look.text(self, Vector2(x, top + 28 + i * 20) + slide, lines[i], 18, Color(Look.SOFT, land), HORIZONTAL_ALIGNMENT_LEFT)


func _draw_portrait(icon: String, at: Vector2, side: float, nth: int) -> void:
	var into := 1.0 if Look.still else clampf(_since / 0.16 - nth * 0.35, 0, 1)
	var grow := lerpf(1.6, 1, into * into)
	draw_set_transform(at, lerpf(-0.2, -0.03 if nth % 2 else 0.03, into), Vector2(grow, grow))
	var box := Rect2(-side / 2, -side / 2, side, side)
	var shape := Look.cut(box, 5)
	var foe := not icon.begins_with("map-")
	Look.draw_shape(self, shape, Color(Look.RED.darkened(0.25) if foe else Look.ORANGE, into), Look.NONE, 3, 3)
	if foe:
		Page.through(self, shape, Look.picture("rays"), box.grow(30), Color(1, 1, 1, into))
		var k := side / (150.0 if icon == "egg" else 172.0)
		Page.through(self, shape, Look.picture(icon), Rect2(Vector2(-140, -100 if icon == "egg" else -112) * k, Vector2(280, 390) * k), Color(1, 1, 1, into))
	else:
		draw_texture_rect(Look.picture(icon), Rect2(-side * 0.32, -side * 0.32, side * 0.64, side * 0.64), false, Color(Look.INK, into))
	Look.draw_shape(self, shape, Look.NONE, Color(Look.INK, into), 4)


func _deck() -> Texture2D:
	return Look.picture("deck-%d" % _s.floor)


## Still stars around the ship, always in the same places.
func _draw_space() -> void:
	_ground.draw_rect(Rect2(Vector2.ZERO, size), Color("141226"))
	var wide := size.length()
	_ground.draw_texture_rect(Look.picture("rays"), Rect2(_plan().get_center() - Vector2(wide, wide) / 2, Vector2(wide, wide)), false)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in 160:
		_ground.draw_circle(Vector2(dice.randf(), dice.randf()) * size, 1.8 if i % 9 == 0 else 1.0, Color(Look.TEXT, dice.randf_range(0.3, 0.9)))


func _draw_way(a: Vector2, b: Vector2, kind: int) -> void:
	if kind == 2:
		draw_line(a, b, Look.INK, 9, true)
		draw_line(a, b, Look.TEXT, 4.5, true)
		return
	var dash: float = [5.0, 10.0][kind]
	var gap: float = [6.0, 5.0][kind]
	var along := (b - a).normalized()
	var d := fmod(_t * 26, dash + gap) - dash - gap if kind and not Look.still else 0.0 # they run on ahead
	while d < a.distance_to(b):
		var from := a + along * maxf(0, d)
		var to := a + along * clampf(d + dash, 0, a.distance_to(b))
		if kind:
			draw_line(from - along * 1.5, to + along * 1.5, Look.INK, 8, true)
		draw_line(from, to, Look.GOLD if kind else Color(Look.INK, 0.6), 4 if kind else 2.6, true)
		d += dash + gap


func _draw_room(row: int, lane: int, here: int) -> void:
	var type: String = _s.map[row][lane].type
	var went: bool = row < _s.path.size() and _s.path[row] == lane
	var can := [row, lane] in _exits
	var chosen := _picked == [row, lane]
	var box := Rect2(-26, -26, 52, 52)
	var fade := 0.4 if not went and not can and row <= here + 1 else 1.0
	var fill := Look.DIM
	if went:
		fill = Look.TEXT
	elif can:
		fill = Look.RED if type in ["nest", "bridge"] else Look.ORANGE
	var k := _zoom * _popped(row)
	if chosen and not Look.still:
		k *= 1.08 + 0.35 * maxf(0, 1 - _since / 0.18) + 0.03 * sin(_t * 6)
	elif can and not Look.still:
		k *= 1.02 + 0.05 * sin(_t * 5 - lane * 0.9)
	draw_set_transform(spot(row, lane), 0, Vector2(k, k))
	if can and not Look.still and _popped(row) > 0.9: # a ripple says you can go there
		var out := fmod(_t * 0.8 + lane * 0.2, 1)
		Look.draw_shape(self, Look.cut(box.grow(3 + out * 13), 5), Look.NONE, Color(Look.TEXT if chosen else fill, (1 - out) * 0.9), 3.5)
	Look.draw_shape(self, Look.cut(box, 5), Color(fill, 1).darkened(1 - fade), Look.INK, 3.4, 3)
	if can:
		draw_colored_polygon(Look.slab(Rect2(box.position + Vector2(5, 4), Vector2(42, 15)), 0, 1, 1), Color(1, 1, 1, 0.2))
	if chosen:
		Look.draw_shape(self, Look.cut(box.grow(3), 5), Look.NONE, Color.WHITE, 4)
	draw_texture_rect(Look.picture("map-" + type), Rect2(box.position + Vector2(10, 9), Vector2(32, 32)), false, Look.INK if went or fill == Look.ORANGE else Color(1, 1, 1, fade * (1.0 if can else 0.8)))
	if _s.map[row][lane].get("hazard"): # a warning light
		var badge := Vector2(box.end.x - 3, box.position.y + 3)
		draw_circle(badge, 12, Look.INK, true, -1, true)
		draw_circle(badge, 9.4, Look.GOLD.darkened(1 - fade), true, -1, true)
		Look.text(self, badge, "!", 17, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	draw_set_transform(Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	if _walk >= 0 or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	for row: int in _s.map.size():
		for lane: int in _s.map[row].size():
			if Rect2(spot(row, lane), Vector2.ZERO).grow(29 * _zoom).has_point(event.position):
				_pick(row, lane)


func _pick(row: int, lane: int) -> void:
	var room: Dictionary = _s.map[row][lane]
	var info: Dictionary = Data.ROOMS[room.type]
	_picked = [row, lane]
	queue_redraw()
	_title = info.name
	_words = ", ".join(room.threats.map(func(id: String) -> String: return Data.THREATS[id].name)) + ". " if room.has("threats") else ""
	if room.get("hazard"):
		_title = Data.HAZARDS[room.hazard].name
		_words = "%s. %s" % [Data.HAZARDS[room.hazard].text, _words]
	_words += "Something is transmitting." if room.type == "signal" else "Spend your scrap." if room.type == "shop" else "Leads to %s." % info.prize
	_go.disabled = not _picked in _exits
	_go.text = "Enter the %s" % ("corridor" if room.type == "fight" else info.name.to_lower()) if not _go.disabled \
		else "Already cleared" if row < _s.path.size() and _s.path[row] == lane else "No way there from here"
	Sounds.play("pick")
	Sounds.feel("tap")
	_since = 0
	if not _go.disabled:
		Sounds.note("tick", lane * 3 + 2, 0.6)
		Motion.bump(_go, 1.05)
