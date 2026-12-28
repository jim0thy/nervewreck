class_name Tile
extends Part
## One kind of card in the deck: its picture, its name and how many you have.

signal pressed

var id := ""
var on := false:
	set(to):
		on = to
		queue_redraw()
var _count := 1
var _left := -1 # how many are still to be drawn, or -1 outside a fight


func _init(card: String, count: int, left: int) -> void:
	id = card
	_count = count
	_left = left
	size_flags_horizontal = SIZE_EXPAND_FILL
	custom_minimum_size.y = 98
	mouse_filter = MOUSE_FILTER_PASS # so that the panel still scrolls
	accessibility_name = "%s, %d" % [Data.CARDS[id].name, count]
	if left == 0:
		modulate = Color(0.45, 0.45, 0.45)


func _draw() -> void:
	var c: Dictionary = Data.CARDS[id]
	var middle := size.x / 2
	Look.card(self, Rect2(Vector2.ZERO, size - Vector2(0, 4)), c.crew, 58, Look.GOLD if on or c.rare else Look.TEXT, 2.0 if on else 0.0, c.rare)
	draw_texture_rect(Look.card_picture(id), Rect2(middle - 31, 7, 62, 50), false)
	var lines := Look.wrap(c.name, 16, size.x - 8)
	for i in lines.size():
		Look.text(self, Vector2(middle, 75 + (i - (lines.size() - 1) / 2.0) * 14), lines[i], 16, Look.INK)
	var words := "%d/%d" % [_left, _count] if _left > 0 and _left < _count else "×%d" % _count if _count > 1 else ""
	if words:
		var w := Look.measure(words, 18, true) + 12
		Look.draw_shape(self, Look.cut(Rect2(size.x - w - 1, 1, w, 22), 3), Look.INK)
		Look.text(self, Vector2(size.x - w / 2 - 1, 12), words, 18, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 0, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and Rect2(Vector2.ZERO, size).has_point(event.position):
		pressed.emit()
