extends Part
## Everything that flies over a fight: numbers, sparks, slashes and breaking creatures.
## Places are given in screen coordinates.

var _bits: Array = [] # [place, speed, colour, life, full life]
var _shards: Array = [] # [texture, corners, place, speed, spin, corners in the texture]
var _shard_time := 0.0
var _rings: Array = [] # [place, colour, age, size, turn]
var _slash := 0.0
var _slash_flip := false
var _slash_box := Rect2()
var _flash := Color(0, 0, 0, 0)
var _flash_box := Rect2()
var _banner: Control # the last one, until it is gone


func _process(delta: float) -> void:
	for bit: Array in _bits:
		bit[0] += bit[1] * delta * (bit[3] / bit[4]) * 2
		bit[3] -= delta
	_bits = _bits.filter(func(bit: Array) -> bool: return bit[3] > 0)
	for ring_: Array in _rings:
		ring_[2] += delta
	_rings = _rings.filter(func(ring_: Array) -> bool: return ring_[2] < 0.3)
	_shard_time += delta
	if _shard_time > 0.9:
		_shards = []
	_slash = move_toward(_slash, 0, delta / 0.26)
	_flash.a = move_toward(_flash.a, 0, delta * 3)
	refresh([_flash.a, _slash, _bits.size(), _rings.map(func(ring_: Array) -> float: return ring_[2]), _shard_time if _bits or _shards else 0.0])


func _draw() -> void:
	draw_set_transform(-global_position)
	if _flash.a > 0:
		draw_rect(_flash_box, _flash)
	if _slash > 0:
		var b := _slash_box
		var down := minf(1, (1 - _slash) / 0.4)
		var lean := 0.2 if _slash_flip else -0.2
		for at: float in [0.24, 0.47, 0.7]: # three claw marks, thick in the middle
			var a := b.position + Vector2(b.size.x * (1 - at if _slash_flip else at) - lean * 0.5 * b.size.y, 0)
			var far := a + Vector2(lean * b.size.y * down, b.size.y * down)
			var middle := a.lerp(far, 0.45)
			for part: Array in [[Look.INK, 0.042], [Look.TEXT, 0.024]]:
				var side := Vector2(part[1] * b.size.x, 0)
				draw_colored_polygon(PackedVector2Array([a, middle + side, far, middle - side]), Color(part[0], minf(1, _slash * 1.8)))
	for ring_: Array in _rings:
		var t: float = ring_[2] / 0.3
		var out: float = ring_[3] * (0.45 + 0.75 * ease(t, 0.3))
		if t < 0.62: # a jagged star that is gone almost at once
			var star := PackedVector2Array()
			for i in 22:
				star.append(ring_[0] + Vector2.from_angle(ring_[4] + TAU * i / 22) * out * (1.0 if i % 2 else 0.6 - 0.2 * t) * (0.86 + 0.14 * sin(i * 5.3 + ring_[4] * 9)))
			Look.draw_shape(self, star, Look.TEXT if t < 0.16 else ring_[1], Look.INK, 6 * (1 - t))
		else:
			draw_arc(ring_[0], out * 0.95, 0, TAU, 30, Color(ring_[1], 1 - t), 7 * (1 - t) + 1, true)
	for bit: Array in _bits:
		var long: float = 13 * maxf(0.3, bit[3] / bit[4])
		var way: Vector2 = bit[1].normalized() * long
		draw_colored_polygon(PackedVector2Array([bit[0] + way, bit[0] + way.orthogonal() * 0.35, bit[0] - way * 0.6, bit[0] - way.orthogonal() * 0.35]), bit[2])
	for shard: Array in _shards:
		var t := _shard_time
		var keep := maxf(0.05, 1 - t / 0.9)
		draw_set_transform(-global_position + shard[2] + shard[3] * t + Vector2(0, 520 * t * t), shard[4] * t, Vector2(keep, keep))
		draw_colored_polygon(shard[1], Color.WHITE, shard[5], shard[0])


func flash(box: Rect2, colour: Color, level: float) -> void:
	_flash_box = box
	_flash = Color(colour, level / 3 if Look.still else level)


func slash(box: Rect2, flip: bool) -> void:
	if not Look.still:
		_slash = 1.0
		_slash_flip = flip
		_slash_box = Rect2(box.position + box.size * Vector2(0.12, 0.08), box.size * Vector2(0.76, 0.84))


## Something lands: a comic star for a moment. wide is how far it reaches.
func ring(at: Vector2, colour: Color, wide := 62.0) -> void:
	if not Look.still:
		_rings.append([at, colour, 0.0, wide, randf() * TAU])


func sparks(at: Vector2, colour: Color, count: int, far: float) -> void:
	if Look.still:
		return
	for i in count:
		var life := randf_range(0.35, 0.7)
		_bits.append([at, Vector2.from_angle(randf() * TAU) * randf_range(50, 50 + far) / life, colour if i % 3 else Color.WHITE, life, life])


