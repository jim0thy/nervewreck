class_name Threat
extends Control
## One creature: its body, what it will do next, its name and its health.

signal tapped

const HEAD := 84.0 ## the space its labels take
const FRAMES := 4

var id := ""
var hp := 0
var most := 1
var shell := 0
var after := 0 ## its health if the held card is played
var move := {}
var raw := 0 ## the move's fear before it's multiplied
var aimed := false
var bare := false ## on the first screen: no labels
var body := Control.new()
var _skin := ShaderMaterial.new()
var _time := randf()
var _wide := 0
var _tall := 0


func _init(threat: String) -> void:
	id = threat
	var cold := Look.picture(id + "-cold")
	_wide = cold.get_width() / FRAMES
	_tall = cold.get_height()
	_skin.shader = preload("res://shaders/creature.gdshader")
	_skin.set_shader_parameter("alarm", Look.picture(id + "-alarm"))
	body.material = _skin
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.show_behind_parent = true
	body.draw.connect(_draw_body)
	add_child(body)


## The middle of the creature on the screen.
func heart() -> Vector2:
	return global_position + Vector2(size.x / 2, size.y - _tall * pixel() * 0.55)


func alarm(level: float) -> void:
	_skin.set_shader_parameter("alarmed", level)


func white(on: bool) -> void:
	_skin.set_shader_parameter("white", on)


func lunge() -> void:
	if not Look.still:
		var t := body.create_tween()
		t.tween_property(body, "scale", Vector2(1.22, 1.22), 0.12).set_ease(Tween.EASE_OUT)
		t.tween_property(body, "scale", Vector2.ONE, 0.22)


func flinch() -> void:
	if not Look.still:
		var t := body.create_tween()
		for d: Vector2 in [Vector2(7, -9), Vector2(-5, 0), Vector2.ZERO]:
			t.tween_property(body, "position", d, 0.07)


func fall() -> void:
	hp = 0
	white(false)
	body.hide()


## How many screen units each pixel takes.
func pixel() -> float:
	for k: float in [2.5, 2.0, 1.5]:
		if _tall * k <= size.y - (30 if bare else HEAD) and _wide * k <= size.x * 1.75:
			return k
	return 1.0


## The picture's place on the screen, for breaking it into pieces.
func figure() -> Rect2:
	var k := pixel()
	return Rect2(global_position + Vector2((size.x - _wide * k) / 2, size.y - _tall * k), Vector2(_wide, _tall) * k)


func _process(delta: float) -> void:
	if not Look.still:
		_time += delta
	_skin.set_shader_parameter("shell", shell > 0)
	body.size = size
	body.pivot_offset = Vector2(size.x / 2, size.y)
	body.queue_redraw()
	queue_redraw()


func _draw_body() -> void:
	var k := pixel()
	body.draw_rect(Rect2(size.x / 2 - 36 * k, size.y - 8, 72 * k, 10), Color(Look.INK, 0.5))
	body.draw_texture_rect_region(Look.picture(id + "-cold"), Rect2((size.x - _wide * k) / 2, size.y - _tall * k, _wide * k, _tall * k), Rect2(int(_time * 3.6) % FRAMES * _wide, 0, _wide, _tall))


func _draw() -> void:
	if hp <= 0 or bare:
		return
	var x := size.x / 2
	Look.text(self, Vector2(x, 9), move.name, 21, Look.SOFT)
	# A hunter's fear is shown as a sum, because your own panic is half of it.
	var words := "%d×%d" % [raw, move.fear / raw] if move.has("hunts") else str(move.fear)
	var marks := ["mark-panic"]
	if move.has("pierces"): marks.append("mark-hit")
	if move.has("shell"): marks.append("mark-shell")
	if move.has("grows"): marks.append("mark-grow")
	var left := x - (Look.measure(words, 28) + marks.size() * 25) / 2
	Look.icon(self, marks[0], Vector2(left, 20))
	left += 26 + Look.text(self, Vector2(left + 25, 31), words, 28, Look.TEXT, Look.LEFT)
	for mark: String in marks.slice(1):
		Look.icon(self, mark, Vector2(left + 2, 20))
		left += 25

	var name_tag: String = Book.THREATS[id].name
	var health := "%d → %d" % [hp, after] if after < hp else str(hp)
	var tag := "%s %s" % [name_tag, health]
	if Look.measure(tag, 21) + 18 > size.x + 4:
		tag = health
	var w := Look.measure(tag, 21) + 18
	Look.box(self, Rect2(x - w / 2, 45, w, 25), Look.TEXT if aimed else Look.INK)
	Look.text(self, Vector2(x, 57), tag, 21, Look.INK if aimed else Look.TEXT, Look.MIDDLE, 0)
	var bar := Rect2(x - 45, 72, 90, 9)
	draw_rect(bar.grow(1), Look.INK)
	draw_rect(Rect2(bar.position, Vector2(90.0 * hp / most, 9)), Look.RED)
	draw_rect(Rect2(bar.position, Vector2(90.0 * after / most, 9)), Look.TEXT)
	if shell:
		Look.icon(self, "mark-shell", Vector2(x - 26, 85))
		Look.text(self, Vector2(x, 96), str(shell), 26, Look.STEEL, Look.LEFT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and hp > 0:
		tapped.emit()
