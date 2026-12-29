extends Control
## The cards you hold. Touch one to preview it, then swipe it up or tap it again to play it.

signal picked(index: int)
signal aimed(x: float) ## a damage card is being dragged above the hand, at this screen x
signal played(index: int)

const PLAY_AT := 60.0 ## how far up a swipe has to go
const TAP := 14.0

var enabled := true
var pick := -1
var widest := 82.0 ## the most a card may take
var _cards: Array[Card] = []
var _drag := -1
var _again := false
var _from := Vector2.ZERO
var _move := Vector2.ZERO


func _ready() -> void:
	resized.connect(func() -> void:
		_drag = -1 # the screen changed under the thumb
		settle())


## Keeps the cards that are still held, deals new ones in, and throws played ones away.
func show_cards(ids: Array, faces: Array, thrown_to := Vector2.INF) -> void:
	var old := _cards.duplicate()
	_cards.clear()
	for i in ids.size():
		var found := old.find_custom(func(c: Card) -> bool: return c.id == ids[i])
		var card: Card
		if found >= 0:
			card = old.pop_at(found)
		else:
			card = Card.new(ids[i])
			card.position = Vector2(size.x + 20, 40)
			card.rotation = 0.3
			add_child(card)
		move_child(card, i)
		_cards.append(card)
		card.face = faces[i]
	for card: Card in old:
		if card.glide:
			card.glide.kill()
		var t := card.create_tween().set_parallel()
		if thrown_to == Vector2.INF:
			t.tween_property(card, "position", Vector2(-90, 60), 0.2)
		else:
			card.z_index = 2
			t.tween_property(card, "global_position", thrown_to - card.size / 2, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_property(card, "scale", Vector2(0.35, 0.35), 0.16)
			t.tween_property(card, "modulate:a", 0.0, 0.16)
		t.chain().tween_callback(card.queue_free)
	settle()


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
		card.modulate = Color.WHITE if card.face.playable else Color(0.42, 0.42, 0.42)
		card.z_index = 1 if i == pick else 0
		if card.dragged:
			continue
		if card.glide:
			card.glide.kill()
		var t := card.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		card.glide = t
		t.tween_property(card, "position", Vector2(left + step * i, -2 if i == pick else 14 + minf(9, spread * spread * 1.5)), 0.18)
		t.tween_property(card, "scale", Vector2(1.05, 1.05) if i == pick else Vector2.ONE, 0.18)


## The middle of a card's top edge on the screen, or INF if it isn't held.
func spot(id: String) -> Vector2:
	for card in _cards:
		if card.id == id:
			return card.global_position + Vector2(card.size.x / 2, 0) * scale
	return Vector2.INF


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
		if Rect2(_cards[i].position, _cards[i].size).grow(3).has_point(point):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var i := _at(event.position)
			if enabled and i >= 0:
				_again = i == pick
				picked.emit(i)
				if pick == i:
					_drag = i
					_from = event.position
					_move = Vector2.ZERO
		elif _drag >= 0:
			var i := _drag
			_drag = -1
			_cards[i].dragged = false
			if enabled and (_move.y < -PLAY_AT or (_again and _move.length() < TAP)):
				played.emit(i)
			else:
				settle()
	elif event is InputEventMouseMotion and _drag >= 0:
		_move = event.position - _from
		if _move.y < -TAP:
			var card := _cards[_drag]
			if card.glide:
				card.glide.kill()
			card.dragged = true
			card.scale = Vector2.ONE
			card.position = event.position - Vector2(card.size.x / 2, card.size.y * 0.75)
			card.rotation = clampf(event.velocity.x * 0.0002, -0.25, 0.25)
			if _move.y < -PLAY_AT:
				aimed.emit(event.global_position.x)
