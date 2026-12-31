class_name Threat
extends Part
## One creature in the room: its next attack above it, and below it what it takes to break
## that attack, its name and its health.

const SHADER := preload("res://shaders/creature.gdshader")
const CANVAS := Rect2(-140, -128, 280, 390) ## the drawing, measured from the creature's face

## These have a drawing for the moment they strike and one for the moment they are struck.
const POSED := ["crawler", "screamer", "stalker", "bloom", "hatchling", "runner", "stowaway", "sleeper", "sentinel"]

signal tapped

const RIM := {"shell": Color("4ab8f0"), "aimed": Look.GOLD, "dark": Look.INK}

const LIFT := {"crawler": 34.0} ## faces that sit low in the drawing

var id := ""
var body := Control.new()
var _tag := PackedVector2Array() # the outline of its next attack
var tag := Control.new() ## its labels, kept apart so that no other creature covers them
var brood := false ## one of the eggs in a nest: smaller, with fewer labels
var floor_ := 0.0 ## how far the room goes on below this control
var zoom := 1.0 ## how far the view has jumped in
var zoom_at := Vector2.ZERO ## and the place on the screen it jumped at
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
var _loom := 0.0 # how close panic has brought it
var _lean := 0.0 # one that charges leans in further
var _grow := 0.0 # how far it is lunging
var _push := Vector2.ZERO
var _to := Rect2()
var _act := "" # the pose it strikes for a moment: hit or hurt
var _acting: Tween
var _leaving := false
var _ghost := 0.0 # the health it has just lost, for a moment
var _hold := 0.0
var _bar := Control.new()
var _pose := [] # what the body last drew


func _init(threat: String, index: int) -> void:
	id = threat
	_pace = [1.0, 1.15, 0.9][index % 3]
	_skin.shader = SHADER
	if Look.still:
		_skin.set_shader_parameter("sway", 0.0)
	body.material = _skin
	body.draw.connect(_draw_body)
	tag.draw.connect(_draw_labels)
	_bar.draw.connect(_draw_charge)
	for sheet: Control in [body, tag, _bar]:
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(body)
	tag.add_child(_bar)


## Its place in the room. It walks there unless it has only just turned up.
func lay(place: Rect2, below: float) -> void:
	if place != _to or floor_ != below:
		_to = place
		floor_ = below
		if size.x < 1 or Look.still:
			_settle(place)


func _settle(place: Rect2) -> void:
	position = place.position
	size = place.size
	tag.size = size
	tag.position = position
	tag.queue_redraw()
	_bar.queue_redraw()


func show_state(t: Dictionary, after: Dictionary, aimed: bool, times: int) -> void:
	if _t and (t.phase != _t.phase or (t.hp > 0) != alive()):
		_pose = [] # another picture
	if _t and t.hp < _t.hp:
		_ghost = maxf(_ghost, _t.hp)
		_hold = 0.28
	_t = t
	_after = after
	_aimed = aimed and t.hp > 0
	_move = Rules.move(t)
	_marks = [] if t.stunned else Words.marks(_move, times)
	_frozen = false
	_skin.set_shader_parameter("struck", false)
	_skin.set_shader_parameter("rim", RIM.shell if t.shell > 0 else RIM.aimed if aimed else RIM.dark)
	_skin.set_shader_parameter("stunned", t.stunned)
	body.visible = alive() or _leaving or (brood and id == "egg") # a broken egg leaves its shell
	_bar.queue_redraw()
	tag.queue_redraw()


func alive() -> bool:
	return not _t.is_empty() and _t.hp > 0


func picture() -> Texture2D:
	if id == "egg" and brood and not alive():
		return Look.picture("egg-empty")
	if id == "egg" and _t.get("holds"):
		return Look.picture("egg-" + _t.holds)
	if _act and id in POSED:
		return Look.picture(id + "-" + _act)
	return Look.picture(id + "2" if _t.get("phase", 1) == 2 else id)


## Everything stops for a moment on a big hit, and it turns black against the light.
func freeze() -> void:
	_frozen = true
	_skin.set_shader_parameter("struck", true)


