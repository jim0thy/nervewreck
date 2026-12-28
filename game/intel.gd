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
	box.add_child(Look.label(Rules.THREATS[t.id].name, 26))
	for i: int in Rules.THREATS[t.id].moves.size():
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
	show()


func close() -> void:
	shown = -1
	hide()
	for old in get_children():
		remove_child(old)
		old.queue_free()


func _process(_delta: float) -> void:
	if get_child_count(): # sits on the bottom edge, as tall as its words
		offset_top = -get_child(0).get_combined_minimum_size().y - 24
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.DARK, 0.95))
	draw_rect(Rect2(0, 0, size.x, 4), Look.LINE)
