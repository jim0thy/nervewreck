extends Control
## The opening, the splash and the title screen, up to the main menu. What the menu says comes from panels.gd.

signal ready_to_play ## the opening is over, or was skipped

## Three pictures and a line for each. They play once, the first time the game is opened.
const SHOTS := [
	["ship", 3.6, "No signal for eleven days."],
	["crew", 3.2, "Three of you go in."],
	["eyes", 3.8, "Something is still aboard."],
]
const SPLASH := 1.9 ## seconds the title has the whole screen, when the game opens
const FEAR := {"ship": 10, "crew": 26, "eyes": 55, "": 18} ## how hard the heart beats in each
const NIGHT := Color("1c3f4a")
const ALARM := Color("a8283a")
const CREAM := Color("fffaf0")

var fear: int:
	get: return FEAR[_shot]
var crew: Array = [] ## who stands in front, as they are in the run
var covered := false ## a panel is open over the menu

var _shot := "" # the picture of the opening now showing, or none once the menu is up
var _t := 0.0 # seconds since this picture came up
var _wait := 0.0 # seconds before the menu comes up
var _beat := 9.0 # seconds since the last heartbeat
var _safe := Rect2(0, 0, 390, 844)
var _line := "" # above the buttons
var _list := VBoxContainer.new()
var _logo := Control.new()


func _ready() -> void:
	_list.add_theme_constant_override("separation", 9)
	_list.minimum_size_changed.connect(_layout)
	add_child(_list)
	_logo.mouse_filter = MOUSE_FILTER_IGNORE
	_logo.draw.connect(func() -> void: _logo.draw_texture_rect(Look.picture("title-logo"), Rect2(-_logo.size / 2, _logo.size), false))
	add_child(_logo)
	resized.connect(_layout)


func fit(safe: Rect2) -> void:
	_safe = safe
	_layout()


## The opening, unless it has been seen: then the splash. The menu follows either.
func start(seen: bool) -> void:
	show()
	_wait = SPLASH
	_enter("" if seen else SHOTS[0][0])


## actions is a list of [label, Callable], the first one being the main button.
func open(line: String, actions: Array) -> void:
	_line = line
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var words := Look.prose(line)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(words)
	var row: HBoxContainer
	for i in actions.size():
		var button := Look.button(actions[i][0], "alt" if i else "go")
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: actions[i][1].call())
		if i == 0:
			_list.add_child(button)
			continue
		if i % 2: # the rest go in pairs
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 9)
			_list.add_child(row)
		button.custom_minimum_size.y = 46
		button.add_theme_font_size_override("font_size", 20)
		row.add_child(button)
	_list.hide() # so that they come up again
	if not visible:
		show()
		_wait = 0
		_enter("")
	_layout()


## Called on every heartbeat.
func beat() -> void:
	_beat = 0


func _enter(shot: String) -> void:
	_shot = shot
	_t = 0
	if shot == "ship":
		Sounds.play("signal", 0.6)
	elif shot == "crew":
		Sounds.play("door")
	elif shot == "eyes":
		Sounds.play("hush", 0.8)
	else:
		Sounds.play("slam3", 0.8)
		Sounds.feel("thud")
	_animate()


func _next() -> void:
	for i in SHOTS.size() - 1:
		if SHOTS[i][0] == _shot:
			_enter(SHOTS[i + 1][0])
			return
	_enter("")
	ready_to_play.emit()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if _shot:
		_enter("")
		ready_to_play.emit()
	elif _t > 0.25: # let the lettering land
		_wait = minf(_wait, _t)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_beat += delta
	for shot: Array in SHOTS:
		if shot[0] == _shot and _t > shot[1]:
			_next()
			break
	_animate()


func _animate() -> void:
	var up := not _shot and not covered and _t >= _wait
	_logo.visible = not _shot
	if up and not _list.visible: # one after another, under the thumb
		for i in _list.get_child_count():
			Motion.rise(_list.get_child(i), (0.3 if _t < _wait + 0.3 else 0.0) + i * 0.05, 46)
	_list.visible = up
	# The lettering lands hard, then the buttons come up under the thumb.
	var land := 1.0 if Look.still else clampf(_t / 0.22, 0, 1)
	var thump := 0.0 if Look.still else 0.025 * exp(-_beat * 7)
	_logo.scale = Vector2.ONE * (lerpf(1.9, 1, land * land) + thump)
	_logo.modulate.a = land
	_place()
	queue_redraw()


# Where things go

func _wide() -> bool:
	return Look.shape(_safe) == Look.WIDE


## How far the menu still is from its place, from 1 at the splash to 0.
func _away() -> float:
	if _shot or not _wait:
		return 0.0
	return 1 - ease(clampf((_t - _wait) / 0.35, 0, 1), 1.0 if Look.still else 0.3)


