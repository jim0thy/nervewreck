extends Part
## How many cards are left to draw. A tap shows the whole deck.

signal pressed

var _left := 0
var _bump := 0.0


func _init() -> void:
	size = Vector2(48, 50)
	accessibility_name = "Cards left to draw"


func show_state(s: Dictionary) -> void:
	if s.deck.size() != _left:
		_bump = 1.0
	_left = s.deck.size()


func _process(delta: float) -> void:
	_bump = move_toward(_bump, 0, delta * 4)
	refresh([_left, 0.0 if Look.still else _bump])


func _draw() -> void:
	for i in 3:
		var at := Vector2(10 + i * 3, 7 - i * 2)
		Look.rounded(self, Rect2(at, Vector2(28, 38)), Look.EMBER if i == 2 else Look.TEXT, Look.INK, 2, 5)
	var k := 1.0 if Look.still else 1 + 0.35 * _bump
	draw_set_transform(Vector2(30, 23), 0, Vector2(k, k))
	Look.inked(self, Vector2.ZERO, str(_left), 25, Look.GOLD, 6)
	draw_set_transform(Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed.emit()
