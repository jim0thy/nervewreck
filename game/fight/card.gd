class_name Card
extends Part
## One card in the hand. The hand moves it; this only draws it.

var id := ""
var face := {}
var picked := false
var dragged := false
var tilt := 0.0
var glide: Tween ## moving to its place in the hand
var burn := 0 ## 1 if it would kill something, 2 if it would clear the room
var heat := 0.0 ## how high its flames are
var bump := 1.0 ## how big the number is, for when the multiplier steps up
var _picture: Texture2D
var _front := layer(_draw_front) # Godot redraws whatever turns, so the picture is on a sheet of its own
var _seed := randf() * TAU


func _init(card_id: String) -> void:
	id = card_id
	mouse_filter = MOUSE_FILTER_IGNORE
	_picture = Look.card_picture(id)
	resized.connect(func() -> void: pivot_offset = size / 2)


func _process(_delta: float) -> void:
	if not dragged:
		var sway := 0.0 if picked or Look.still else sin(Time.get_ticks_msec() / 1080.0 + _seed) * 0.8
		rotation_degrees = lerpf(rotation_degrees, 0.0 if picked else tilt + sway, 0.3)
	heat = lerpf(heat, [0.0, 0.8, 1.2][burn], 1 - exp(-_delta * 9))
	refresh([face, picked, bump, Look.shine() if Data.CARDS[id].rare else 0.0], _front)


func jump(delay: float) -> void:
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(self, "bump", 1.7, 0.1)
	t.tween_property(self, "bump", 1.0, 0.24)


func _draw_front() -> void:
	var c: Dictionary = Data.CARDS[id]
	var middle := size.x / 2
	var own: Array = Look.CREW[c.crew]
	var split := 69.0
	Look.card(_front, Rect2(Vector2.ZERO, size), c.crew, split, Look.GOLD if picked or c.rare else Look.HOT if face.fatal else Look.TEXT, 3.0 if picked else 0.0, c.rare)
	var k := minf(1, (size.x - 10) / 66)
	_front.draw_texture_rect(_picture, Rect2(middle - 40 * k, 37 - 32 * k, 80 * k, 64 * k), false)
	var lines := Look.wrap(c.name, 16, size.x - 6)
	for i in lines.size():
		Look.text(_front, Vector2(middle, 82 + (i - (lines.size() - 1) / 2.0) * 13.5), lines[i], 16, Look.INK)
	var big: String = face.big
	var number := big.trim_prefix("−").trim_prefix("+").is_valid_int()
	_front.draw_set_transform(Vector2(middle, 114), 0, Vector2(bump, bump))
	Look.inked(_front, Vector2.ZERO, big, 34 if number else 21, Look.HOT if face.fatal else own[0], 5 if number else 4)
	_front.draw_set_transform(Vector2.ZERO)
	Look.text(_front, Vector2(middle, size.y - 15), face.small, 16, Look.INK)
	_front.draw_circle(Vector2(6, 8), 14, Look.INK, true, -1, true)
	_front.draw_circle(Vector2(6, 8), 11.4, Look.AIR, true, -1, true)
	Look.text(_front, Vector2(5.5, 8), str(face.cost), 20, Look.GOLD if face.cost > c.cost else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
