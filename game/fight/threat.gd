class_name Threat
extends Part
## One creature: its body, its next attack, what it takes to break it, its name and its health.

const HEAD := 79.0 ## the space its labels take
const SHADER := preload("res://shaders/creature.gdshader")

signal tapped

var bare := false ## on the first screen: bigger, and without labels
var id := ""
var biggest := 2.0 ## the most screen units a drawn pixel may take
var body := Control.new()
var _t := {}
var _after := {} # this threat once the picked card is played
var _aimed := false
var _move := {}
var _marks: Array = []
var _time := randf()
var _pace := 1.1
var _wide := 112
var _skin := ShaderMaterial.new()
var _frozen := false
var _leaving := false
var _bar := layer(_draw_charge)
var _pose := [] # what the body last drew


func _init(threat: String, index: int) -> void:
	id = threat
	_pace = [1.1, 0.94, 1.24][index % 3]
	size_flags_vertical = SIZE_EXPAND_FILL
	_wide = Look.picture(id + "-cold").get_width() / 4
	_skin.shader = SHADER
	_skin.set_shader_parameter("alarm", Look.picture(id + "-alarm"))
	body.material = _skin
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.show_behind_parent = true
	body.draw.connect(_draw_body)
	add_child(body)


func show_state(t: Dictionary, after: Dictionary, aimed: bool, times: int) -> void:
	_t = t
	_after = after
	_aimed = aimed
	_move = Rules.move(t)
	_marks = [] if t.stunned else Words.marks(_move, times)
	_frozen = false
	_skin.set_shader_parameter("white", false)
	_skin.set_shader_parameter("shell", t.shell > 0 and t.hp > 0)
	body.self_modulate = Color(1.5, 0.75, 0.7) if t.phase == 2 else Color.WHITE
	_skin.set_shader_parameter("stunned", t.stunned)
	body.visible = alive() or _leaving
	_bar.queue_redraw()
	queue_redraw()


func alive() -> bool:
	return not _t.is_empty() and _t.hp > 0


## Everything stops for a moment on a killing blow.
func freeze() -> void:
	_frozen = true
	_skin.set_shader_parameter("white", true)


## The middle of the creature on the screen.
func heart() -> Vector2:
	return global_position + Vector2(size.x / 2, HEAD + (size.y - HEAD) * 0.45)


