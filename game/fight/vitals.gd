extends Part
## Health. Always mint, so it never reads as panic. The pale stripes are what the
## threats are about to take, or what a healing card would give back.

var bleed := Vector2.ZERO ## how far the panel runs on to the left and right
var _now := 40
var _max := 40
var _solid := 40.0
var _striped := 40.0
var _solid_to := 40.0
var _striped_to := 40.0
var _notes: Array[String] = []
var _dying := false
var _word := "left"
var _hurt := 0.0


## cast is what ending the turn would do, or empty when nothing is being looked ahead at.
func show_state(s: Dictionary, view: Dictionary, looking: bool, cast: Dictionary) -> void:
	var loss: int = cast.get("damage", 0)
	var healed: int = maxi(0, view.health - s.health) if looking else 0
	var safe: int = maxi(0, view.health - loss)
	queue_redraw()
	_now = s.health
	_max = s.max
	_striped_to = maxi(view.health, s.health) if looking else s.health
	_solid_to = mini(safe, s.health) if looking else s.health
	var last: bool = cast.get("last", false)
	_dying = cast.get("dead", false) or last
	_notes.clear()
	if healed: _notes.append("+%d now" % healed)
	if _dying: _notes.append("Leaves 1" if last else "Kills you")
	elif loss: _notes.append("−%d next" % loss)
	if not healed and s.block: _notes.append("Block %d" % s.block)
	# Keep the word off the stripes.
	_word = "left" if safe >= _max * 0.35 else "right" if s.health <= _max * 0.64 else "none"


func hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	_solid = lerpf(_solid, _solid_to, 1 - exp(-delta * 14))
	_striped = lerpf(_striped, _striped_to, 1 - exp(-delta * 14))
	_hurt = move_toward(_hurt, 0, delta * 2)
	refresh([_solid, _striped, snappedf(_hurt, 0.2), _pulsing()])


func _pulsing() -> bool:
	return (_dying or _now <= _max * 0.3) and not Look.still and Look.blink(800, 400)


func _draw() -> void:
	var top := 0.0 if bleed.x else 4.0 # beside the gauge, whose bright edge runs on above it
	draw_rect(Rect2(-bleed.x, top, size.x + bleed.x + bleed.y, size.y - top), Look.PANEL.lerp(Look.TEXT, snappedf(_hurt, 0.2)))
	draw_rect(Rect2(-bleed.x, size.y - 4, size.x + bleed.x + bleed.y, 4), Look.INK)
	var y := size.y / 2 - 1
	var low := _pulsing()
	var cross := Rect2(14, y - 13 - (2 if low else 0), 27, 27)
	for shade: Array in [[Vector2(2, 2), Look.INK], [Vector2.ZERO, Look.GREEN]]:
		draw_rect(Rect2(cross.position + shade[0] + Vector2(9, 0), Vector2(9, 27)), shade[1])
		draw_rect(Rect2(cross.position + shade[0] + Vector2(0, 9), Vector2(27, 9)), shade[1])
	Look.text(self, Vector2(47, y - (2 if low else 0)), str(_now), 42, Color.WHITE if low else Look.MINT, HORIZONTAL_ALIGNMENT_LEFT)

	var bar := Rect2(100, y - 15, size.x - 190, 30)
	Look.box(self, bar, Look.INK)
	var inside := bar.grow(-3)
	var wide: float = inside.size.x / _max
	draw_rect(Rect2(inside.position, Vector2(_striped * wide, inside.size.y)), Look.TEAL)
	for x in range(0, int(_striped * wide), 8):
		draw_rect(Rect2(inside.position + Vector2(x, 0), Vector2(minf(4, _striped * wide - x), inside.size.y)), Look.MINT)
	var solid := Rect2(inside.position, Vector2(_solid * wide, inside.size.y))
	draw_rect(solid, Color("2f9480"))
	draw_rect(Rect2(solid.position, Vector2(solid.size.x, 5)), Color("6fd6b4"))
	draw_rect(Rect2(solid.position + Vector2(0, solid.size.y - 5), Vector2(solid.size.x, 5)), Color("14473d"))
	if _word == "left":
		Look.text(self, Vector2(bar.position.x + 10, y), "Health", 21, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	elif _word == "right":
		Look.text(self, Vector2(bar.end.x - 10, y), "Health", 21, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)

	for i in _notes.size():
		var at := Vector2(bar.end.x + 10, y + (i - (_notes.size() - 1) / 2.0) * 17)
		if _dying and i == _notes.find_custom(func(n: String) -> bool: return n in ["Kills you", "Leaves 1"]):
			Look.box(self, Rect2(at.x - 5, at.y - 10, Look.measure(_notes[i], 20) + 10, 21), Look.TEXT)
			Look.text(self, at, _notes[i], 20, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0)
		else:
			Look.text(self, at, _notes[i], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
