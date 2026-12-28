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
		Sounds.buzz(80, 0.5)
		scale.y = 1.0 if Look.still else 0.0
		create_tween().tween_property(self, "scale:y", 1.0, 0.22)
		await get_tree().create_timer(2.6).timeout
		hide()
		_queue.pop_front()


func _draw() -> void:
	if _now.is_empty():
		return
	draw_rect(Rect2(-Look.BLEED, 0, size.x + Look.BLEED * 2, size.y), Look.PANEL)
	draw_rect(Rect2(-Look.BLEED, size.y - 4, size.x + Look.BLEED * 2, 4), Look.GOLD)
	var x := 16.0
	if _now.icon:
		draw_texture_rect(Look.card_picture(_now.icon), Rect2(12, 13, 40, 32), false)
		x = 62
	Look.text(self, Vector2(x, 20), _now.title, 26, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(self, Vector2(x, 43), _now.words, 19, Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
