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
	var head := Look.label(title, 74 if intro else 50)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD
	head.add_theme_constant_override("line_spacing", -10)
	head.add_theme_constant_override("shadow_offset_x", 4 if intro else 3)
	head.add_theme_constant_override("shadow_offset_y", 4 if intro else 3)
	head.add_theme_color_override("font_shadow_color", Look.EMBER if intro else Look.INK)
	_list.add_child(head)
	for part: Control in parts:
		_list.add_child(part)
	var buttons := GridContainer.new()
	buttons.add_theme_constant_override("h_separation", 10)
	buttons.add_theme_constant_override("v_separation", 10)
	buttons.set_meta("wide", mini(3, actions.size()))
	_list.add_child(buttons)
	for i in actions.size():
		var button := Look.button(actions[i][0], "alt" if i else "go")
		button.mouse_filter = MOUSE_FILTER_PASS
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
	for pick in _list.find_children("*", "Control", true, false):
		if pick is Pick:
			pick.zoom = 1.4 if wide else 1.0


func _draw() -> void:
	var y := _scroll.position.y - 24
	if _intro:
		for band: Array in [[-10, 20, 0.44], [10, 20, 0.7], [30, size.y, 1.0]]:
			draw_rect(Rect2(0, y + band[0], size.x, band[1]), Color(Look.INK, band[2]))
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.63))
	var panel := Rect2(0, y, size.x, size.y - y)
	draw_rect(panel, Color(Look.PANEL, 0.97))
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 4)), Look.LINE)
	draw_rect(Rect2(panel.position + Vector2(0, 4), Vector2(panel.size.x, 4)), Look.INK)
