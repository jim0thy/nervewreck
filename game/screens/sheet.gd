extends Control
## The panel that rises from the bottom with a title, some content and its buttons.

const TIGHT := 260.0 ## how hard the panel is pulled to its place, and how soon it stops
const DAMP := 25.0

var go: Button ## the main button of what is open now
var up := false ## open, and not on its way out
var _safe := Rect2(0, 0, 390, 844) # the part of the screen that nothing covers
var _wait := 0
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _foot := VBoxContainer.new() # the buttons, which stay put while the rest scrolls
var _top := INF # where the panel's edge is now, and how fast it moves
var _speed := 0.0
var _dim := 0.0
var _title := "" # of what is open, so that the same panel can change without a fuss


func _ready() -> void:
	for part: Control in [_scroll, _foot]:
		part.offset_transform_enabled = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 12
	add_child(_scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_foot.add_theme_constant_override("separation", 10)
	add_child(_foot)
	_list.minimum_size_changed.connect(_layout)
	_foot.minimum_size_changed.connect(_layout)
	resized.connect(_layout)
	set_process(false)


func fit(safe: Rect2) -> void:
	_safe = safe
	_layout()


## Little height, so what is in the panel has to be smaller.
func short() -> bool:
	return _safe.size.y < 720


## parts are the controls between the title and the buttons. actions is a list of
## [label, Callable]. The first one is the main button.
func open(title: String, parts: Array, actions: Array) -> void:
	var again := up and title == _title
	var was := up or visible
	_title = title
	up = true
	mouse_filter = MOUSE_FILTER_STOP
	if not was:
		_top = size.y + 40
		_speed = 0
		_dim = 0
	if not again:
		Sounds.play("whoosh", 0.6, 1.1)
	for box: Control in [_list, _foot]:
		for old in box.get_children():
			box.remove_child(old)
			old.queue_free()
	var head := Look.label(title, 44)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD
	head.add_theme_constant_override("line_spacing", -12)
	head.add_theme_constant_override("shadow_offset_x", 3)
	head.add_theme_constant_override("shadow_offset_y", 3)
	_list.add_child(head)
	for part: Control in parts:
		_list.add_child(part)
	var many := actions.size() > 2 # then the lesser ones share rows, to stay on a phone's screen
	var buttons := _button_grid(1, 1 if many else actions.size())
	for i in actions.size():
		if many and i == 1:
			buttons = _button_grid(2, 3)
		var button := Look.button(actions[i][0], "alt" if i or actions[i][0] == "Back" else "go")
		button.mouse_filter = MOUSE_FILTER_PASS
		if many and i:
			button.add_theme_font_size_override("font_size", 18)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			if not up:
				return
			up = false
			actions[i][1].call()
			if not up: # nothing else has opened
				close())
		buttons.add_child(button)
		if i == 0:
			go = button
	_scroll.scroll_vertical = 0
	_scroll.modulate.a = 0
	_foot.modulate.a = 0
	if not again:
		var all: Array = _list.get_children() + _foot.get_children()
		for i in all.size():
			if i == 0:
				Motion.slam(all[0], 0.1, 1.5)
				all[0].offset_transform_pivot_ratio = Vector2(0, 0.5)
			else:
				Motion.rise(all[i], 0.07 + minf(0.3, i * 0.045))
	_wait = 2 # long paragraphs need a moment to find their height
	set_process(true)
	_layout()
	show()


## Drops out of sight. What it covered can be touched again at once.
func close() -> void:
	up = false
	mouse_filter = MOUSE_FILTER_IGNORE
	if Look.still:
		hide()
	set_process(true)