func _menu_box() -> Rect2:
	var box := _menu_place()
	# Just past the edge, with the heartbeat line that runs along it.
	var past := Vector2(size.x + 80 - box.position.x, 0) if _wide() else Vector2(0, size.y + 60 - box.position.y)
	box.position += past * _away()
	return box


func _menu_place() -> Rect2:
	var tall := _list.get_combined_minimum_size().y
	if _wide(): # beside the picture, where the right thumb is
		return Rect2(_safe.end.x - 24 - 340, _safe.get_center().y - tall / 2 + 10, 340, tall)
	var width := minf(_safe.size.x - 36, 480)
	return Rect2(_safe.get_center().x - width / 2, size.y - maxf(16, size.y - _safe.end.y + 4) - tall, width, tall)


## The part of the screen the picture fills.
func _stage() -> Rect2:
	var menu := _menu_box()
	return Rect2(0, 0, menu.position.x - 46, size.y) if _wide() else Rect2(0, 0, size.x, menu.position.y - 24)


func _layout() -> void:
	_list.size = Vector2(_menu_box().size.x, 0)
	_animate()


func _place() -> void:
	_list.position = _menu_box().position
	var stage := _stage()
	var left := maxf(stage.position.x, _safe.position.x)
	var room := minf(stage.end.x, _safe.end.x) - left
	var width := minf(room - 12, 620)
	_logo.size = Vector2(width, width * 230 / 1006)
	_logo.position = Vector2(left + room / 2, _safe.position.y + 10 + _logo.size.y / 2)


# Drawing

func _draw() -> void:
	match _shot:
		"ship": _draw_ship()
		"crew": _draw_crew()
		"eyes": _draw_eyes()
		_: _draw_title()
	if _shot:
		_draw_caption()


## How far into this picture we are, from 0 to 1. It stays put for people who want less movement.
func _through() -> float:
	if Look.still:
		return 0.5
	for shot: Array in SHOTS:
		if shot[0] == _shot:
			return clampf(_t / shot[1], 0, 1)
	return 1.0


func _draw_ship() -> void:
	var go := _through()
	_cover("title-sky", Rect2(Vector2.ZERO, size), 1.1, Vector2(go * 14, 0))
	var width := minf(size.x * 0.98, size.y * 1.1)
	draw_set_transform(Vector2(size.x * lerpf(0.44, 0.54, go), size.y * lerpf(0.44, 0.42, go)), lerpf(-0.2, -0.16, go))
	draw_texture_rect(Look.picture("title-ship"), Rect2(-width / 2, -width * 0.24, width, width * 0.48), false)
	draw_set_transform(Vector2.ZERO)


func _draw_crew() -> void:
	var go := _through()
	draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	_cover("scene-corridor", Rect2(Vector2.ZERO, size), 1.0 + go * 0.22)
	_draw_people(["Marine", "Medic", "Engineer"], Rect2(Vector2.ZERO, size), minf(size.x * 0.56, size.y * 0.62), go * 9, lerpf(0.12, 0.0, go))


## People side by side along the foot of an area, the middle one in front.
func _draw_people(who: Array, area: Rect2, width: float, stride: float, low := 0.0) -> void:
	var order := range(who.size())
	order.sort_custom(func(a: int, b: int) -> bool: return absf(a - (who.size() - 1) / 2.0) > absf(b - (who.size() - 1) / 2.0))
	for i: int in order:
		var off: float = i - (who.size() - 1) / 2.0
		var middle := off == 0
		var w := width * (1.0 if middle else 0.88)
		var step := 0.0 if Look.still else absf(sin(stride + i * 1.9)) * w * 0.035
		var at := Vector2(area.get_center().x + off * width * 0.6 - w / 2, area.end.y - w * 0.9 + step + low * w)
		draw_texture_rect(Look.face(who[i], 0), Rect2(at, Vector2(w, w * 120 / 128)), false)


## Two eyes open in the dark. The rest of it is only just there.
func _draw_eyes() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.INK)
	var width := minf(size.x * 1.9, size.y * 1.25) * lerpf(0.94, 1.06, _through())
	var frame := Rect2(size.x / 2 - width / 2, size.y * 0.47 - width * 128 / 280, width, width * 390 / 280)
	if _t > 1.9 or Look.still:
		draw_texture_rect(Look.picture("stalker"), frame, false, Color(0.16, 0.18, 0.24, 1.0 if Look.still else clampf(_t - 1.9, 0, 1)))
	var open_ := 1.0 if Look.still else clampf((_t - 0.7) / 0.12, 0, 1) * (1 - _spike(_t - 1.7, 0.1))
	if open_ > 0.02:
		var eyes := frame.position.y + width * 120 / 280 # they open from the middle
		draw_set_transform(Vector2(0, eyes * (1 - open_)), 0, Vector2(1, open_))
		draw_texture_rect(Look.picture("title-eyes"), frame, false)
		draw_set_transform(Vector2.ZERO)