## The outline of the tag with its next attack, on the screen.
func tag_shape() -> PackedVector2Array:
	return tag.get_global_transform() * _tag


## The middle of the creature on the screen.
func heart() -> Vector2:
	return global_position + size * Vector2(0.5, 0.48)


## It comes at you. power is how much bigger it gets.
func lunge(power: float, time: float) -> void:
	_strike("hit", time * 0.18, time * 0.5)
	if Look.still:
		return
	get_parent().move_child(self, -1)
	var t := create_tween()
	t.tween_property(self, "_grow", -0.12, time * 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_grow", power, time * 0.16).set_ease(Tween.EASE_IN)
	t.tween_property(self, "_grow", 0.0, time * 0.64).set_ease(Tween.EASE_OUT)


## Knocked back. power runs from 0 to 1.
func flinch(power := 0.3) -> void:
	_strike("hurt", 0.0, 0.2 + 0.16 * power)
	if Look.still:
		return
	var t := create_tween().set_parallel()
	t.tween_property(self, "_grow", -0.08 - 0.22 * power, 0.05)
	t.tween_property(self, "_push", Vector2(randf_range(-22, 22), -10) * (0.5 + power), 0.05)
	t.chain().tween_property(self, "_grow", 0.0, 0.2 + 0.2 * power).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_push", Vector2.ZERO, 0.2 + 0.2 * power).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Holds another pose from a moment on, and for so long.
func _strike(pose: String, from: float, seconds: float) -> void:
	if _acting:
		_acting.kill()
	var hold := func(what: String) -> void:
		_act = what
		_pose = []
	hold.call(pose if from == 0 else "")
	_acting = create_tween()
	if from:
		_acting.tween_interval(from)
		_acting.tween_callback(hold.bind(pose))
	_acting.tween_interval(seconds)
	_acting.tween_callback(hold.bind(""))


## The Runner gets away, out through the side of the room.
func leave() -> void:
	if Look.still:
		return
	_leaving = true
	var t := create_tween()
	t.tween_property(self, "_push:x", -14.0, 0.1)
	t.tween_property(self, "_push:x", 500.0, 0.32).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_leaving = false
		body.hide())


