extends Control
## The cards you hold. Touch one to preview it, then swipe it up or tap it again to play it.

signal picked(index: int)
signal aimed(x: float) ## a card is being dragged above the hand, at this screen x, or INF if it is too low to play
signal played(index: int)
signal landed(at: Vector2, crew: String) ## a card that was played has reached what it was thrown at

const PLAY_AT := 60.0 ## how far up a swipe has to go
const TAP := 14.0

var enabled := true:
	set(to):
		if to and not enabled:
			enabled = true
			_grant()
		enabled = to
var from := Vector2.INF ## where cards are dealt from, on the screen
var pick := -1
var widest := 82.0 ## the most a card may take
var _cards: Array[Card] = []
var _drag := -1
var _again := false
var _from := Vector2.ZERO
var _move := Vector2.ZERO
var _wish := "" # a card touched while something was still playing out
var _wished := 0 # and when
var _held := false # the thumb is still down
var _finger := Vector2.ZERO


func _ready() -> void:
	resized.connect(func() -> void:
		_drag = -1 # the screen changed under the thumb
		settle())


## Keeps the cards that are still held, deals new ones in, and throws played ones away.
func show_cards(ids: Array, faces: Array, thrown_to := Vector2.INF) -> void:
	var old := _cards.duplicate()
	var dealt := 0
	_cards.clear()
	for i in ids.size():
		var found := old.find_custom(func(c: Card) -> bool: return c.id == ids[i])
		var card: Card
		if found >= 0:
			card = old.pop_at(found)
		else:
			card = Card.new(ids[i])
			card.position = (from - global_position) / scale if from != Vector2.INF else Vector2(size.x + 20, 40)
			card.scale = Vector2(0.35, 0.35)
			card.rotation = 0.5
			if not Look.still:
				card.flip = 0.0
				card.visible = false
				card.wait = 0.03 + dealt * 0.06
			dealt += 1
			add_child(card)
		move_child(card, i)
		_cards.append(card)
		card.face = faces[i]
	for i in old.size():
		_throw(old[i], thrown_to, i)
	settle()


