class_name Effects
extends Control
## Everything that flies over the game: numbers, sparks and creatures breaking into pixels.
## Places are given on the screen.

var _bits: Array = [] # [place, speed, colour, life, full life]
var _shards: Array = [] # [picture, source, place, speed, scale]
var _age := 0.0
var _flash := Color(0, 0, 0, 0)


func _process(delta: float) -> void:
	for bit: Array in _bits:
		bit[0] += bit[1] * delta * (bit[3] / bit[4]) * 2
		bit[3] -= delta
	_bits = _bits.filter(func(bit: Array) -> bool: return bit[3] > 0)
	_age += delta
	if _age > 0.9:
		_shards.clear()
	_flash.a = move_toward(_flash.a, 0, delta * 2.5)
	queue_redraw()


func _draw() -> void:
	if _flash.a > 0:
		draw_rect(Rect2(Vector2.ZERO, size), _flash)
	draw_set_transform(-global_position)
	for bit: Array in _bits:
		var s: float = 8 * maxf(0.3, bit[3] / bit[4])
		draw_rect(Rect2(bit[0] - Vector2(s, s) / 2, Vector2(s, s)), bit[2])
	for shard: Array in _shards:
		var keep := maxf(1, ceilf(6 * (1 - _age / 0.9)))
		var at: Vector2 = shard[2] + shard[3] * _age + Vector2(0, 520 * _age * _age)
		draw_texture_rect_region(shard[0], Rect2(at, Vector2(keep, keep) * shard[4]), Rect2(shard[1], Vector2(keep, keep)))


func flash(colour: Color, level: float) -> void:
	_flash = Color(colour, level / 3 if Look.still else level)


func sparks(at: Vector2, colour: Color, count: int, far: float) -> void:
	for i in 0 if Look.still else count:
		var life := randf_range(0.35, 0.7)
		_bits.append([at, Vector2.from_angle(randf() * TAU) * randf_range(50, 50 + far) / life, colour if i % 3 else Color.WHITE, life, life])


func shatter(t: Threat, alarmed: bool) -> void:
	if Look.still:
		return
	var picture := Look.picture(t.id + ("-alarm" if alarmed else "-cold"))
	var box := t.figure()
	var k := t.pixel()
	_age = 0
	for y in range(0, int(box.size.y / k), 6):
		for x in range(0, int(box.size.x / k), 6):
			var away := Vector2(x, y) * k / box.size - Vector2(0.5, 0.5)
			_shards.append([picture, Vector2(x, y), box.position + Vector2(x, y) * k, away * Vector2(340, 180) + Vector2(randf_range(-90, 90), -120 - randf() * 180), k])


## A word or number that stays until it's told to go.
func write(at: Vector2, words: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", Look.FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Look.INK)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	label.size = Vector2(maxf(Look.measure(words, font_size) + 10, 160), font_size * 1.1)
	label.pivot_offset = label.size / 2
	var half := Look.measure(words, font_size) / 2 + 8
	var x := clampf(at.x - global_position.x, half, maxf(half, size.x - half))
	label.position = Vector2(x, at.y - global_position.y) - label.size / 2
	return label


func leave(label: Label, wait := 0.0) -> void:
	var t := label.create_tween()
	t.tween_interval(wait)
	t.tween_property(label, "position:y", label.position.y - 46, 0.7).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	t.tween_callback(label.queue_free)


func pop(at: Vector2, words: String, font_size: int, colour := Look.TEXT, wait := 0.1) -> void:
	var label := write(at, words, font_size, colour)
	label.scale = Vector2(1.7, 1.7)
	label.create_tween().tween_property(label, "scale", Vector2.ONE, 0.16)
	leave(label, wait)


func fly(from: Vector2, to: Vector2, words: String, colour: Color) -> void:
	var label := write(from, words, 46, colour)
	var t := label.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(label, "position", label.position + to - from, 0.13)
	t.tween_property(label, "scale", Vector2(1.5, 1.5), 0.13)
	t.chain().tween_callback(label.queue_free)