## Comes out of the dark as the crew walk in.
func arrive(delay: float) -> void:
	if Look.still:
		return
	_grow = -0.55
	body.modulate = Color(0, 0, 0)
	tag.hide()
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(self, "_grow", 0.1, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(body, "modulate", Color.WHITE, 0.24)
	t.tween_property(self, "_grow", 0.0, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_callback(func() -> void:
		tag.show()
		# Not `Sounds.play`: tests/rules.gd loads this script before the autoloads exist.
		get_node("/root/Sounds").play("stamp", 0.8)
		Motion.pop(tag))


func flare() -> void:
	body.modulate = Color(3, 3, 3)
	body.create_tween().tween_property(body, "modulate", Color.WHITE, 0.5)


## alarm is how red the room is, and loom how close panic has brought them, both from 0 to 1.
func set_mood(alarm: float, loom: float) -> void:
	_alarm = alarm
	_loom = loom


## Where the drawing goes, in this control. Bodies overlap: they crowd each other.
func figure() -> Rect2:
	var k := minf(size.x / 136, (size.y + floor_) / 285) * (0.86 if id in Page.SMALL else 1.0)
	if id in Page.BIG:
		k = minf(k, size.x / 190)
	if brood:
		k = minf(size.x / 128, size.y / (215 if id == "egg" else 260))
	k *= (1 + _loom * 0.2 + _lean) * (1 + _grow)
	var face := Vector2(size.x / 2, size.y * (0.56 if id in Page.SMALL else 0.47) - k * LIFT.get(id, 0.0)) + _push + Vector2(0, size.y * 0.14 * _grow)
	var from := zoom_at - global_position
	return Rect2(from + (face + CANVAS.position * k - from) * zoom, CANVAS.size * k * zoom)


func _process(delta: float) -> void:
	if not _frozen and not Look.still:
		_time += delta * (1 + _alarm)
	_skin.set_shader_parameter("clock", _time * _pace)
	if position != _to.position or size != _to.size:
		var k := 1 - exp(-delta * 9)
		var gap := position.distance_to(_to.position) + size.distance_to(_to.size)
		_settle(_to if gap < 1 else Rect2(position.lerp(_to.position, k), size.lerp(_to.size, k)))
	if _ghost > _t.get("hp", 0):
		_hold -= delta
		if _hold < 0:
			_ghost = move_toward(_ghost, _t.hp, delta * maxf(30, (_ghost - _t.hp) * 6))
		tag.queue_redraw()
	_lean = move_toward(_lean, 0.1 if _charging() else 0.0, delta * 0.3)
	var hatching: bool = id == "egg" and alive() and _move.get("hatch", false)
	var shudder := Vector2(1.6, 0) if (_charging() or hatching) and not Look.still and Look.blink(120, 60) else Vector2.ZERO
	var pose := [_grow, _push, size, floor_, snappedf(_loom, 0.004), _lean, shudder, zoom]
	if pose != _pose:
		_pose = pose
		body.position = shudder
		body.queue_redraw()
	refresh([_charging() and not Look.still and Look.blink(700, 350)], _bar)


func _draw_body() -> void:
	body.draw_texture_rect(picture(), figure(), false)


func _draw_labels() -> void:
	if not alive():
		return
	if brood and id == "egg":
		_draw_egg()
		return
	_draw_attack()
	_draw_health()


## An egg in a nest: how many turns until it hatches, and its health.
func _draw_egg() -> void:
	var left: int = Rules.moves(_t).size() - _t.step
	var soon: bool = _move.hatch
	var at := Vector2(size.x / 2 - minf(38, size.x * 0.3), size.y * 0.24)
	tag.draw_circle(at, 14, Look.INK, true, -1, true)
	tag.draw_circle(at, 11.4, Look.HOT if soon else Look.TEXT, true, -1, true)
	Look.text(tag, at, str(left), 20, Look.TEXT if soon else Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	var words := "%d to %d" % [_t.hp, _after.hp] if _after.hp < _t.hp else str(_t.hp)
	var w := maxf(44, Look.measure(words, 17, true) + 16)
	var plate := Rect2((size.x - w) / 2, size.y - 14, w, 20)
	Look.draw_shape(tag, Look.slab(plate, 0, 1, 3), Look.INK, Look.GOLD if _aimed else Look.INK, 3)
	Look.meter(tag, plate.grow(-2.5), [[_ghost / _t.max, Look.TEXT], [float(_t.hp) / _t.max, Look.RED]], Color("4a1420"), Look.NONE, 3)
	Look.inked(tag, plate.get_center(), words, 17, Look.TEXT, 5)


## The tag over its head: the attack's name, and what it does.
func _draw_attack() -> void:
	if brood and _marks and not _t.stunned: # two rows share the room, so only what it does
		_draw_marks()
		return
	var title: String = "Stunned" if _t.stunned else _move.name
	var wide := -7.0
	for m: Array in _marks:
		wide += 21 + (2 + Look.measure(m[1], 25) if m[1] else 0.0) + 7
	var full := maxf(wide, Look.measure("No attack" if _t.stunned else title, 15 if _marks else 20)) + 20
	var k := minf(1, (size.x + 8) / full)
	var plate := Look.cut(Rect2(-full / 2, -21, full, 43), 5)
	_tag = Transform2D(-0.035, Vector2(k, k), 0, Vector2(size.x / 2, 8)) * plate
	tag.draw_set_transform(Vector2(size.x / 2, 8), -0.035, Vector2(k, k))
	Look.draw_shape(tag, plate, Look.GOLD if _t.stunned or _t.charge > 0 or id == "runner" else Look.TEXT, Look.INK, 3.2, 2)
	Look.text(tag, Vector2(0, -11 if _marks or _t.stunned else 1), title, 15 if _marks or _t.stunned else 20, Look.INK)
	if _t.stunned:
		Look.text(tag, Vector2(0, 8), "No attack", 20, Look.INK)
	var x := -wide / 2
	for m: Array in _marks:
		tag.draw_texture_rect(Look.picture("mark-" + m[0]), Rect2(x, -2, 21, 21), false)
		x += 21
		if m[1]:
			x += 2 + Look.text(tag, Vector2(x + 2, 8), m[1], 25, Look.INK, HORIZONTAL_ALIGNMENT_LEFT)
		x += 7
	tag.draw_set_transform(Vector2.ZERO)


func _draw_marks() -> void:
	var wide := -5.0
	for m: Array in _marks:
		wide += 19 + (2 + Look.measure(m[1], 21) if m[1] else 0.0) + 5
	var plate := Look.cut(Rect2(-wide / 2 - 8, -13, wide + 16, 26), 4)
	_tag = Transform2D(-0.035, Vector2(size.x / 2, minf(22, size.y * 0.17))) * plate
	tag.draw_set_transform(Vector2(size.x / 2, minf(22, size.y * 0.17)), -0.035)
	Look.draw_shape(tag, plate, Look.TEXT, Look.INK, 2.8, 2)
	var x := -wide / 2
	for m: Array in _marks:
		tag.draw_texture_rect(Look.picture("mark-" + m[0]), Rect2(x, -9, 19, 19), false)
		x += 19
		if m[1]:
			x += 2 + Look.text(tag, Vector2(x + 2, 1), m[1], 21, Look.INK, HORIZONTAL_ALIGNMENT_LEFT)
		x += 5
	tag.draw_set_transform(Vector2.ZERO)


func _draw_health() -> void:
	var hp := "%d to %d" % [_t.hp, _after.hp] if _after.hp < _t.hp else str(_t.hp)
	var words := "%s %s" % [Data.THREATS[id].name, hp]
	var w := minf(size.x - 14, 170)
	if brood or Look.measure(words, 18, true) > w - 10:
		words = hp # no room for the name as well
	var plate := Rect2((size.x - w) / 2 - minf(4, size.y * 0.01), size.y - (25 if _short() else 40) - (10 if brood and size.y > 100 else 0), w, 20 if _short() else 27)
	Look.draw_shape(tag, Look.slab(plate, 0, 1), Look.INK, Look.GOLD if _aimed else Look.INK, 4)
	var inside := plate.grow(-2.5)
	var most := float(_t.max)
	Look.meter(tag, inside, [[_ghost / most, Look.TEXT], [_t.hp / most, Look.WARN], [_after.hp / most, Look.RED]], Color("4a1420"), Look.NONE)
	if Data.THREATS[id].second and _t.phase == 1: # where it changes form
		tag.draw_rect(Rect2(inside.get_center().x - 2, plate.position.y - 3, 4, plate.size.y + 6), Look.GOLD)
	Look.inked(tag, plate.get_center(), words, 18, Look.TEXT, 5)
	if _t.shell:
		var shell := str(_t.shell)
		var tile := Rect2(plate.position.x + 2, plate.position.y - ((48 if _short() else 62) if _charging() else 27), 30 + Look.measure(shell, 20, true), 24)
		Look.draw_shape(tag, Look.cut(tile), Look.AIR_LIGHT, Look.INK, 2.4)
		tag.draw_texture_rect(Look.picture("mark-shell"), Rect2(tile.position + Vector2(4, 3), Vector2(18, 18)), false, Color(0.3, 0.3, 0.3))
		Look.text(tag, tile.position + Vector2(24, 12), shell, 20, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0, true)


## Too little height for labels of the usual size.
func _short() -> bool:
	return size.y < 170


func _charging() -> bool:
	return alive() and _t.charge > 0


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
	var words := "Kills it" if _after.hp <= 0 else "Breaks it" if left == 0 else "%d to %d" % [_t.charge, left] if left < _t.charge else "%d to break" % left
	Look.inked(_bar, box.get_center(), words, 17 if _short() else 19, Look.GOLD, 5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and alive():
		tapped.emit()
