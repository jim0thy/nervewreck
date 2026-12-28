class_name Card
extends Part
## One card in the hand. The hand moves it; this only draws it.

var id := ""
var face := {}
var picked := false
var dragged := false
var tilt := 0.0
var glide: Tween ## moving to its place in the hand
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
	refresh([face, picked, bump, Look.shine() if Data.CARDS[id].rare else 0.0], _front)


func jump(delay: float) -> void:
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(self, "bump", 1.7, 0.1)
	t.tween_property(self, "bump", 1.0, 0.24)


func _draw_front() -> void:
	var c: Dictionary = Data.CARDS[id]
	var middle := size.x / 2
	Look.box(_front, Rect2(Vector2(0, 4), size), Color(Look.INK, 0.6))
	Look.card(_front, Rect2(Vector2.ZERO, size), c.crew, 56, Look.GOLD if picked or c.rare else Look.HOT if face.fatal else Look.TEXT, 2.0 if picked else 0.0, c.rare)
	_front.draw_texture_rect(_picture, Rect2(middle - 40, 2, 80, 64), false)
	var lines := Look.wrap(c.name, 17, size.x - 8)
	for i in lines.size():
		Look.text(_front, Vector2(middle, 81 + (i - (lines.size() - 1) / 2.0) * 14), lines[i], 17)
	var big: String = face.big
	var number := big.trim_prefix("−").trim_prefix("+").is_valid_int()
	_front.draw_set_transform(Vector2(middle, 113), 0, Vector2(bump, bump))
	Look.text(_front, Vector2.ZERO, big, 32 if number else 23, Look.GOLD if face.fatal else Color.WHITE)
	_front.draw_set_transform(Vector2.ZERO)
	Look.text(_front, Vector2(middle, size.y - 17), face.small, 17, Look.CREW[c.crew][2])
	Look.box(_front, Rect2(-3, -5, 26, 26), Look.AIR, Look.AIR_LIGHT, Look.AIR_DARK, 3, 3)
	Look.text(_front, Vector2(10, 8), str(face.cost), 24, Look.WARN if face.cost > c.cost else Look.TEXT)
