class_name Threat
extends Part
## One creature in its panel: its next attack above it, and below it what it takes to break
## that attack, its name and its health.

const SHADER := preload("res://shaders/creature.gdshader")
const CANVAS := Rect2(-140, -128, 280, 390) ## the drawing, measured from the creature's face

signal tapped

var bare := false ## on the first screen: without labels
var id := ""
var setting := "corridor"
var hazard := ""
var page := Rect2() ## the whole strip of panels, in this one's place, so one room shows through them all
var body := Control.new()
var _back := Control.new()
var _index := 0
var _panel := PackedVector2Array()
var _t := {}
var _after := {} # this threat once the picked card is played
var _aimed := false
var _move := {}
var _marks: Array = []
var _time := randf() * 9
var _pace := 1.0
var _skin := ShaderMaterial.new()
var _frozen := false
var _alarm := 0.0
var _reach := 1.0
var _grow := 0.0 # how far it is lunging out of its panel
var _push := Vector2.ZERO
var _leaving := false
var _bar := layer(_draw_charge)
var _pose := [] # what the body last drew
var _scene := [] # what the background last drew


func _init(threat: String, index: int) -> void:
	id = threat
	_index = index
	_pace = [1.0, 1.15, 0.9][index % 3]
	_skin.shader = SHADER
	if Look.still:
		_skin.set_shader_parameter("sway", 0.0)
	_back.draw.connect(_draw_back)
	body.material = _skin
	body.draw.connect(_draw_body)
	for sheet: Control in [_back, body]:
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
		sheet.show_behind_parent = true
		add_child(sheet)


## Puts it in a panel, given in the parent's measure.
func lay(panel: PackedVector2Array, whole: Rect2) -> void:
	var box := Rect2(panel[0], Vector2.ZERO)
	for p in panel:
		box = box.expand(p)
	position = box.position
	size = box.size
	page = Rect2(whole.position - box.position, whole.size)
	_panel = Transform2D(0, -box.position) * panel
	_pose = []
	_scene = []
	queue_redraw()


func show_state(t: Dictionary, after: Dictionary, aimed: bool, times: int) -> void:
	if _t and t.phase != _t.phase:
		_pose = [] # another picture
	_t = t
	_after = after
	_aimed = aimed
	_move = Rules.move(t)
	_marks = [] if t.stunned else Words.marks(_move, times)
	_frozen = false
	_skin.set_shader_parameter("white", false)
	_skin.set_shader_parameter("shell", t.shell > 0 and t.hp > 0)
	_skin.set_shader_parameter("stunned", t.stunned)
	body.visible = alive() or _leaving
	_bar.queue_redraw()
	queue_redraw()


func alive() -> bool:
	return not _t.is_empty() and _t.hp > 0


func picture() -> Texture2D:
	return Look.picture(id + "2" if _t.get("phase", 1) == 2 else id)


## Everything stops for a moment on a killing blow.
func freeze() -> void:
	_frozen = true
	_skin.set_shader_parameter("white", true)


## The middle of the creature on the screen.
func heart() -> Vector2:
	return global_position + size * Vector2(0.5, 0.48)


func lunge(power: float, time: float) -> void:
	if Look.still:
		return
	var t := create_tween()
	t.tween_property(self, "_grow", power, time * 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_grow", 0.0, time * 0.65)


func flinch() -> void:
	if Look.still:
		return
	var t := create_tween()
	for d: Vector2 in [Vector2(9, -7), Vector2(-6, 0), Vector2.ZERO]:
		t.tween_property(self, "_push", d, 0.087)


## The Runner gets away, out through the side of its panel.
func leave() -> void:
	if Look.still:
		return
	_leaving = true
	var t := create_tween()
	t.tween_property(self, "_push:x", -14.0, 0.1)
	t.tween_property(self, "_push:x", size.x * 1.6, 0.32).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_leaving = false
		body.hide())


func flare() -> void:
	body.modulate = Color(3, 3, 3)
	body.create_tween().tween_property(body, "modulate", Color.WHITE, 0.5)


