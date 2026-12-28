extends Part
## Everything that flies over a fight: numbers, sparks, slashes and breaking creatures.
## Places are given in screen coordinates.

var _bits: Array = [] # [place, speed, colour, life, full life]
var _shards: Array = [] # [texture, source, place, speed]
var _shard_time := 0.0
var _slash := 0.0
var _slash_flip := false
var _slash_box := Rect2()
var _flash := Color(0, 0, 0, 0)
var _flash_box := Rect2()


func _process(delta: float) -> void:
	for bit: Array in _bits:
		bit[0] += bit[1] * delta * (bit[3] / bit[4]) * 2
		bit[3] -= delta
	_bits = _bits.filter(func(bit: Array) -> bool: return bit[3] > 0)
	_shard_time += delta
	if _shard_time > 0.9:
		_shards = []
	_slash = move_toward(_slash, 0, delta / 0.26)
	_flash.a = move_toward(_flash.a, 0, delta * 3)
	refresh([_flash.a, _slash, _bits.size(), _shard_time if _bits or _shards else 0.0])


func _draw() -> void:
	draw_set_transform(-global_position)
	if _flash.a > 0:
		draw_rect(_flash_box, _flash)
	if _slash > 0:
		var b := _slash_box
		var down := minf(1, (1 - _slash) / 0.4)
		for cut: Array in [[0.22, 0.02, Look.WARN], [0.24, 0.02, Color.WHITE], [0.44, 0.02, Look.WARN], [0.46, 0.03, Color.WHITE], [0.68, 0.02, Look.WARN], [0.7, 0.02, Color.WHITE]]:
			var x0: float = 1 - cut[0] if _slash_flip else cut[0]
			var lean := 0.2 if _slash_flip else -0.2
			var a := b.position + Vector2(b.size.x * x0 - lean * 0.5 * b.size.y, 0)
			var far := a + Vector2(lean * b.size.y * down, b.size.y * down)
			draw_line(a, far, Color(cut[2], minf(1, _slash * 1.8)), cut[1] * b.size.x)
	for bit: Array in _bits:
		var s: float = 8 * maxf(0.3, bit[3] / bit[4])
		draw_rect(Rect2(bit[0] - Vector2(s, s) / 2, Vector2(s, s)), bit[2])
	for shard: Array in _shards:
		var t := _shard_time
		var keep := maxf(1, ceilf(6 * (1 - t / 0.9)))
		var at: Vector2 = shard[2] + shard[3] * t + Vector2(0, 520 * t * t)
		draw_texture_rect_region(shard[0], Rect2(at, Vector2(keep, keep) * 2), Rect2(shard[1], Vector2(keep, keep)))


func flash(box: Rect2, colour: Color, level: float) -> void:
	_flash_box = box
	_flash = Color(colour, level / 3 if Look.still else level)


func slash(box: Rect2, flip: bool) -> void:
	if not Look.still:
		_slash = 1.0
		_slash_flip = flip
		_slash_box = Rect2(box.position + box.size * Vector2(0.12, 0.08), box.size * Vector2(0.76, 0.84))


func sparks(at: Vector2, colour: Color, count: int, far: float) -> void:
	if Look.still:
		return
	for i in count:
		var life := randf_range(0.35, 0.7)
		_bits.append([at, Vector2.from_angle(randf() * TAU) * randf_range(50, 50 + far) / life, colour if i % 3 else Color.WHITE, life, life])


## A dead creature flies apart in blocks of its own pixels.
func shatter(threat: Threat, alarmed: bool) -> void:
	if Look.still:
		return
	var picture := Look.picture(threat.id + ("-alarm" if alarmed else "-cold"))
	var w := picture.get_width() / 4
	var h := picture.get_height()
	var k := threat.pixel() / 2
	var corner := threat.global_position + Vector2(threat.size.x / 2 - w * k, threat.size.y - h * 2 * k)
	_shard_time = 0
	for y in range(0, h, 6):
		for x in range(0, w, 6):
			var out := Vector2((x - w / 2.0) / w * 340 + randf_range(-90, 90), (y - h / 2.0) / h * 180 - 120 - randf() * 180)
			_shards.append([picture, Vector2(x, y), corner + Vector2(x, y) * 2 * k, out])


