class_name Stage
extends Control
## The corridor: the threats in front of you, your crew from behind, and the machines at work.

signal aimed(index: int)

const FIGURE := Vector2(112, 104)

var threats: Array[Threat] = []
var crew: Array = [] ## the three who came, in the order of their cards
var here: Array = [] ## the ones who are left
var edge := ""
var working: Array = []
var red := 0.0 ## how far into alarm the light is
var pulse := 0.0
var _front := Control.new()
var _dark := ColorRect.new()
var _stoop := {} # how far each of them has sunk out of sight
var _light := 0.0 # the machines flash as they work
var _lit := -1


func _ready() -> void:
	clip_contents = true
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/tunnel.gdshader")
	_dark.material = skin
	for part: Control in [_dark, _front]:
		part.set_anchors_preset(PRESET_FULL_RECT)
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
	_front.draw.connect(_draw_front)


func fill(ids: Array, bare := false) -> void:
	for t in threats:
		t.queue_free()
	threats.clear()
	for i in ids.size():
		var t := Threat.new(ids[i])
		t.bare = bare
		t.tapped.connect(func() -> void: aimed.emit(i))
		add_child(t)
		move_child(t, i)
		threats.append(t)
	arrange()


func arrange() -> void:
	for i in threats.size():
		var w := (size.x - 8) / threats.size()
		var top := 80 if threats[i].bare else 40 # the title needs more room
		threats[i].position = Vector2(4 + w * i, top)
		threats[i].size = Vector2(w, size.y - top - (24 if threats[i].bare else 52))


## Which threat is at this place on the screen.
func near(x: float) -> int:
	return clampi(int((x - global_position.x) / size.x * threats.size()), 0, threats.size() - 1)


func work(index: int) -> void:
	_lit = index
	_light = 1.0


## Where on the screen a crew member stands.
func post(who: String) -> Vector2:
	return global_position + Vector2(_column(crew.find(who)), size.y - 60)


func _column(i: int) -> float:
	return 10 + (size.x - 8) / 3 * (i + 0.5) - 6


func _process(delta: float) -> void:
	_light = move_toward(_light, 0, delta * 3)
	for who: String in crew:
		var want := 0.0 if who == edge else 14.0 if who in here else 130.0
		_stoop[who] = lerpf(_stoop.get(who, want), want, 1 - exp(-delta * 9))
	for t in threats:
		t.alarm(snappedf(red, 0.05))
	_dark.material.set_shader_parameter("reach", 1.35 - red * 0.35)
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	var k := maxf(2, maxf(size.x / 300, size.y / 306))
	var box := Rect2(Vector2((size.x - 300 * k) / 2, (size.y - 306 * k) * 0.5).round(), Vector2(300, 306) * k)
	var dim := 0.75 + pulse * 0.3
	draw_texture_rect(Look.picture("corridor-cold"), box, false, Color(dim, dim, dim))
	draw_texture_rect(Look.picture("corridor-alarm"), box, false, Color(dim, dim, dim, snappedf(red, 0.05)))
	for i in 5: # so the words over the threats stay readable
		draw_rect(Rect2(0, i * 26, size.x, 26), Color(Look.INK, 0.7 - i * 0.13))


func _draw_front() -> void:
	for i in crew.size():
		var who: String = crew[i]
		var at := Vector2(_column(i) - FIGURE.x / 2, size.y - FIGURE.y + _stoop.get(who, 130.0) + 4).round()
		if who == edge and red > 0.7 and not Look.still:
			at += Vector2(randi() % 2, randi() % 2) * 2
		var light := Color.WHITE * (1.2 if who == edge else 0.62)
		_front.draw_texture_rect(Look.picture(who + "-cold"), Rect2(at, FIGURE), false, Color(light, 1))
		_front.draw_texture_rect(Look.picture(who + "-alarm"), Rect2(at, FIGURE), false, Color(light, red))
	# The machines, over whoever is standing nearest the last of them.
	if working.is_empty():
		return
	var wide := 14.0 + working.size() * 34
	var centre := _column(maxi(0, crew.find("Engineer")))
	var box := Rect2(clampf(centre - wide / 2, 4, size.x - wide - 4), size.y - 124, wide, 30)
	Look.box(_front, box, Look.CREW.Engineer[1], Look.CREW.Engineer[0])
	for i in working.size():
		var glow := 1.0 + (_light * 2 if i == _lit else 0.0)
		_front.draw_texture_rect(Look.picture("card-" + working[i][0]), Rect2(box.position + Vector2(4 + i * 34, -1), Vector2(40, 32)), false, Color(glow, glow, glow))
