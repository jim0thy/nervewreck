extends Control
## Something worth stopping for: two cards welded into one, or a relic that is now yours.
## It covers the screen for a second or two, and a tap ends it.

signal over

const CARD := Vector2(172, 226)
const CLASH := 0.3 ## when the two cards meet, or the relic lands
const WELD := 2.0
const RELIC := 1.5
const LEAVE := 0.24

var _id := ""
var _parts: Array = [] # the two cards that go into a weld
var _title := ""
var _words := PackedStringArray()
var _stamp := ""
var _clock := 0.0
var _length := 0.0
var _hit := false
var _sparks: Array = [] # [direction, how far]
var _safe := Rect2(0, 0, 390, 844)


func _ready() -> void:
	hide()
	set_process(false)


func fit(safe: Rect2) -> void:
	_safe = safe
	queue_redraw()


## stamp is a line for the first time this weld is made.
func weld(id: String, stamp := "") -> void:
	_open(id, Data.CARDS[id].from, stamp, WELD + (0.4 if stamp else 0.0))


## A relic or an upgrade.
func relic(id: String) -> void:
	_open(id, [], "", RELIC)


func _open(id: String, parts: Array, stamp: String, length: float) -> void:
	_id = id
	_parts = parts
	_stamp = stamp
	_length = length
	_title = Words.prize(id).name
	_words = Look.wrap(Words.about(id), 20, minf(_safe.size.x - 48, 420))
	_clock = 0.0
	_hit = false
	_sparks = range(34).map(func(_i: int) -> Array: return [Vector2.from_angle(randf() * TAU), randf_range(120, 330)])
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	if not _hit and _clock >= CLASH:
		_hit = true
		Sounds.play("weld" if _parts else "rare")
		Sounds.play("slam5" if _parts else "slam3")
		Sounds.feel("kill" if _parts else "thud")
		Music.duck(0.8)
	if _clock >= _length + LEAVE:
		hide()
		set_process(false)
		over.emit()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _clock > CLASH + 0.15:
		_clock = maxf(_clock, _length)


func _draw() -> void:
	var out := clampf((_clock - _length) / LEAVE, 0, 1)
	var since := _clock - CLASH
	var middle := Vector2(_safe.get_center().x, _safe.position.y + _safe.size.y * 0.4)
	if Look.still:
		since = maxf(since, 0.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.9 * (1 - out) * clampf(_clock / 0.15, 0, 1)))
	var crew: String = Data.CARDS[_id].crew if Data.CARDS.has(_id) else ""
	if since > 0:
		var far := size.length() * 1.2
		draw_set_transform(middle, 0.0 if Look.still else _clock * 0.05)
		draw_rect(Rect2(-far, -far, far * 2, far * 2), Color((Look.CREW[crew][0] if crew else Look.MOOD[1][0]).darkened(0.55), 1 - out))
		draw_texture_rect(Look.picture("rays"), Rect2(-far / 2, -far / 2, far, far), false, Color(1, 1, 1, 1 - out))
	var shake := Vector2.ZERO
	if since > 0 and since < 0.25 and not Look.still:
		shake = Vector2(sin(since * 90), cos(since * 70)) * 12 * (1 - since / 0.25)
	if since <= 0:
		if _parts: # the two of them rush at each other
			var t := pow(clampf(_clock / CLASH, 0, 1), 2)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				_face(middle + Vector2(side * lerpf(size.x * 0.75, 34, t), 0), side * lerpf(0.5, 0.08, t), 0.72, _parts[i], 1)
		else:
			var t := pow(clampf(_clock / CLASH, 0, 1), 2)
			_face(middle, 0.4 * (1 - t), lerpf(3.4, 1, t), _id, t)
		return
	var grow := 1.0
	if not Look.still:
		grow = lerpf(0.5, 1.22, since / 0.1) if since < 0.1 and _parts else 1 + 0.22 * maxf(0, 1 - since / 0.28)
	var at := middle + shake
	if out > 0 and not Look.still: # a relic goes to its place with the others, a card to the deck
		var home := _safe.position + Vector2(30, 24) if not _parts else Vector2(_safe.end.x - 40, _safe.end.y)
		at = middle.lerp(home, out * out)
		grow = lerpf(1, 0.16, out)
	_face(at, -0.03, grow, _id, 1 - out * 0.5)
	if not Look.still:
		for spark: Array in _sparks:
			var life := since / 0.6
			if life < 1:
				var tip: Vector2 = middle + spark[0] * spark[1] * (1 - pow(1 - life, 3)) + Vector2(0, 90 * life * life)
				var long: Vector2 = spark[0] * 20 * (1 - life)
				draw_colored_polygon(PackedVector2Array([tip + long, tip + long.orthogonal() * 0.3, tip - long, tip - long.orthogonal() * 0.3]) if life < 0.95 else PackedVector2Array([tip, tip + Vector2(1, 0), tip + Vector2(0, 1)]), Look.GOLD if spark[1] > 200 else Color.WHITE)
		if since < 0.12:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.9 * (1 - since / 0.12)))
	if out > 0:
		return
	var y := middle.y + CARD.y / 2 + 50
	Look.inked(self, Vector2(middle.x, y), _title, 50, Look.TEXT, 12)
	y += 42
	if _stamp:
		var w := Look.measure(_stamp, 24, true) + 28
		var k := 1.0 if Look.still else lerpf(1.7, 1, clampf((since - 0.35) / 0.12, 0, 1))
		if since > 0.35:
			draw_set_transform(Vector2(middle.x, y + 6), -0.03, Vector2(k, k))
			Look.draw_shape(self, Look.cut(Rect2(-w / 2, -17, w, 34)), Look.GOLD, Look.INK, 3, 2)
			Look.text(self, Vector2.ZERO, _stamp, 24, Look.INK)
			draw_set_transform(Vector2.ZERO)
		y += 42
	for line in _words:
		Look.text(self, Vector2(middle.x, y), line, 20, Look.TEXT)
		y += 23


## A big card with only its picture and, for the parts of a weld, its name.
func _face(at: Vector2, turn: float, grow: float, id: String, solid: float) -> void:
	var crew: String = Data.CARDS[id].crew if Data.CARDS.has(id) else ""
	draw_set_transform(at, turn, Vector2(grow, grow))
	var box := Rect2(-CARD / 2, CARD)
	Look.card(self, box, crew, CARD.y - 6, Look.GOLD, 4)
	draw_texture_rect(Look.card_picture(id), Rect2(-76, -61, 152, 122), false, Color(1, 1, 1, solid))
	draw_set_transform(Vector2.ZERO)