## A number or word that jumps out, then floats up and away.
func pop(at: Vector2, words: String, font_size: int, colour := Look.CREAM, hold := 0.0) -> void:
	var label := write(at, words, font_size, colour)
	label.scale = Vector2(1.7, 1.7)
	var t := label.create_tween()
	t.tween_property(label, "scale", Vector2.ONE, 0.19)
	t.tween_interval(hold)
	t.tween_property(label, "position:y", label.position.y - 46, 0.76).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.76).set_ease(Tween.EASE_IN)
	t.tween_callback(label.queue_free)


## Words centred on a place, kept inside the screen.
func write(at: Vector2, words: String, font_size: int, colour: Color) -> Label:
	var label := Look.label(words, font_size, colour)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Look.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	label.size = Vector2(maxf(Look.measure(words, font_size), 200), font_size * 1.1)
	label.pivot_offset = label.size / 2
	var half := Look.measure(words, font_size) / 2 + 6
	var x := at.x - global_position.x
	label.position = Vector2(clampf(x, half, maxf(half, size.x - half)), at.y - global_position.y) - label.size / 2
	return label


## The multiplier flies from its box into the hit.
func fly(from: Vector2, to: Vector2, words: String, colour: Color) -> void:
	var label := write(from, words, 46, colour)
	var t := label.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(label, "position", label.position + to - from, 0.14)
	t.tween_property(label, "scale", Vector2(1.5, 1.5), 0.14)
	t.chain().tween_callback(label.queue_free)


## A relic says what it just did, under its picture.
func say(at: Vector2, title: String, words: String) -> Control:
	var box := Control.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.size = Vector2(maxf(Look.measure(title, 20), Look.measure(words, 20)) + 20, 46)
	box.position = Vector2(maxf(4, at.x), at.y) - global_position
	box.draw.connect(func() -> void:
		Look.box(box, Rect2(Vector2.ZERO, box.size), Look.INK)
		Look.text(box, Vector2(10, 13), title, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0)
		Look.text(box, Vector2(10, 32), words, 20, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 0))
	add_child(box)
	box.scale = Vector2(1.3, 1.3)
	var t := box.create_tween()
	t.tween_property(box, "scale", Vector2.ONE, 0.13)
	t.tween_interval(0.59)
	t.tween_property(box, "modulate:a", 0.0, 0.18)
	t.tween_callback(box.queue_free)
	return box


func banner(at_y: float, title: String, words: String, edge := Look.GREEN) -> void:
	var bar := Control.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.size = Vector2(size.x, 96)
	bar.position = Vector2(0, at_y - global_position.y - 96)
	bar.pivot_offset = bar.size / 2
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(-Look.BLEED, 0, bar.size.x + Look.BLEED * 2, 96), Color(Look.INK, 0.85))
		for y: float in [0, 92]:
			bar.draw_rect(Rect2(-Look.BLEED, y, bar.size.x + Look.BLEED * 2, 4), edge)
		Look.text(bar, Vector2(bar.size.x / 2, 35), title, 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3)
		Look.text(bar, Vector2(bar.size.x / 2, 71), words, mini(26, int(26 * (bar.size.x - 20) / Look.measure(words, 26))), Look.MINT if edge == Look.GREEN else Look.CREAM))
	add_child(bar)
	bar.scale.y = 0
	var t := bar.create_tween()
	t.tween_property(bar, "scale:y", 1.0, 0.15)
	t.tween_interval(1.12)
	t.tween_property(bar, "modulate:a", 0.0, 0.23)
	t.tween_callback(bar.queue_free)
