extends Part
## The way up through one deck. Tap a room to see what is in it, then enter it.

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


func _ready() -> void:
	add_child(_go)
	add_child(_menu)
	_go.pressed.connect(func() -> void: entered.emit(_picked[1]))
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
	_menu.size = Vector2(68, 40)
	_menu.position = Vector2(_safe.end.x - 80, _safe.position.y + 6)
	_go.size = Vector2(_safe.size.x - 28 if _shape == Look.PHONE else 310.0, 52)
	_go.position = Vector2(_safe.end.x - 14 - _go.size.x, _foot() - 64)
	queue_redraw()


## Where the words and the button are measured from.
func _foot() -> float:
	return size.y - maxf(0, size.y - _safe.end.y - 12)


func open(s: Dictionary) -> void:
	_s = s
	_exits = Rules.exits(s)
	_picked = []
	_title = "Where next?" if s.at else "%s, %d of %d" % [Data.DECKS[s.floor - 1].name, s.floor, Data.DECKS.size()]
	_words = "%s. %d cards." % [", ".join(s.crew), s.cards.size()] if s.at else "Pick a way in. The %s waits on the bridge." % Data.THREATS[Data.DECKS[s.floor - 1].boss].name
	_go.disabled = true
	_go.text = "Choose a room"
	queue_redraw()
	show()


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


## The space between the words at the top and those at the bottom.
func _room() -> Rect2:
	var top := _safe.position.y + 64
	var bottom := _safe.end.y - (164 if _shape == Look.PHONE else 84)
	return Rect2(_safe.position.x, top, _safe.size.x, bottom - top)


func _process(_delta: float) -> void:
	if visible:
		refresh([_hop()])


## Rooms you can enter hop until you pick one.
func _hop() -> bool:
	return not Look.still and Look.blink(1000, 500)


func _draw() -> void:
	if _s.is_empty():
		return
	_draw_space()
	var left := _safe.position.x
	var y := _safe.position.y + 27
	var x := left + 14
	x += 10 + Look.text(self, Vector2(x, y - 4), Data.DECKS[_s.floor - 1].name, 30, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(self, Vector2(x, y - 2), "%d of %d, %s" % [_s.floor, Data.DECKS.size(), Data.LEVELS[_s.level - 1].name], 17, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	x = left + 14
	for part: Array in [["Health %d" % _s.health, 24, Look.MINT], ["%d scrap" % _s.scrap, 24, Look.GOLD], ["Panic %d" % (_s.next if _s.next >= 0 else _s.base), 24, Look.WARN]]:
		x += 14 + Look.text(self, Vector2(x, y + 24), part[0], part[1], part[2], HORIZONTAL_ALIGNMENT_LEFT)
	var plan := _plan()
	if _shape == Look.WIDE:
		draw_set_transform(Vector2(plan.end.x, plan.position.y), PI / 2)
		draw_texture_rect(_deck(), Rect2(Vector2.ZERO, PLAN * _zoom), false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(_deck(), plan, false)
	var here: int = _s.at[0] if _s.at else -1
	for pass_nr in 3: # faint ways first, then the ones you can take, then the ones you took
		for row: int in _s.map.size():
			for lane: int in _s.map[row].size():
				var went: bool = row < _s.path.size() and _s.path[row] == lane
				for to: int in _s.map[row][lane].to:
					var kind := 2 if went and row + 1 < _s.path.size() and _s.path[row + 1] == to else 1 if went and here == row else 0
					if kind == pass_nr:
						_draw_way(spot(row, lane), spot(row + 1, to), kind)
	for row: int in _s.map.size():
		for lane: int in _s.map[row].size():
			_draw_room(row, lane, here)
	var lines := Look.wrap(_words, 19, _safe.size.x - 32 if _shape == Look.PHONE else _safe.size.x - 350)
	var bottom := _foot() - (82 if _shape == Look.PHONE else 20)
	Look.text(self, Vector2(left + 16, bottom - 6 - lines.size() * 20), _title, 30, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in lines.size():
		Look.text(self, Vector2(left + 16, bottom + (i + 1 - lines.size()) * 20), lines[i], 19, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)


func _deck() -> Texture2D:
	return Look.picture("deck-%d" % _s.floor)


## Still stars around the ship, always in the same places.
func _draw_space() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("141226"))
	var wide := size.length()
	draw_texture_rect(Look.picture("rays"), Rect2(_plan().get_center() - Vector2(wide, wide) / 2, Vector2(wide, wide)), false)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in 160:
		draw_circle(Vector2(dice.randf(), dice.randf()) * size, 1.8 if i % 9 == 0 else 1.0, Color(Look.TEXT, dice.randf_range(0.3, 0.9)))


func _draw_way(a: Vector2, b: Vector2, kind: int) -> void:
	if kind == 2:
		draw_line(a, b, Look.INK, 9, true)
		draw_line(a, b, Look.TEXT, 4.5, true)
		return
	var dash: float = [5.0, 10.0][kind]
	var gap: float = [6.0, 5.0][kind]
	var along := (b - a).normalized()
	var d := 0.0
	while d < a.distance_to(b):
		var from := a + along * d
		var to := a + along * minf(d + dash, a.distance_to(b))
		if kind:
			draw_line(from - along * 1.5, to + along * 1.5, Look.INK, 8, true)
		draw_line(from, to, Look.GOLD if kind else Color(Look.INK, 0.6), 4 if kind else 2.6, true)
		d += dash + gap


func _draw_room(row: int, lane: int, here: int) -> void:
	var type: String = _s.map[row][lane].type
	var went: bool = row < _s.path.size() and _s.path[row] == lane
	var can := [row, lane] in _exits
	var chosen := _picked == [row, lane]
	var hop := can and not chosen and _hop()
	var box := Rect2(-26, -29 if hop else -26, 52, 52)
	var fade := 0.4 if not went and not can and row <= here + 1 else 1.0
	var fill := Look.DIM
	if went:
		fill = Look.TEXT
	elif can:
		fill = Look.RED if type in ["nest", "bridge"] else Look.ORANGE
	draw_set_transform(spot(row, lane).round(), 0, Vector2(_zoom, _zoom))
	Look.draw_shape(self, Look.cut(box, 5), Color(fill, 1).darkened(1 - fade), Look.INK, 3.4, 3)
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
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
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
	Sounds.buzz(10, 0.3)
