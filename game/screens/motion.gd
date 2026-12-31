class_name Motion
## How things move on every screen: they rise in, land hard, and spring under a thumb.
## Everything here only changes how a control is drawn, never where a container puts it, so it
## is safe on anything. For people who want less movement things simply appear.


static func _ready_for(c: Control) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var old: Tween = c.get_meta("motion") if c.has_meta("motion") else null
	if old:
		old.kill()


static func _tween(c: Control) -> Tween:
	_ready_for(c)
	var t := c.create_tween()
	c.set_meta("motion", t)
	return t


## Comes up into its place, after a delay.
static func rise(c: Control, delay := 0.0, far := 34.0) -> void:
	if Look.still:
		return
	var t := _tween(c)
	c.offset_transform_position = Vector2(0, far)
	var solid := c.modulate.a
	c.modulate.a = 0.0
	if delay:
		t.tween_interval(delay)
	t.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(c, "modulate:a", solid, 0.14)


## Lands from above the page, big and a little crooked. what is called as it hits.
static func slam(c: Control, delay := 0.0, big := 1.7, what := Callable()) -> void:
	if Look.still:
		if what:
			what.call()
		return
	var t := _tween(c)
	c.offset_transform_scale = Vector2.ONE * big
	c.offset_transform_rotation = -0.07
	var solid := c.modulate.a
	c.modulate.a = 0.0
	if delay:
		t.tween_interval(delay)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE * 0.97, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(c, "offset_transform_rotation", 0.0, 0.13).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "modulate:a", solid, 0.08)
	if what:
		t.tween_callback(what)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Grows into place from nothing, one after another.
static func pop(c: Control, delay := 0.0) -> void:
	if Look.still:
		return
	var t := _tween(c)
	c.offset_transform_scale = Vector2(0.01, 0.01)
	if delay:
		t.tween_interval(delay)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## A quick jump in size, for something that has just changed.
static func bump(c: Control, big := 1.12) -> void:
	if Look.still:
		return
	var t := _tween(c)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE * big, 0.06).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Gives way under a thumb and springs back when it is let go.
static func press(c: Control, down: bool) -> void:
	if Look.still:
		return
	var t := _tween(c)
	if down:
		t.tween_property(c, "offset_transform_scale", Vector2(0.96, 0.92), 0.05).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(c, "offset_transform_scale", Vector2(1.03, 1.05), 0.07).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(c, "offset_transform_position", Vector2.ZERO, 0.05)
	t.parallel().tween_property(c, "offset_transform_rotation", 0.0, 0.05)


## No: a short shake from side to side.
static func refuse(c: Control) -> void:
	if Look.still:
		return
	var t := _tween(c)
	for x: float in [-7, 6, -4, 2, 0]:
		t.tween_property(c, "offset_transform_position", Vector2(x, 0), 0.045)