func _button_grid(columns: int, wide: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.set_meta("wide", wide)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_foot.add_child(grid)
	return grid


## A line under the last button, for a choice that needs weighing up. It also makes the button stand out.
func explain(words: String) -> void:
	var buttons: GridContainer = _foot.get_child(-1)
	var last: Button = buttons.get_child(-1)
	last.add_theme_color_override("font_color", Look.GOLD)
	last.add_theme_color_override("font_hover_color", Look.GOLD)
	last.add_theme_font_size_override("font_size", 27)
	var line := Look.prose(words)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.add_child(line)


func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_scroll.modulate.a = 1
			_foot.modulate.a = 1
		else:
			return
	var to := _edge() if up else size.y + 40
	_dim = move_toward(_dim, 1.0 if up else 0.0, delta * 6)
	if Look.still or _top == INF:
		_top = to
	elif up: # on a spring
		_speed += ((to - _top) * TIGHT - _speed * DAMP) * delta
		_top += _speed * delta
	else: # falls away
		_speed = maxf(_speed, 300) + 14000 * delta
		_top = minf(to, _top + _speed * delta)
	if absf(_top - to) < 0.4 and (absf(_speed) < 8 or not up) and _dim in [0.0, 1.0]:
		_top = to
		_speed = 0
		set_process(false)
		if not up:
			hide()
	_ride()


## Where the panel's edge belongs.
func _edge() -> float:
	return _scroll.position.y - 24


## What is in the panel moves with it.
func _ride() -> void:
	for part: Control in [_scroll, _foot]:
		part.offset_transform_position = Vector2(0, maxf(-30, _top - _edge()))
	queue_redraw()


func _layout() -> void:
	_spread()
	var below := maxf(14, size.y - _safe.end.y)
	var foot := _foot.get_combined_minimum_size().y
	var full := _list.get_combined_minimum_size().y
	var tall := minf(full, size.y - maxf(20, _safe.position.y) - below - 26 - foot - 10)
	_scroll.clip_contents = full > tall # otherwise a tilted card may poke out
	_scroll.size = Vector2(_safe.size.x - 36, tall)
	_scroll.position = Vector2(_safe.position.x + 18, size.y - tall - below - foot - 10)
	_foot.size = Vector2(_scroll.size.x, foot)
	_foot.position = Vector2(_scroll.position.x, size.y - below - foot)
	if up:
		set_process(true)
	_ride()


## On a wide screen things go side by side. A grid's "wide" is how many columns it has there.
func _spread() -> void:
	var wide := Look.shape(_safe) == Look.WIDE
	for grid: GridContainer in _list.find_children("*", "GridContainer", true, false) + _foot.get_children().filter(func(part: Node) -> bool: return part is GridContainer):
		if not grid.has_meta("narrow"):
			grid.set_meta("narrow", grid.columns)
		grid.columns = grid.get_meta("wide" if wide else "narrow")
	var picks := _list.find_children("*", "Control", true, false).filter(func(part: Control) -> bool: return part is Pick)
	for pick: Pick in picks:
		pick.zoom = 1.4 if wide else (0.76 if picks.size() > 4 else 0.86) if short() else 1.0


func _draw() -> void:
	var y := minf(_top, size.y + 40)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.72 * _dim))
	var shape := PackedVector2Array([Vector2(-20, y + 10), Vector2(size.x + 20, y - 8), Vector2(size.x + 20, size.y + 120), Vector2(-20, size.y + 120)])
	Look.draw_shape(self, Transform2D(0, Vector2(0, -7)) * shape, Look.INK)
	Look.draw_shape(self, shape, Look.PANEL)
	# Light from the corner, fading down the page.
	var far := maxf(size.x * 1.7, 900.0)
	draw_set_transform(Vector2(_safe.position.x + 60, y + 30))
	draw_texture_rect(Look.picture("rays"), Rect2(-far / 2, -30, far, far / 2), false, Color(0.62, 0.5, 1.0, 0.16))
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(-20, y + 10), Vector2(size.x + 20, y - 8), Look.GOLD, 6, true)
	if _scroll.clip_contents and up: # there is more to see
		var line := _foot.position.y - 6 + _top - _edge()
		draw_line(Vector2(_foot.position.x, line), Vector2(_foot.position.x + _foot.size.x, line), Look.LINE, 2)
