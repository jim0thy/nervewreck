class_name Tile
extends Part
## One kind of card in the deck: its picture, its name and how many you have. In the collection
## it can also be a relic, a threat or a suit, and it stays dark until it has been found.

signal pressed

var id := ""
var on := false:
	set(to):
		on = to
		queue_redraw()
var _count := 1
var _known := true
var _left := -1 # how many are still to be drawn, or -1 outside a fight


func _init(card: String, count: int, left: int, known := true) -> void:
	id = card
	_count = count
	_left = left
	_known = known
	size_flags_horizontal = SIZE_EXPAND_FILL
	custom_minimum_size.y = 98
	mouse_filter = MOUSE_FILTER_PASS # so that the panel still scrolls
	accessibility_name = "%s, %d" % [_name(), count] if known else "Not found yet"
	if left == 0:
		modulate = Color(0.45, 0.45, 0.45)


func _name() -> String:
	return id if Data.CREW.has(id) else Data.THREATS[id].name if Data.THREATS.has(id) else Words.prize(id).name


func _draw() -> void:
	var c: Dictionary = Data.CARDS.get(id, {"crew": Data.SUITS[id].crew if Data.SUITS.has(id) else id if Data.CREW.has(id) else "", "rare": false})
	var middle := size.x / 2
	var body := Rect2(Vector2.ZERO, size - Vector2(0, 4))
	if _known:
		Look.card(self, body, c.crew, 58, Look.GOLD if on or c.rare else Look.TEXT, 2.0 if on else 0.0, c.rare)
	else:
		Look.rounded(self, body, Color("5b5474"), Look.GOLD if on else Look.LINE, 2, 7)
	var tint := Color.WHITE if _known else Color(0.09, 0.07, 0.12)
	if Data.THREATS.has(id): # only its face
		var k := 2.6
		draw_texture_rect_region(Look.picture(id), Rect2(middle - 33, 7, 66, 50), Rect2(58 * k, 52 * k, 164 * k, 124 * k), tint)
	else:
		var picture := Look.picture(id) if Data.CREW.has(id) else Look.prize_picture(id)
		draw_texture_rect(picture, Look.fitted(picture, Rect2(middle - 31, 7, 62, 50)), false, tint)
	if not _known:
		Look.text(self, Vector2(middle, 77), "?", 26, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
		return
	var lines := Look.wrap(_name(), 16, size.x - 8)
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