func lunge(power: float, time: float) -> void:
	if Look.still:
		return
	var t := body.create_tween()
	t.tween_property(body, "scale", Vector2.ONE * (1 + power), time * 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(body, "scale", Vector2.ONE, time * 0.65)


func flinch() -> void:
	if Look.still:
		return
	var home := Vector2(0, HEAD)
	var t := body.create_tween()
	for d: Vector2 in [Vector2(7, -9), Vector2(-5, 0), Vector2.ZERO]:
		t.tween_property(body, "position", home + d, 0.087)


## The Runner gets away.
func leave() -> void:
	if Look.still:
		return
	_leaving = true
	var t := body.create_tween()
	t.tween_property(body, "position:x", -14.0, 0.1)
	t.tween_property(body, "position:x", 300.0, 0.32).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(body, "modulate:a", 0.0, 0.32)
	t.tween_callback(func() -> void:
		_leaving = false
		body.hide())


func flare() -> void:
	body.modulate = Color(3, 3, 3)
	body.create_tween().tween_property(body, "modulate", Color.WHITE, 0.5)


## How many screen units each drawn pixel takes: as many as fit. A creature may reach up
## behind its labels a little, but the Captain's cap has to stay in view.
func pixel() -> float:
	if bare:
		return biggest + 1
	var tall := Look.picture(id + "-cold").get_height()
	for k: float in [3.0, 2.5, 2.0, 1.5]:
		if k <= biggest and tall * k <= size.y - HEAD + (36 if tall < 130 else 14) and (size.x > 135 or k < 2):
			return k
	return 1.0


func _process(delta: float) -> void:
	if not _frozen and not Look.still:
		_time += delta
	body.size = Vector2(size.x, size.y - HEAD)
	if body.position == Vector2.ZERO:
		body.position.y = HEAD
	body.pivot_offset = Vector2(size.x / 2, body.size.y)
	var pose := [_frame(), pixel(), body.size]
	if pose != _pose:
		_pose = pose
		body.queue_redraw()
	refresh([_charging() and Look.blink(700, 350)], _bar)


func _charging() -> bool:
	return alive() and _t.charge > 0 and not bare


## How much damage still stops the attack. A picked card shows what it would leave.
func _draw_charge() -> void:
	if not _charging():
		return
	var tight := size.y < 300
	var box := Rect2(roundf(size.x / 2 - 58), size.y - (68 if tight else 92), 116, 26)
	var left: int = _after.charge if _after.hp > 0 else 0
	Look.box(_bar, box.grow(3), Look.HOT if Look.blink(700, 350) and not Look.still else Look.GOLD)
	Look.box(_bar, box, Look.DARK)
	_bar.draw_rect(Rect2(box.position + Vector2(3, 3), Vector2(110.0 * left / _move.charge, 20)), Look.ORANGE)
	var words := "Kills it" if _after.hp <= 0 else "Breaks it" if left == 0 else "%d → %d" % [_t.charge, left] if left < _t.charge else "%d to break" % left
	Look.text(_bar, box.get_center(), words, 22, Color.WHITE)


func _frame() -> int:
	return int(_time / _pace * 4) % 4


func set_alarm(level: float) -> void:
	_skin.set_shader_parameter("alarmed", level)


func _draw_body() -> void:
	var picture := Look.picture(id + "-cold")
	var k := pixel()
	var tall := picture.get_height()
	Look.box(body, Rect2(size.x / 2 - 40 * k, body.size.y - 8, 80 * k, 14), Color(Look.INK, 0.55))
	var fig := Rect2((size.x - _wide * k) / 2, body.size.y - tall * k, _wide * k, tall * k)
	body.draw_texture_rect_region(picture, fig, Rect2(_frame() * _wide, 0, _wide, tall))


func _draw() -> void:
	if not alive() or bare:
		return
	var middle := size.x / 2
	Look.text(self, Vector2(middle, 9), "Stunned" if _t.stunned else _move.name, 21, Look.GOLD if _t.stunned or _t.charge > 0 or id == "runner" else Look.SOFT)
	if _t.stunned:
		Look.text(self, Vector2(middle, 28), "No attack", 24, Look.TEXT)
	var wide := -6.0
	for m: Array in _marks:
		wide += 22 + (3 + Look.measure(m[1], 24) if m[1] else 0.0) + 6
	var x := middle - wide / 2
	for m: Array in _marks:
		var icon := Look.picture("mark-" + m[0])
		draw_texture_rect(icon, Rect2(x + 2, 19, 22, 22), false, Look.INK)
		draw_texture_rect(icon, Rect2(x, 17, 22, 22), false)
		x += 22
		if m[1]:
			x += 3 + Look.text(self, Vector2(x + 3, 28), m[1], 24, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		x += 6

	var hp := "%d → %d" % [_t.hp, _after.hp] if _after.hp < _t.hp else str(_t.hp)
	var tag := "%s %s" % [Data.THREATS[id].name, hp]
	var shell := str(_t.shell) if _t.shell else ""
	var shell_w := 22 + Look.measure(shell, 20) if shell else 0.0
	if Look.measure(tag, 20) + 18 + shell_w > size.x + 6:
		tag = hp # no room for the name as well
	var text_w := Look.measure(tag, 20)
	var w := text_w + 18 + shell_w
	var box := Rect2(roundf(middle - w / 2), 42, w, 27)
	var ink := Look.INK if _aimed else Look.TEXT
	if shell:
		Look.outline(self, box, Look.SOFT, Look.TEXT if _aimed else Look.INK)
	else:
		Look.box(self, box, Look.TEXT if _aimed else Look.INK)
	Look.text(self, box.position + Vector2(9, 13), tag, 20, ink, HORIZONTAL_ALIGNMENT_LEFT, 0)
	if shell:
		draw_texture_rect(Look.picture("mark-shell"), Rect2(box.position + Vector2(13 + text_w, 5), Vector2(16.5, 16.5)), false, Color(0.4, 0.4, 0.4) if _aimed else Color.WHITE)
		Look.text(self, box.position + Vector2(31 + text_w, 13), shell, 20, ink, HORIZONTAL_ALIGNMENT_LEFT, 0)
	draw_rect(Rect2(middle - 42, 71, 84, 8), Look.INK)
	draw_rect(Rect2(middle - 40, 73, 80.0 * _t.hp / _t.max, 4), Look.HOT)
	draw_rect(Rect2(middle - 40, 73, 80.0 * _after.hp / _t.max, 4), Look.TEXT)
	if Data.THREATS[id].second and _t.phase == 1: # where it changes form
		draw_rect(Rect2(middle - 2, 69, 4, 12), Look.GOLD)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and alive():
		tapped.emit()
