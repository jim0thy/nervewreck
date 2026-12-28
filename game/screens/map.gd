extends Part
## The way up through the deck. Tap a room to see what is in it, then enter it.

signal entered(lane: int)
signal menu_pressed

const DECK := preload("res://art/deck.png")
const PLAN := Vector2(390, 560)

var _above := 0.0 # covered by the phone
var _below := 0.0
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


func fit(above: float, below: float) -> void:
	_above = above
	_below = below
	_layout()


func _layout() -> void:
	_menu.size = Vector2(60, 44)
	_menu.position = Vector2(size.x - 74, _above + 4)
	_go.size = Vector2(size.x - 28, 52)
	_go.position = Vector2(14, _foot() - 64)
	queue_redraw()


## Where the words and the button are measured from.
func _foot() -> float:
	return size.y - maxf(0, _below - 12)


func open(s: Dictionary) -> void:
	_s = s
	_exits = Rules.exits(s)
	_picked = []
	_title = "Where next?" if s.at else "Pick a way in"
	_words = "%s. %d cards." % [", ".join(s.crew), s.cards.size()]
	_go.disabled = true
	_go.text = "Choose a room"
	queue_redraw()
	show()


func spot(row: int, lane: int) -> Vector2:
	var rows: int = _s.map.size()
	var plan := _plan()
	return plan.position + plan.size * Vector2(0.5 if _s.map[row].size() == 1 else [0.19, 0.5, 0.81][lane], (rows - row - 0.5) / rows)


func _plan() -> Rect2:
	var top := _above + 48
	var bottom := size.y - _below - 142
	return Rect2(Vector2((size.x - PLAN.x) / 2, (top + bottom - PLAN.y) / 2).round(), PLAN)


func _process(_delta: float) -> void:
	if visible:
		refresh([_hop()])


## Rooms you can enter hop until you pick one.
func _hop() -> bool:
	return not Look.still and Look.blink(1000, 500)


func _draw() -> void:
	if _s.is_empty():
		return
	var y := _above + 27
	var name_w := Look.text(self, Vector2(14, y), Data.LEVELS[_s.level - 1].name, 30, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var health := "Health %d" % _s.health
	Look.text(self, Vector2(24 + name_w, y), health, 24, Look.MINT, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(self, Vector2(24 + name_w + Look.measure(health, 24), y), ", panic starts at %d" % (_s.next if _s.next >= 0 else _s.base), 19, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	draw_texture_rect(DECK, _plan(), false)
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
	Look.text(self, Vector2(16, _foot() - 124), _title, 30, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(self, Vector2(16, _foot() - 96), _words, 19, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_way(a: Vector2, b: Vector2, kind: int) -> void:
	if kind == 2:
		draw_line(a, b, Look.TEXT, 4)
	else:
		var dash: float = [4.0, 8.0][kind]
		var gap: float = [6.0, 4.0][kind]
		var along := (b - a).normalized()
		var d := 0.0
		while d < a.distance_to(b):
			draw_line(a + along * d, a + along * minf(d + dash, a.distance_to(b)), Color("f2ae38") if kind else Color(Look.STEEL, 0.7), 4 if kind else 2)
			d += dash + gap


func _draw_room(row: int, lane: int, here: int) -> void:
	var type: String = _s.map[row][lane].type
	var went: bool = row < _s.path.size() and _s.path[row] == lane
	var can := [row, lane] in _exits
	var chosen := _picked == [row, lane]
	var hop := can and not chosen and _hop()
	var box := Rect2(spot(row, lane).round() - Vector2(26, 29 if hop else 26), Vector2(52, 52))
	var fade := 0.4 if not went and not can and row <= here + 1 else 1.0
	var shades := [Look.RAISE, Look.LINE, Look.DARK]
	if went:
		shades = [Look.STEEL, Look.NONE, Look.NONE]
	elif can:
		shades = [Look.RED, Look.WARN, Look.BLOOD] if type in ["nest", "bridge"] else [Look.ORANGE, Look.GOLD, Look.BROWN]
	Look.box(self, box, Color(shades[0], fade), Color(shades[1], minf(fade, shades[1].a)), Color(shades[2], minf(fade, shades[2].a)), 3, 5)
	if chosen:
		Look.outline(self, box, Color.WHITE, shades[0], 4)
	draw_texture_rect(Look.picture("map-" + type), Rect2(box.position + Vector2(13, 11), Vector2(26, 26)), false, Look.INK if went else Color(1, 1, 1, fade * (1.0 if can else 0.75)))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	for row: int in _s.map.size():
		for lane: int in _s.map[row].size():
			if Rect2(spot(row, lane) - Vector2(29, 29), Vector2(58, 58)).has_point(event.position):
				_pick(row, lane)


func _pick(row: int, lane: int) -> void:
	var room: Dictionary = _s.map[row][lane]
	var info: Dictionary = Data.ROOMS[room.type]
	_picked = [row, lane]
	queue_redraw()
	_title = info.name
	_words = ", ".join(room.threats.map(func(id: String) -> String: return Data.THREATS[id].name)) + ". " if room.has("threats") else ""
	_words += "Something is transmitting." if room.type == "signal" else "Leads to %s." % info.prize
	_go.disabled = not _picked in _exits
	_go.text = "Enter the %s" % ("corridor" if room.type == "fight" else info.name.to_lower()) if not _go.disabled \
		else "Already cleared" if row < _s.path.size() and _s.path[row] == lane else "No way there from here"
	Sounds.play("pick")
	Sounds.buzz(10, 0.3)