## alarm is how red the room is, and reach how far the spikes at the edges leave clear.
func set_mood(alarm: float, reach: float) -> void:
	_alarm = snappedf(alarm, 0.05)
	_reach = snappedf(reach, 0.02)


## Where the drawing goes, in this control.
func figure() -> Rect2:
	var k := minf(size.x / 140, size.y / 285) * (0.86 if id in Page.SMALL else 1.0) * (1 + _grow)
	if id in Page.BIG:
		k = minf(k, size.x / 210)
	var face := Vector2(size.x / 2, size.y * (0.5 if id in Page.SMALL else 0.38 if _charging() else 0.44)) + _push + Vector2(0, size.y * 0.1 * _grow)
	return Rect2(face + CANVAS.position * k, CANVAS.size * k)


func _process(delta: float) -> void:
	if not _frozen and not Look.still:
		_time += delta * (1 + _alarm)
	_skin.set_shader_parameter("clock", _time * _pace)
	z_index = 1 if _grow > 0.05 else 0
	var pose := [_grow, _push, size, _charging()]
	if pose != _pose:
		_pose = pose
		body.queue_redraw()
	var scene := [_alarm, _reach, size, setting, hazard, alive()]
	if scene != _scene:
		_scene = scene
		_back.queue_redraw()
	refresh([_charging() and not Look.still and Look.blink(700, 350)], _bar)


func _draw_back() -> void:
	if _panel.is_empty():
		return
	var shades: Array = Page.COLOURS.get(id, Page.COLOURS.stalker)
	var halfway: Color = shades[1].darkened(0.3)
	var colour: Color = shades[0].lerp(halfway, _alarm * 2) if _alarm < 0.5 else halfway.lerp(shades[1], _alarm * 2 - 1)
	if _index % 2:
		colour = colour.darkened(0.12)
	_back.draw_colored_polygon(_panel, colour if alive() or bare else colour.darkened(0.55))
	# The room is one picture behind every panel, as big as it takes to fill the page.
	var k := maxf(page.size.x / 600, page.size.y / 340)
	var room := Rect2(page.get_center() - Vector2(300, 170) * k, Vector2(600, 340) * k)
	for name_: String in [setting, hazard]:
		if name_:
			Page.through(_back, _panel, Look.picture("scene-" + name_), room)
	for spike in Page.spikes(_panel, Rect2(Vector2.ZERO, size), _reach, _index):
		_back.draw_colored_polygon(spike, Look.INK)


func _draw_body() -> void:
	if _panel.is_empty():
		return
	var panel := _panel
	if _grow > 0.05: # it comes out over the edges, but never past the bottom
		panel = PackedVector2Array([Vector2(-60, -60), Vector2(size.x + 60, -60), Vector2(size.x + 60, size.y), Vector2(-60, size.y)])
	Page.through(body, panel, picture(), figure())


func _draw() -> void:
	if _panel.is_empty():
		return
	Look.draw_shape(self, _panel, Look.NONE, Look.INK, 6)
	if not alive() or bare:
		return
	if _aimed:
		Look.draw_shape(self, _panel, Look.NONE, Look.GOLD, 2.6)
	_draw_attack()
	_draw_health()


