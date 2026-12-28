extends Control
## Everything one threat can do, starting with what it does next. Or what one relic does.

const RELICS := 100 ## added to a relic's place, to tell it from a threat's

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
	if t.holds:
		box.add_child(Look.prose("Break it before it hatches to take **%s**." % Data.HOLDS[t.holds]))
	for i: int in Data.THREATS[t.id].moves.size() - (t.step if t.id == "egg" else 0): # an egg hatches once
		var m := Rules.move(t, i)
		var row := HBoxContainer.new()
		row.mouse_filter = MOUSE_FILTER_IGNORE
		var when := Look.label("Next" if i == 0 else "Then", 19, Look.SOFT)
		when.custom_minimum_size.x = 44
		when.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		when.size_flags_vertical = SIZE_SHRINK_BEGIN
		var words := Look.prose("[color=%s]%s:[/color] %s" % ["#ffd02e" if i == 0 else "#fffaf0", m.name, Words.attack(m, times)])
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(when)
		row.add_child(words)
		box.add_child(row)
	_fit(box)
	show()


## What one relic does. at is where it is in the strip.
func open_relic(at: int, id: String) -> void:
	close()
	shown = RELICS + at
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.position = Vector2(16, 14)
	box.size.x = size.x - 32
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	box.minimum_size_changed.connect(_fit.bind(box))
	var icon := TextureRect.new()
	icon.texture = Look.card_picture(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(75, 60)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var words := Look.prose("[font_size=26][color=#ffd02e]%s[/color][/font_size]\n%s" % [Data.RELICS[id].name, Data.RELICS[id].text], 19)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_child(words)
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
	Look.draw_shape(self, PackedVector2Array([Vector2(-Look.BLEED, 8), Vector2(size.x + Look.BLEED, -4), Vector2(size.x + Look.BLEED, size.y + 9), Vector2(-Look.BLEED, size.y + 9)]), Look.INK, Look.GOLD, 3)