## Slanted panels slam in across the screen, one for each of these crew members. box is the
## strip they fill.
func cut_in(crew: Array, box: Rect2, panic: int) -> void:
	if Look.still:
		return
	var wide := (box.size.x + 60) / crew.size()
	for i in crew.size():
		var who: String = crew[i]
		var panel := Control.new()
		panel.mouse_filter = MOUSE_FILTER_IGNORE
		panel.size = Vector2(wide, box.size.y)
		panel.draw.connect(func() -> void:
			var shape := PackedVector2Array([Vector2(22, 0), Vector2(wide + 18, 0), Vector2(wide - 22, box.size.y), Vector2(-18, box.size.y)])
			Look.draw_shape(panel, shape, Look.CREW[who][0], Look.INK, 7, 4)
			var side := wide * 1.4
			Page.through(panel, shape, Look.picture("rays"), Rect2(panel.size / 2 - Vector2(side, side) / 2, Vector2(side, side)))
			var k := minf(1.9, box.size.y / 78)
			Page.through(panel, shape, Look.face(who, panic), Rect2(Vector2(wide * (0.5 if crew.size() > 1 else 0.3) - 64 * k, box.size.y - 92 * k), Vector2(128, 120) * k))
			Look.draw_shape(panel, shape, Look.NONE, Look.TEXT, 2.4))
		add_child(panel)
		move_child(panel, i) # under the numbers
		var home := box.position + Vector2(-30 + i * wide, 0) - global_position
		var out := Vector2(size.x + 60, 0) * (1 if i % 2 else -1)
		panel.position = home + out
		var t := panel.create_tween()
		t.tween_interval(i * 0.05)
		t.tween_property(panel, "position", home, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(panel, "position", home - out * 0.03, 0.3)
		t.tween_property(panel, "position", home - out, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(panel.queue_free)


## A dead creature flies apart like cut paper.
func shatter(threat: Threat) -> void:
	if Look.still:
		return
	var fig := threat.figure()
	fig.position += threat.global_position
	var seen := fig.intersection(threat.get_global_rect())
	var side := maxf(24, seen.size.x / 6)
	_shard_time = 0
	for y in ceili(seen.size.y / side):
		for x in ceili(seen.size.x / side):
			var corner := seen.position + Vector2(x, y) * side
			for half: Array in [[Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)], [Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]]:
				var middle: Vector2 = corner + (half[0] + half[1] + half[2]) / 3 * side
				var points := PackedVector2Array()
				var from := PackedVector2Array()
				for p: Vector2 in half:
					points.append(corner + p * side - middle)
					from.append((corner + p * side - fig.position) / fig.size)
				var out := (middle - seen.get_center()) / seen.size * Vector2(340, 180) + Vector2(randf_range(-90, 90), -120 - randf() * 180)
				_shards.append([threat.picture(), points, middle, out, randf_range(-9, 9), from])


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
	label.add_theme_font_override("font", Look.LOUD)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Look.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	label.size = Vector2(maxf(Look.measure(words, font_size, true), 200), font_size * 1.1)
	label.pivot_offset = label.size / 2
	var half := Look.measure(words, font_size, true) / 2 + 6
	var x := at.x - global_position.x
	label.position = Vector2(clampf(x, half, maxf(half, size.x - half)), at.y - global_position.y) - label.size / 2
	return label


## A prize jumps out of its egg and flies to what has been taken so far.
func fetch(from: Vector2, to: Vector2, picture: Texture2D) -> void:
	var icon := TextureRect.new()
	icon.texture = picture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.size = Vector2(64, 64)
	icon.pivot_offset = icon.size / 2
	icon.position = from - global_position - icon.size / 2
	add_child(icon)
	var t := icon.create_tween()
	t.tween_property(icon, "scale", Vector2(1.7, 1.7), 0.14).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.16)
	t.tween_property(icon, "position", to - global_position - icon.size / 2, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(icon, "scale", Vector2(0.5, 0.5), 0.26)
	t.tween_callback(icon.queue_free)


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
		Look.draw_shape(box, Look.cut(Rect2(Vector2.ZERO, box.size)), Look.TEXT, Look.INK, 3, 2)
		Look.text(box, Vector2(10, 13), title, 20, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0)
		Look.text(box, Vector2(10, 32), words, 20, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 0))
	add_child(box)
	box.scale = Vector2(1.3, 1.3)
	var t := box.create_tween()
	t.tween_property(box, "scale", Vector2.ONE, 0.13)
	t.tween_interval(0.59)
	t.tween_property(box, "modulate:a", 0.0, 0.18)
	t.tween_callback(box.queue_free)
	return box


## Whether a banner is across the room.
func announcing() -> bool:
	return is_instance_valid(_banner)


func banner(at_y: float, title: String, words: String, edge := Look.GREEN) -> void:
	var bar := Control.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.size = Vector2(size.x, 96)
	bar.position = Vector2(0, at_y - global_position.y - 96)
	bar.pivot_offset = bar.size / 2
	bar.draw.connect(func() -> void:
		Look.draw_shape(bar, PackedVector2Array([Vector2(-Look.BLEED, 14), Vector2(bar.size.x + Look.BLEED, 0), Vector2(bar.size.x + Look.BLEED, 84), Vector2(-Look.BLEED, 96)]), Look.INK, edge, 4)
		Look.text(bar, Vector2(bar.size.x / 2, 35), title, 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3)
		Look.text(bar, Vector2(bar.size.x / 2, 71), words, mini(26, int(26 * (bar.size.x - 20) / Look.measure(words, 26))), Look.MINT if edge == Look.GREEN else Look.CREAM))
	add_child(bar)
	_banner = bar
	bar.scale.y = 0
	var t := bar.create_tween()
	t.tween_property(bar, "scale:y", 1.0, 0.15)
	t.tween_interval(1.12)
	t.tween_property(bar, "modulate:a", 0.0, 0.23)
	t.tween_callback(bar.queue_free)
