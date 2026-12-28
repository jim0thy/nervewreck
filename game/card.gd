class_name Card
extends Control
## One card. Hold it to see what it would do, let go to play it, or slide off it to change your mind.
## It can also be thrown up at a threat.

signal peeked(card: Card) ## a finger is on it, or has just slid off (then `held` is false)
signal played(card: Card, at: float) ## at: where on the screen it was thrown, or -1 for a tap

const SLOP := 26.0

var who := ""
var slot := 0
var parts: Array = []
var worth := {} ## what it does right now, from Run.worth
var deadly := false ## playing it would break someone
var heat := 0 ## how high the flames are, 0 to 3
var held := false
var bump := 0.0
var home := Vector2.ZERO
var _from := Vector2.ZERO
var _thrown := false
var _seed := randf() * TAU
var _clock := 0.0


static func make(owner_name: String, list: Array, value: Dictionary) -> Card:
	var c := Card.new()
	c.who = owner_name
	c.parts = list
	c.worth = value
	return c


func place(at: Vector2, area: Vector2, delay := 0.0) -> void:
	home = at
	size = area
	pivot_offset = area / 2
	position = at + Vector2(0, 260)
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(self, "position", at, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func jump() -> void:
	bump = 1.0


func _process(delta: float) -> void:
	bump = move_toward(bump, 0, delta * 4)
	if not Look.still and not held:
		rotation_degrees = sin(Time.get_ticks_msec() / 1080.0 + _seed) * 0.7
	_clock += delta
	if _clock > 0.08 or bump > 0:
		_clock = 0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_from = event.global_position
			_hold(true)
		else:
			_from = Vector2.ZERO
			if held:
				var at: float = event.global_position.x if _thrown else -1.0
				_hold(false)
				played.emit(self, at)
	elif event is InputEventMouseMotion and _from != Vector2.ZERO:
		var move: Vector2 = event.global_position - _from
		_thrown = move.y < -50
		if _thrown or held and move.y < -SLOP:
			position = home + move
			rotation = clampf(event.velocity.x * 0.0002, -0.2, 0.2)
			if not held:
				_hold(true)
		elif held != (move.length() < SLOP):
			_hold(not held)


func _hold(on: bool) -> void:
	held = on
	z_index = 5 if on else 0
	if not on:
		_thrown = false
		position = home
	scale = Vector2(1.06, 1.06) if on else Vector2.ONE
	peeked.emit(self)
	queue_redraw()


## Flies at what it hits, then is gone.
func throw(to: Vector2) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 6
	var t := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "global_position", to - size / 2, 0.16)
	t.tween_property(self, "scale", Vector2(0.3, 0.3), 0.16)
	t.tween_property(self, "modulate:a", 0.0, 0.18)
	t.chain().tween_callback(queue_free)


func _draw() -> void:
	var shades: Array = Look.CREW[who]
	var frame := Rect2(Vector2.ZERO, size)
	if heat and not Look.still:
		_flames()
	Look.box(self, Rect2(Vector2(0, 4), size), Color(Look.INK, 0.6))
	Look.box(self, frame.grow(2 if held else 0), Look.GOLD if held else Look.RED if deadly else Look.TEXT)
	var inside := frame.grow(-3)
	var split := size.y - 34
	draw_rect(Rect2(inside.position, Vector2(inside.size.x, split - 3)), shades[1])
	draw_rect(Rect2(Vector2(3, split), Vector2(inside.size.x, size.y - split - 3)), shades[0])
	for x in range(3, int(size.x) - 5, 4): # a dithered edge
		draw_rect(Rect2(x, split, 2, 2), shades[1])
		draw_rect(Rect2(x + 2, split + 2, 2, 2), shades[1])

	# The card it started as, with the parts welded on behind it.
	var middle := 54.0 if size.x > 150 else 46.0
	var several := size.x <= 150 and int(worth.hit > 0) + int(worth.guard > 0) + int(worth.calm > 0) > 1
	var figure := Vector2(60, 48) if several else Vector2(80, 64) # more numbers, less picture
	if several:
		middle = 32
	for i in range(mini(parts.size() - 1, 3), 0, -1):
		draw_texture_rect(Look.picture("card-" + parts[-i]), Rect2(middle - 62 + i * 24, 42, 40, 32), false, Color(0.75, 0.75, 0.75))
	draw_texture_rect(Look.picture("card-" + parts[0]), Rect2(Vector2(middle - figure.x / 2, (14 if parts.size() == 1 else 4) + (64 - figure.y) / 2), figure), false)

	var lines := []
	if worth.hit:
		lines.append([str(worth.hit), Color.WHITE if worth.get("times", 1) < 3 else Look.GOLD, "all" if worth.all else ""])
	if worth.guard:
		lines.append([str(worth.guard), Look.STEEL, "guard"])
	if worth.calm:
		lines.append(["−%d" % worth.calm, Look.MINT, "calm"])
	if lines.is_empty():
		lines.append(["+%d" % worth.fear, Look.RED, "panic"])
	var tall: float = [0, 40, 34, 25][lines.size()]
	var y := split / 2 - (lines.size() - 1) * (tall * 0.4)
	for line: Array in lines:
		var big := int(tall * (1 + sin(bump * PI) * 0.4))
		var right := size.x - 9
		if line[2] and lines.size() > 1 or line[2] == "all":
			Look.text(self, Vector2(right, y + 1), line[2], 17, line[1], Look.RIGHT)
			right -= Look.measure(line[2], 17) + 3
		elif line[2]:
			Look.text(self, Vector2(right, y + 25), line[2], 17, line[1], Look.RIGHT)
		Look.text(self, Vector2(right, y), line[0], big, line[1], Look.RIGHT)
		y += tall * 0.8

	var words := Book.title(parts)
	var font := 18
	while font > 13 and Look.measure(words, font) > size.x - 10:
		font -= 1
	Look.text(self, Vector2(size.x / 2, split + 17), words, font)

	if worth.fear: # its price, on the corner
		var price := "+%d" % worth.fear
		var w := Look.measure(price, 22) + 12
		Look.box(self, Rect2(-4, -6, w, 25), Look.MOOD[4][0], Look.GOLD, Look.MOOD[4][1])
		Look.text(self, Vector2(-4 + w / 2, 6), price, 22)


func _flames() -> void:
	var t := Time.get_ticks_msec() / 1000.0 + _seed
	for x in range(1, int(size.x / 4) - 1):
		var tall := heat * 1.6 * maxf(0.1, 0.5 + 0.3 * sin(x * 1.1 + t * 6) + 0.3 * sin(x * 0.53 - t * 9) + randf_range(-0.12, 0.12))
		for part: Array in [[1.0, Color("8f1a14")], [0.7, Color("f2562b")], [0.35, Color("ffde7a")]]:
			var h := roundf(tall * part[0]) * 4
			draw_rect(Rect2(x * 4, -h, 4, h + 4), part[1])
