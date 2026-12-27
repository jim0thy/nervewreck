class_name Threat
extends Control
## One creature: its body, its next move, its name and its health.

const BOLD := preload("res://fonts/BarlowCondensed-Bold.ttf")

signal tapped

var body := TextureRect.new()
var _t := {}
var _after := 0
var _aimed := false
var _lines: Array[String] = []
var _time := 0.0
var _pace := 1.0
var _lunge := 0.0
var _flinch := 0.0
var _loom := 1.0
var _panic := 0


func _init(id: String, index: int) -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	_pace = 1.4 + index * 0.6
	body.texture = load("res://art/%s.svg" % id)
	body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	body.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.show_behind_parent = true
	add_child(body)


func show_state(t: Dictionary, after: int, aimed: bool, panic: int, m: int) -> void:
	var died: bool = not _t.is_empty() and _t.hp > 0 and t.hp <= 0
	_t = t
	_after = after
	_aimed = aimed
	_panic = panic
	_lines.clear()
	var move := Rules.next_move(t)
	if move.has("damage"):
		_lines.append("%d damage" % (move.damage * (m if move.has("fear") else 1)))
	if move.has("panic"):
		_lines.append("+%d panic" % move.panic)
	if died:
		create_tween().tween_property(body, "modulate:a", 0.0, 0.9)
		create_tween().tween_property(self, "_loom", 0.1, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	elif t.hp <= 0:
		body.modulate.a = 0
	queue_redraw()


func alive() -> bool:
	return _t.hp > 0


func lunge(power: float) -> void:
	var t := create_tween()
	t.tween_property(self, "_lunge", power, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "_lunge", 0.0, 0.34)


func flinch() -> void:
	_flinch = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flinch = move_toward(_flinch, 0, delta * 4)
	if _t.is_empty():
		return
	if alive():
		_loom = lerpf(_loom, 1 + _panic * 0.0022, 1 - exp(-delta * 3))
	body.size = Vector2(size.x, size.y - 66)
	body.pivot_offset = Vector2(size.x / 2, body.size.y)
	body.position = Vector2(sin(_time * 70) * 7 * _flinch, 66 - 8 * _flinch + 40 * _lunge)
	var breath := sin(_time * _pace)
	body.rotation = 0.03 * breath
	var s := _loom + _lunge
	body.scale = Vector2(s if alive() else 1.0, s * (1.015 + 0.015 * breath))


func _draw() -> void:
	if _t.is_empty() or not alive():
		return
	var y := 36 - 19 * (_lines.size() - 1)
	for line in _lines:
		draw_string_outline(BOLD, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 6, Color(0, 0, 0, 0.8))
		draw_string(BOLD, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18)
		y += 19
	var tag := "%s %s" % [Rules.THREATS[_t.id].name, "%d → %d" % [_t.hp, _after] if _after < _t.hp else str(_t.hp)]
	var w := BOLD.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16
	var box := Rect2((size.x - w) / 2, 42, w, 21)
	draw_rect(box, Color(0.02, 0.035, 0.035, 0.77))
	if _aimed:
		draw_rect(box, Color.WHITE, false, 1)
	draw_string(BOLD, Vector2(0, 58), tag, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16)
	var bar := Rect2(size.x / 2 - 39, 65, 78, 5)
	draw_rect(bar, Color(0, 0, 0, 0.56))
	draw_rect(Rect2(bar.position, Vector2(78.0 * _t.hp / _t.max, 5)), Color("ff5b50"))
	draw_rect(Rect2(bar.position, Vector2(78.0 * _after / _t.max, 5)), Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and alive():
		tapped.emit()
