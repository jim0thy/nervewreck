class_name Pick
extends Part
## One thing to choose in a panel: a crew member, a card, a relic or a rest.

signal pressed

var look := {} ## from Words.dress(), or {crew, name, role} for a crew member
var on := false
var down := false ## still face down
var glare := 0.0
var zoom := 1.0: ## bigger on a wide screen
	set(to):
		zoom = to
		custom_minimum_size.y = (200 if look.has("role") else 172) * zoom
		queue_redraw()


func _init(what: Dictionary) -> void:
	look = what
	size_flags_horizontal = SIZE_EXPAND_FILL
	zoom = 1.0
	accessibility_name = look.name
	resized.connect(func() -> void: pivot_offset = size / 2)


func _process(_delta: float) -> void:
	if look.has("role"):
		modulate = modulate.lerp(Color.WHITE if on else Color(0.5, 0.5, 0.5), 0.3)
	elif look.get("sold"):
		modulate = Color(0.45, 0.45, 0.45)
	refresh([on, down, glare, Look.shine() if look.get("rare") else 0.0])


## Turns over. A rare card shakes first.
func turn(nth: int) -> void:
	var home := position.x
	if look.rare:
		Sounds.play("hush")
		var shake := create_tween()
		for x: float in [-4, 4, -3, 3, -5, 5, 0]:
			shake.tween_property(self, "position:x", home + x, 0.075)
		await shake.finished
	var t := create_tween()
	t.tween_property(self, "scale:x", 0.0, 0.09)
	await t.finished
	down = false
	if look.rare:
		Sounds.play("rare")
		Sounds.buzz(200, 0.7)
		glare = 1
	else:
		Sounds.note("flip", nth * 3)
	t = create_tween()
	t.tween_property(self, "scale", Vector2(1.18, 1.18) if look.rare else Vector2.ONE, 0.16 if look.rare else 0.11)
	if look.rare:
		t.tween_property(self, "scale", Vector2.ONE, 0.3)
		t.parallel().tween_property(self, "glare", 0.0, 0.3)
	await t.finished


func _draw() -> void:
	var area := size / zoom
	var box := Rect2(Vector2.ZERO, area)
	draw_set_transform(Vector2.ZERO, 0, Vector2(zoom, zoom))
	if down:
		Look.rounded(self, box, Look.TEXT, Look.INK, 2, 7)
		draw_rect(box.grow(-6), Look.EMBER)
		draw_texture_rect(Look.picture("rays"), Rect2(box.get_center() - Vector2(size.x, size.x) / 2, Vector2(size.x, size.x)).intersection(box.grow(-6)), false)
		draw_rect(box.grow(-6), Look.INK, false, 2.6, true)
		Look.inked(self, box.get_center(), "?", 60, Look.GOLD, 8)
		return
	var middle := area.x / 2
	if look.has("role"):
		Look.card(self, box, look.crew, 114, Look.GOLD if on else Look.TEXT, 2.0 if on else 0.0)
		draw_texture_rect_region(Look.picture(look.crew), Rect2(middle - 62, 9, 124, 102), Rect2(0, 0, 448, 368))
		Look.text(self, Vector2(middle, 130), look.name, 28, Look.INK)
		_lines(look.role, 15, 151, 14, Look.INK)
		return
	if on:
		draw_set_transform(Vector2(0, -8), -0.026, Vector2(zoom, zoom))
	Look.card(self, box, look.crew, 84, Look.GOLD if on or look.rare else Look.TEXT, 3.0 if on else 0.0, look.rare)
	draw_texture_rect(Look.card_picture(look.icon), Rect2(middle - 42, 11, 84, 67), false)
	var lines := Look.wrap(look.name, 24, area.x - 10)
	for i in lines.size():
		Look.text(self, Vector2(middle, 107 + (i - (lines.size() - 1) / 2.0) * 23), lines[i], 24, Look.INK)
	if look.from:
		draw_texture_rect(Look.card_picture(look.from[0]), Rect2(middle - 46, 131, 40, 32), false)
		draw_texture_rect(Look.card_picture(look.from[1]), Rect2(middle + 6, 131, 40, 32), false)
		Look.text(self, Vector2(middle, 147), "+", 22, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	elif look.has("price"):
		Look.text(self, Vector2(middle, 148), look.tag, 22, Look.CREW[look.crew][1], HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	else:
		_lines(look.tag, 18, 147, 16, Look.CREW[look.crew][1])
	if glare > 0:
		draw_rect(box.grow(-2), Color(1, 1, 1, glare))


func _lines(words: String, font_size: int, y: float, gap: float, colour: Color) -> void:
	for line in Look.wrap(words, font_size, size.x / zoom - 14):
		Look.text(self, Vector2(size.x / zoom / 2, y), line, font_size, colour, HORIZONTAL_ALIGNMENT_CENTER, 0)
		y += gap


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not down:
		pressed.emit()
