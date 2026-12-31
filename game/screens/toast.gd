extends Control
## A strip over any screen: something earned, or a record beaten.

var place := Callable() ## gives the y of the strip's bottom edge, or 0 for the top of the screen
var _above := 0.0
var _queue: Array = []
var _now := {}


func fit(safe: Rect2) -> void:
	_above = safe.position.y
	offset_left = safe.position.x
	offset_right = safe.end.x - get_parent_area_size().x
	if visible: # the screen changed while it was showing
		await get_tree().process_frame
		_place()


func _place() -> void:
	size.y = 62
	var bottom: float = place.call()
	position.y = bottom - size.y if bottom else _above


func add(icon: String, title: String, words: String) -> void:
	_queue.append({"icon": icon, "title": title, "words": words})
	if _queue.size() > 1:
		return
	while _queue:
		_now = _queue[0]
		_place()
		show()
		queue_redraw()
		Sounds.play("unlock")
		Sounds.feel("gain")
		offset_transform_enabled = true
		var out := Vector2(-get_parent_area_size().x * 1.2, 0)
		if not Look.still:
			offset_transform_position = out
			create_tween().tween_property(self, "offset_transform_position", Vector2.ZERO, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		await get_tree().create_timer(2.5, true, false, true).timeout
		if not Look.still:
			var t := create_tween()
			t.tween_property(self, "offset_transform_position", -out, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			await t.finished
		hide()
		_queue.pop_front()


func _draw() -> void:
	if _now.is_empty():
		return
	Look.draw_shape(self, PackedVector2Array([Vector2(-Look.BLEED * 2, 0), Vector2(size.x + Look.BLEED, 0), Vector2(size.x + Look.BLEED, size.y - 7), Vector2(-Look.BLEED * 2, size.y - 1)]), Look.INK, Look.GOLD, 4)
	var x := 16.0
	if _now.icon:
		draw_texture_rect(Look.prize_picture(_now.icon), Look.fitted(Look.prize_picture(_now.icon), Rect2(10, 10, 48, 38.4)), false)
		x = 66
	Look.text(self, Vector2(x, 19), _now.title, 26, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(self, Vector2(x, 42), _now.words, 19, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