## The tag over the panel's top edge: the attack's name, and what it does.
func _draw_attack() -> void:
	var title: String = "Stunned" if _t.stunned else _move.name
	var wide := -7.0
	for m: Array in _marks:
		wide += 21 + (2 + Look.measure(m[1], 25) if m[1] else 0.0) + 7
	var full := maxf(wide, Look.measure("No attack" if _t.stunned else title, 15 if _marks else 20)) + 20
	var k := minf(1, (size.x + 8) / full)
	draw_set_transform(Vector2(size.x / 2, 8), -0.035, Vector2(k, k))
	Look.draw_shape(self, Look.cut(Rect2(-full / 2, -21, full, 43), 5), Look.GOLD if _t.stunned or _t.charge > 0 or id == "runner" else Look.TEXT, Look.INK, 3.2, 2)
	Look.text(self, Vector2(0, -11 if _marks or _t.stunned else 1), title, 15 if _marks or _t.stunned else 20, Look.INK)
	if _t.stunned:
		Look.text(self, Vector2(0, 8), "No attack", 20, Look.INK)
	var x := -wide / 2
	for m: Array in _marks:
		draw_texture_rect(Look.picture("mark-" + m[0]), Rect2(x, -2, 21, 21), false)
		x += 21
		if m[1]:
			x += 2 + Look.text(self, Vector2(x + 2, 8), m[1], 25, Look.INK, HORIZONTAL_ALIGNMENT_LEFT)
		x += 7
	draw_set_transform(Vector2.ZERO)


func _draw_health() -> void:
	var hp := "%d → %d" % [_t.hp, _after.hp] if _after.hp < _t.hp else str(_t.hp)
	var tag := "%s %s" % [Data.THREATS[id].name, hp]
	var w := minf(size.x - 14, 170)
	if Look.measure(tag, 18, true) > w - 10:
		tag = hp # no room for the name as well
	var plate := Rect2((size.x - w) / 2 - minf(4, size.y * 0.01), size.y - (25 if _short() else 40), w, 20 if _short() else 27)
	Look.draw_shape(self, Look.cut(plate), Look.INK, Look.GOLD if _aimed else Look.INK, 2.4)
	var inside := plate.grow(-3)
	for part: Array in [[_t.hp, Look.WARN], [_after.hp, Look.RED]]:
		if part[0] > 0:
			var bar := inside
			bar.size.x *= minf(1, float(part[0]) / _t.max)
			Look.draw_shape(self, Look.cut(bar, 3), part[1])
	if Data.THREATS[id].second and _t.phase == 1: # where it changes form
		draw_rect(Rect2(inside.get_center().x - 2, plate.position.y - 3, 4, plate.size.y + 6), Look.GOLD)
	Look.inked(self, plate.get_center(), tag, 18, Look.TEXT, 5)
	if _t.shell:
		var words := str(_t.shell)
		var tile := Rect2(plate.position.x + 2, plate.position.y - ((48 if _short() else 62) if _charging() else 27), 30 + Look.measure(words, 20, true), 24)
		Look.draw_shape(self, Look.cut(tile), Look.AIR_LIGHT, Look.INK, 2.4)
		draw_texture_rect(Look.picture("mark-shell"), Rect2(tile.position + Vector2(4, 3), Vector2(18, 18)), false, Color(0.3, 0.3, 0.3))
		Look.text(self, tile.position + Vector2(24, 12), words, 20, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0, true)


## Too little height for labels of the usual size.
func _short() -> bool:
	return size.y < 170


func _charging() -> bool:
	return alive() and _t.charge > 0 and not bare


## How much damage still stops the attack. A picked card shows what it would leave.
func _draw_charge() -> void:
	if not _charging():
		return
	var w := minf(size.x - 10, 150)
	var box := Rect2((size.x - w) / 2 - minf(3, size.y * 0.01), size.y - (49 if _short() else 74), w, 22 if _short() else 29)
	var left: int = _after.charge if _after.hp > 0 else 0
	Look.draw_shape(_bar, Look.cut(box), Look.INK, Look.TEXT if Look.blink(700, 350) and not Look.still else Look.GOLD, 3, 2)
	if left:
		var inside := box.grow(-4)
		inside.size.x *= minf(1, float(left) / _move.charge)
		Look.draw_shape(_bar, Look.cut(inside, 3), Look.BROWN)
	var words := "Kills it" if _after.hp <= 0 else "Breaks it" if left == 0 else "%d → %d" % [_t.charge, left] if left < _t.charge else "%d to break" % left
	Look.inked(_bar, box.get_center(), words, 17 if _short() else 19, Look.GOLD, 5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and alive():
		tapped.emit()
