extends Control
## Everything one threat can do, starting with what it does next.

var shown := -1


func open(index: int, t: Dictionary, times: int) -> void:
	close()
	shown = index
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.position = Vector2(16, 14)
	box.size.x = size.x - 32
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	box.minimum_size_changed.connect(_fit.bind(box))
	box.add_child(Look.label(Data.THREATS[t.id].name, 26))
	for i: int in Data.THREATS[t.id].moves.size():
		var m := Rules.move(t, i)
		var row := HBoxContainer.new()
		row.mouse_filter = MOUSE_FILTER_IGNORE
		var when := Look.label("Next" if i == 0 else "Then", 19, Look.SOFT)
		when.custom_minimum_size.x = 44
		when.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		when.size_flags_vertical = SIZE_SHRINK_BEGIN
		var words := Look.prose("[color=%s]%s:[/color] %s" % ["#ffde7a" if i == 0 else "#e4f6ee", m.name, Words.attack(m, times)])
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(when)
		row.add_child(words)
		box.add_child(row)
	_fit(box)
	show()


func close() -> void:
	shown = -1
	hide()
	for old in get_children():
		remove_child(old)
		old.queue_free()


## Sits on the bottom edge, as tall as its words.
func _fit(box: Control) -> void:
	offset_top = -box.get_combined_minimum_size().y - 24


func _draw() -> void:
	draw_rect(Rect2(-Look.BLEED, 0, size.x + Look.BLEED * 2, size.y), Color(Look.DARK, 0.95))
	draw_rect(Rect2(-Look.BLEED, 0, size.x + Look.BLEED * 2, 4), Look.LINE)
