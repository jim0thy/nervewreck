class_name Card
extends Part
## One card in the hand. The hand moves it; this only draws it.

var id := ""
var face := {}
var picked := false
var dragged := false
var tilt := 0.0
var home := Vector2.ZERO ## where the hand wants it
var big := 1.0 ## and how large
var wait := 0.0 ## until it is dealt, in seconds
var flip := 1.0 ## 0 is face down, 1 is face up
var armed := false ## held high enough to be played when it is let go
var burn := 0 ## 1 if it would kill something, 2 if it would clear the room
var heat := 0.0 ## how high its flames are
var bump := 1.0 ## how big the number is, for when the multiplier steps up
var _picture: Texture2D
var _front := layer(_draw_front) # Godot redraws whatever turns, so the picture is on a sheet of its own
var _seed := randf() * TAU
var _speed := Vector2.ZERO


func _init(card_id: String) -> void:
	id = card_id
	mouse_filter = MOUSE_FILTER_IGNORE
	_picture = Look.card_picture(id)
	_front.pivot_offset_ratio = Vector2(0.5, 0.5)
	resized.connect(func() -> void: pivot_offset = size / 2)


func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	if wait > 0:
		wait -= delta
		if wait > 0:
			return
		Sounds.play("deal")
	visible = true
	_follow(delta)
	flip = move_toward(flip, 1.0, delta / 0.2)
	_front.scale.x = 1.0 if Look.still else maxf(0.02, absf(cos(flip * PI)))
	heat = lerpf(heat, [0.0, 0.8, 1.2][burn], 1 - exp(-delta * 9))
	refresh([face, picked, bump, armed, flip < 0.5, Look.shine() if Data.CARDS[id].rare else 0.0], _front)


## On a spring, so it swings into place and leans the way it is going.
func _follow(delta: float) -> void:
	if Look.still:
		position = home
		scale = Vector2.ONE * big
		rotation_degrees = 0.0 if picked else tilt
		return
	var stiff := 1500.0 if dragged else 420.0
	var steps := maxi(1, ceili(delta * 60 - 0.1)) # in one long step, a slow screen would fling it away
	for i in steps:
		_speed += ((home - position) * stiff - _speed * sqrt(stiff) * 1.45) * delta / steps
		position += _speed * delta / steps
	scale = scale.lerp(Vector2.ONE * big, 1 - exp(-delta * 16))
	var sway := 0.0 if picked else sin(Time.get_ticks_msec() / 1080.0 + _seed) * 0.8
	var lean := clampf(_speed.x * 0.022, -20, 20)
	rotation_degrees = lerpf(rotation_degrees, (0.0 if picked else tilt + sway) + lean, 1 - exp(-delta * 18))


## Its corners on the screen, with room for the cost, which sticks out.
func outline() -> PackedVector2Array:
	var box := Rect2(Vector2.ZERO, size).grow(5)
	return get_global_transform() * PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])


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
	if flip < 0.5: # its back
		Look.rounded(_front, Rect2(Vector2.ZERO, size), Look.TEXT, Look.INK, 2, 7)
		_front.draw_rect(Rect2(Vector2.ZERO, size).grow(-6), Look.EMBER)
		_front.draw_rect(Rect2(Vector2.ZERO, size).grow(-6), Look.INK, false, 2.6, true)
		Look.inked(_front, size / 2, "N", 44, Look.GOLD, 8)
		return
	if armed: # let go and it plays
		Look.rounded(_front, Rect2(Vector2.ZERO, size).grow(9), Look.GOLD, Look.INK, 3, 13)
	Look.card(_front, Rect2(Vector2.ZERO, size), c.crew, split, Look.GOLD if picked or c.rare else Look.HOT if face.fatal else Look.TEXT, 3.0 if picked else 0.0, c.rare)
	var k := minf(1, (size.x - 10) / 66)
	_front.draw_texture_rect(_picture, Rect2(middle - 40 * k, 37 - 32 * k, 80 * k, 64 * k), false)
	if face.fatal: # who it would cost you
		var spot := Rect2(size.x - 41, 30, 40, 38)
		Look.draw_shape(_front, Look.cut(spot, 3), Look.RED, Look.INK, 3)
		_front.draw_texture_rect_region(Look.face(c.crew, 0, true), spot.grow(-2), Rect2(72, 20, 304, 286))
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