## A played card jumps up, then slams into what it hits. Unused ones are swept off the table.
func _throw(card: Card, to: Vector2, nth: int) -> void:
	card.set_process(false)
	card.visible = card.wait <= 0
	card.armed = false
	var t := card.create_tween().set_parallel()
	if to == Vector2.INF:
		t.tween_property(card, "position", Vector2(-130, 90 + nth * 8), 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(nth * 0.03)
		t.tween_property(card, "rotation", -0.7, 0.24).set_delay(nth * 0.03)
		t.chain().tween_callback(card.queue_free)
		return
	card.z_index = 2
	var crew: String = Data.CARDS[card.id].crew
	var middle := card.size / 2
	var up := card.position.lerp((to - global_position) / scale - middle, 0.16) - Vector2(0, 26)
	if not Look.still:
		t.tween_property(card, "position", up, 0.08).set_ease(Tween.EASE_OUT)
		t.tween_property(card, "scale", Vector2(1.3, 1.3), 0.08).set_ease(Tween.EASE_OUT)
		t.tween_property(card, "rotation", 0.0, 0.08)
		t.tween_property(card, "modulate", Color(1.12, 1.12, 1.12), 0.08)
		t.chain()
	t.tween_property(card, "global_position", to - middle, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(card, "scale", Vector2(0.5, 0.5), 0.13).set_ease(Tween.EASE_IN)
	t.tween_property(card, "rotation", 0.5 if to.x > card.global_position.x else -0.5, 0.13)
	t.chain().tween_callback(func() -> void:
		landed.emit(to, crew)
		card.queue_free())


func settle() -> void:
	if size.x == 0 or _cards.is_empty():
		return
	var n := _cards.size()
	var room := size.x - 16
	var wide := clampf(room / n - 4, 66, widest)
	var step := minf(wide + 4, (room - wide) / maxf(1, n - 1))
	var left := (size.x - step * (n - 1) - wide) / 2
	for i in n:
		var card := _cards[i]
		var spread := i - (n - 1) / 2.0
		card.size = Vector2(wide, size.y - 22)
		card.picked = i == pick
		card.dragged = i == _drag and _move.y < -TAP
		card.tilt = clampf(spread * 2, -5, 5)
		card.modulate = Color.WHITE if card.face.playable else Color(0.46, 0.44, 0.52)
		card.z_index = 1 if i == pick else 0
		if card.dragged:
			continue
		card.armed = false
		card.home = Vector2(left + step * i, -6 if i == pick else 14 + minf(9, spread * spread * 1.5))
		card.big = 1.1 if i == pick else 1.0
		if pick >= 0 and i != pick: # the others make room
			card.home.x += signf(i - pick) * 9.0 / absf(i - pick)
			card.home.y += 5


## The middle of a card's top edge on the screen, or INF if it isn't held.
func spot(id: String) -> Vector2:
	for card in _cards:
		if card.id == id:
			return card.global_position + Vector2(card.size.x / 2, 0) * scale
	return Vector2.INF


## The outline of a card on the screen, tilted as it is. Empty if it isn't held.
func outline(id: String) -> PackedVector2Array:
	var at := _cards.rfind_custom(func(c: Card) -> bool: return c.id == id)
	return _cards[at].outline() if at >= 0 else PackedVector2Array()


## The same for every card that can be played.
func outlines() -> Array:
	return _cards.filter(func(c: Card) -> bool: return c.face.playable).map(func(c: Card) -> PackedVector2Array: return c.outline())


## The multiplier stepped up, so every number jumps.
func jump() -> void:
	for i in _cards.size():
		_cards[i].jump(i * 0.045)


## Which cards would kill something, for Card.burn.
func set_burns(burns: Array) -> void:
	for i in _cards.size():
		_cards[i].burn = burns[i] if i < burns.size() else 0


## Where each card starts and ends, and how high it burns, for the fire behind them.
func spans() -> Array:
	return _cards.filter(func(c: Card) -> bool: return not c.dragged).map(func(c: Card) -> Vector3: return Vector3(c.position.x, c.position.x + c.size.x, c.heat))


func _at(point: Vector2) -> int:
	for i in range(_cards.size() - 1, -1, -1):
		if Rect2(_cards[i].home, _cards[i].size).grow(3).has_point(point):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		_finger = event.position
		if event.pressed:
			var i := _at(event.position)
			if i < 0:
				return
			if enabled:
				_press(i, event.position)
			else: # it is picked up as soon as there is time for it
				_wish = _cards[i].id
				_wished = Time.get_ticks_msec()
		elif _drag >= 0:
			var i := _drag
			_drag = -1
			_cards[i].dragged = false
			if enabled and (_move.y < -PLAY_AT or (_again and _move.length() < TAP)):
				played.emit(i)
			else:
				settle()
	elif event is InputEventMouseMotion:
		_finger = event.position
		if _drag >= 0:
			_pull(event.position, event.global_position.x)


func _press(i: int, at: Vector2) -> void:
	_again = i == pick
	picked.emit(i)
	if pick == i:
		_drag = i
		_from = at
		_move = Vector2.ZERO


## The card touched a moment ago, now that it can be picked.
func _grant() -> void:
	var i := _cards.find_custom(func(c: Card) -> bool: return c.id == _wish)
	if _wish and i >= 0 and Time.get_ticks_msec() - _wished < 1500:
		_press(i, _cards[i].home + _cards[i].size / 2)
		if not _held:
			_drag = -1
	_wish = ""


func _pull(to: Vector2, across: float) -> void:
	_move = to - _from
	if _move.y >= -TAP:
		return
	var card := _cards[_drag]
	card.dragged = true
	card.home = to - Vector2(card.size.x / 2, card.size.y * 0.75)
	card.big = 1.16
	if card.armed != (_move.y < -PLAY_AT):
		card.armed = not card.armed
		Sounds.note("tick", 7 if card.armed else 0, 0.6)
		Sounds.feel("tap")
	aimed.emit(across if card.armed else INF)


## The card being held high enough to play, or null.
func armed() -> Card:
	return _cards[_drag] if _drag >= 0 and _drag < _cards.size() and _cards[_drag].armed else null
