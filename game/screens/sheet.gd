extends Control
## The panel that rises from the bottom with a title, some content and its buttons.

var go: Button ## the main button of what is open now
var _safe := Rect2(0, 0, 390, 844) # the part of the screen that nothing covers
var _intro := false
var _wait := 0
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _ready() -> void:
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 12
	add_child(_scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_list.minimum_size_changed.connect(_layout)
	resized.connect(_layout)
	set_process(false)


func fit(safe: Rect2) -> void:
	_safe = safe
	_layout()


## parts are the controls between the title and the buttons. actions is a list of
## [label, Callable]. The first one is the main button.
func open(title: String, parts: Array, actions: Array, intro := false) -> void:
	_intro = intro
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var head := Look.label(title, 68 if intro else 44)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD
	head.add_theme_constant_override("line_spacing", -12)
	head.add_theme_constant_override("shadow_offset_x", 4 if intro else 3)
	head.add_theme_constant_override("shadow_offset_y", 4 if intro else 3)
	head.add_theme_color_override("font_shadow_color", Look.RED if intro else Look.INK)
	_list.add_child(head)
	for part: Control in parts:
		_list.add_child(part)
	var many := actions.size() > 3 # then the lesser ones share rows, to stay on a phone's screen
	var buttons := _button_grid(1, 1 if many else mini(3, actions.size()))
	for i in actions.size():
		if many and i == 1:
			buttons = _button_grid(2, 3)
		var button := Look.button(actions[i][0], "alt" if i else "go")
		button.mouse_filter = MOUSE_FILTER_PASS
		if many and i:
			button.add_theme_font_size_override("font_size", 18)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			hide()
			actions[i][1].call())
		buttons.add_child(button)
		if i == 0:
			go = button
	_scroll.scroll_vertical = 0
	_scroll.modulate.a = 0
	_wait = 2 # long paragraphs need a moment to find their height
	set_process(true)
	_layout()
	show()


func _button_grid(columns: int, wide: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.set_meta("wide", wide)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_list.add_child(grid)
	return grid


## A line under the last button, for a choice that needs weighing up. It also makes the button stand out.
func explain(words: String) -> void:
	var buttons: GridContainer = _list.get_child(-1)
	var last: Button = buttons.get_child(-1)
	last.add_theme_color_override("font_color", Look.GOLD)
	last.add_theme_color_override("font_hover_color", Look.GOLD)
	last.add_theme_font_size_override("font_size", 27)
	var line := Look.prose(words)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(line)


func _process(_delta: float) -> void:
	_wait -= 1
	if _wait < 0:
		_scroll.modulate.a = 1
		set_process(false)


func _layout() -> void:
	_spread()
	var below := maxf(14, size.y - _safe.end.y)
	var full := _list.get_combined_minimum_size().y
	var tall := minf(full, size.y - maxf(20, _safe.position.y) - below - 26)
	_scroll.clip_contents = full > tall # otherwise a tilted card may poke out
	_scroll.size = Vector2(_safe.size.x - 36, tall)
	_scroll.position = Vector2(_safe.position.x + 18, size.y - tall - below)
	queue_redraw()


## On a wide screen things go side by side. A grid's "wide" is how many columns it has there.
func _spread() -> void:
	var wide := Look.shape(_safe) == Look.WIDE
	for grid: GridContainer in _list.find_children("*", "GridContainer", true, false):
		if not grid.has_meta("narrow"):
			grid.set_meta("narrow", grid.columns)
		grid.columns = grid.get_meta("wide" if wide else "narrow")
	var picks := _list.find_children("*", "Control", true, false).filter(func(part: Control) -> bool: return part is Pick)
	for pick: Pick in picks:
		pick.zoom = 1.4 if wide else 0.76 if picks.size() > 4 and _safe.size.y < 720 else 1.0


func _draw() -> void:
	var y := _scroll.position.y - 24
	if not _intro:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.63))
	Look.draw_shape(self, PackedVector2Array([Vector2(-20, y + 8), Vector2(size.x + 20, y - 6), Vector2(size.x + 20, size.y + 20), Vector2(-20, size.y + 20)]), Look.INK if _intro else Look.PANEL, Look.GOLD, 5)