## A blink around a moment, half as long as wide on each side.
func _spike(from_middle: float, wide: float) -> float:
	return maxf(0, 1 - absf(from_middle) / wide)


func _draw_caption() -> void:
	var words: String = SHOTS.filter(func(shot: Array) -> bool: return shot[0] == _shot)[0][2]
	var wait := 1.9 if _shot == "eyes" else 0.5
	if _t > wait or Look.still:
		var in_ := 1.0 if Look.still else ease(clampf((_t - wait) / 0.2, 0, 1), 0.4)
		var big := 25
		var box := Rect2(_safe.position.x + 18 - (1 - in_) * 40, _safe.position.y + 30, Look.measure(words, big, true) + 34, 46)
		Look.draw_shape(self, Look.cut(box, 6), Look.GOLD, Look.INK, 3.6, 4)
		Look.text(self, box.get_center(), words, big, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	# Under the caption, because the crew fill the foot of the screen.
	Look.text(self, _safe.position + Vector2(24, 96), "Tap to skip", 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_title() -> void:
	var stage := _stage()
	var middle := stage.get_center().x
	var pulse := 0.0 if Look.still else exp(-_beat * 5)
	draw_rect(Rect2(Vector2.ZERO, size), ALARM.darkened(0.35 - 0.12 * pulse))
	_cover("scene-corridor", stage, 1.25)
	var ray := maxf(stage.size.x, stage.size.y) * 1.5
	draw_texture_rect(Look.picture("rays"), Rect2(Vector2(middle, stage.size.y * 0.5) - Vector2(ray, ray) / 2, Vector2(ray, ray)), false, Color(1, 1, 1, 0.8))
	# It stands over the crew, and breathes.
	var top := _logo.position.y + _logo.size.y * 0.38
	var room := stage.end.y - top
	var tall := room * 1.24
	var wide := tall * 280 / 390
	var breath := 0.0 if Look.still else sin(_t * 1.6) * 0.008
	var seen := 1.0 if Look.still else clampf((_t - 0.1) / 0.5, 0, 1)
	draw_texture_rect(Look.picture("stalker"), Rect2(middle - wide * (1 - breath) / 2, top - tall * breath, wide * (1 - breath), tall * (1 + breath)), false, Color(seen, seen, seen))
	if crew:
		_draw_people(crew, stage, minf(stage.size.x * 0.4, room * 0.46), _t * 0.6)
	if not Look.still and _t < 0.18:
		draw_rect(Rect2(Vector2.ZERO, size), Color(CREAM, 1 - _t / 0.18))
	_draw_panel(stage)


## The dark panel behind the buttons. Its edge is a heartbeat.
func _draw_panel(stage: Rect2) -> void:
	if _away() == 1:
		return
	var edge := PackedVector2Array()
	var length := size.y if _wide() else size.x
	var at := fmod(_beat * 1.15, 9.0) * length if not Look.still else length * 0.5
	for i in 121:
		var x := length * i / 120
		var d := (x - at) / 13.0
		# A small rise, a sharp spike and a dip, as on a monitor.
		var y := -30 * exp(-d * d * 2.2) + 17 * exp(-(d + 1.1) * (d + 1.1) * 3) + 5 * exp(-(d - 2.6) * (d - 2.6))
		y += lerpf(5, -5, x / length)
		edge.append(Vector2(stage.end.x + 8 + y, size.y - x) if _wide() else Vector2(x, stage.end.y + y))
	var far := size.max(stage.end) + Vector2(60, 60) # past the edge, even while the menu is still coming
	var shape := edge.duplicate()
	shape.append_array([Vector2(far.x, -20), Vector2(far.x, size.y + 20)] if _wide() else [Vector2(size.x + 20, far.y), Vector2(-20, far.y)])
	draw_colored_polygon(shape, Look.INK)
	draw_polyline(edge, Look.INK, 11, true)
	draw_polyline(edge, Look.RED, 5, true)


## Fills an area with a picture, cropping what doesn't fit.
func _cover(id: String, area: Rect2, zoom := 1.0, shift := Vector2.ZERO) -> void:
	var picture := Look.picture(id)
	var full := picture.get_size()
	var part := area.size / maxf(area.size.x / full.x, area.size.y / full.y) / zoom
	draw_texture_rect_region(picture, area, Rect2((full - part) / 2 + shift, part))
