class_name Pick
extends Part
## One thing to choose: a crew member, a card, a relic or a rest. It can lie face down, carry a
## price, and be stamped as sold.

signal pressed

const CREW_TALL := 200.0
const TALL := 172.0

var look := {} ## from Words.dress(), or {crew, name, role} for a crew member
var on := false:
	set(to):
		if to and not on and look.has("role"):
			Motion.bump(self, 1.06)
		on = to
var flip := 1.0 ## 0 is face down, 1 is face up
var glare := 0.0
var stamp := 0.0 ## how far the SOLD stamp has come down
var zoom := 1.0: ## bigger on a wide screen
	set(to):
		zoom = to
		custom_minimum_size.y = (CREW_TALL if look.has("role") else TALL) * zoom
		queue_redraw()
var _shade := 1.0


func _init(what: Dictionary) -> void:
	look = what
	size_flags_horizontal = SIZE_EXPAND_FILL
	zoom = 1.0
	stamp = 1.0 if look.get("sold") else 0.0
	accessibility_name = look.name
	pivot_offset_ratio = Vector2(0.5, 0.5)


func _process(delta: float) -> void:
	if look.has("role"):
		_shade = lerpf(_shade, 1.0 if on else 0.5, 1 - exp(-delta * 18))
		self_modulate = Color(_shade, _shade, _shade)
	refresh([on, flip, glare, stamp, look.get("price", 0), look.get("short", false), Look.shine() if look.get("rare") else 0.0])


func turned() -> bool:
	return flip < 0.5


func _draw() -> void:
	var area := size / zoom
	var box := Rect2(Vector2.ZERO, area)
	var k := 1.0 if Look.still else maxf(0.02, absf(cos(flip * PI)))
	var base := Transform2D(0, Vector2(zoom * k, zoom), 0, Vector2(size.x / 2 * (1 - k), 0))
	draw_set_transform_matrix(base)
	if turned():
		Look.rounded(self, box, Look.TEXT, Look.INK, 2, 7)
		draw_rect(box.grow(-6), Look.EMBER)
		draw_texture_rect_region(Look.picture("rays"), box.grow(-6), Rect2(Vector2(200, 200) - area, area * 2))
		draw_rect(box.grow(-6), Look.INK, false, 2.6, true)
		Look.inked(self, box.get_center(), "?", 60, Look.GOLD, 8)
		return
	var middle := area.x / 2
	if look.has("role"):
		Look.card(self, box, look.crew, 114, Look.GOLD if on else Look.TEXT, 3.0 if on else 0.0)
		draw_texture_rect_region(Look.face(look.crew, 0), Rect2(middle - 62, 9, 124, 102), Rect2(0, 0, 448, 368))
		Look.text(self, Vector2(middle, 130), look.name, 28, Look.INK)
		_lines(look.role, 15, 149, 13.5, Look.INK)
		return
	Look.card(self, box, look.crew, 84, Look.GOLD if on or look.rare else Look.TEXT, 4.0 if on else 0.0, look.rare)
	var picture := Look.card_picture(look.icon)
	draw_texture_rect(picture, Look.fitted(picture, Rect2(middle - 46, 8, 92, 74)), false)
	var lines := Look.wrap(look.name, 24, area.x - 10)
	var top := 103.0 if look.get("big") or look.has("price") else 107.0
	for i in lines.size():
		var tight: bool = lines.size() > 1 and top < 105
		Look.text(self, Vector2(middle, top + (i - (lines.size() - 1) / 2.0) * (17 if tight else 21)), lines[i], 20 if tight else 24, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	if look.has("price"):
		_draw_price(middle)
	elif look.from:
		draw_texture_rect(Look.card_picture(look.from[0]), Rect2(middle - 46, 131, 40, 32), false)
		draw_texture_rect(Look.card_picture(look.from[1]), Rect2(middle + 6, 131, 40, 32), false)
		Look.text(self, Vector2(middle, 147), "+", 22, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	elif look.get("big"):
		var number: bool = look.big.trim_prefix("−").trim_prefix("+").is_valid_int()
		Look.inked(self, Vector2(middle, 138), look.big, 36 if number else 22, Look.CREW[look.crew][0], 5)
		Look.text(self, Vector2(middle, 159), look.small, 16, Look.INK)
	else:
		_lines(look.tag, 18, 147, 16, Look.CREW[look.crew][1])
	if stamp > 0:
		Look.rounded(self, box, Color(Look.INK, 0.62 * minf(1, stamp)), Look.NONE, 0, 7)
		var grow := lerpf(2.6, 1, stamp * stamp)
		draw_set_transform_matrix(base * Transform2D(-0.28, Vector2(grow, grow), 0, Vector2(middle, 78)))
		var tag := Rect2(-46, -21, 92, 42)
		Look.draw_shape(self, Look.cut(tag, 4), Color(Look.RED, minf(1, stamp * 1.5)), Look.TEXT, 3.4)
		Look.inked(self, Vector2(0, 1), "SOLD", 34, Look.TEXT, 6)
		draw_set_transform_matrix(base)
	if glare > 0:
		Look.rounded(self, box.grow(1), Color(1, 1, 1, glare), Look.NONE, 0, 7)


## A tag across the foot of the card. It turns red when you can't pay in full.
func _draw_price(middle: float) -> void:
	var words := str(look.price)
	var tag := Rect2(middle - 38, 131, 76, 32)
	Look.draw_shape(self, Look.cut(tag, 5), Look.RED if look.get("short") else Look.INK, Look.INK, 3, 2)
	var wide := 26 + Look.measure(words, 27, true)
	draw_texture_rect(Look.picture("mark-haul-scrap"), Rect2(middle - wide / 2, 136, 22, 22), false)
	Look.text(self, Vector2(middle - wide / 2 + 26, 147.5), words, 27, Look.TEXT if look.get("short") else Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 0)


func _lines(words: String, font_size: int, y: float, gap: float, colour: Color) -> void:
	for line in Look.wrap(words, font_size, size.x / zoom - 14):
		Look.text(self, Vector2(size.x / zoom / 2, y), line, font_size, colour, HORIZONTAL_ALIGNMENT_CENTER, 0)
		y += gap


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not turned():
		pressed.emit()
