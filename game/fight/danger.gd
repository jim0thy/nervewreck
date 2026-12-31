extends Part
## The alarm. When ending the turn would end the run or break someone, a band says so across the
## screen, where it can't be missed, and the edges of the screen go red if it is your life.
## It follows the card you pick, so it also says when that card would save you.

const FILL := {"dead": Look.RED, "last": Look.RED, "break": Look.WARN, "saved": Look.GREEN}
const EDGE := 44.0 ## how far the red comes in from the sides

var fight: Control
var on := false
var _now := {}
var _since := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 3 # a card held up goes behind the band
	hide()


## what comes from Words.peril(), or is empty when nothing is wrong.
func warn(what: Dictionary) -> void:
	if what.get("kind", "") != _now.get("kind", "") or what.get("title", "") != _now.get("title", ""):
		_since = 0
		if what and what.kind != "saved":
			Sounds.play("fear" if what.kind == "break" else "hush", 0.8)
			Sounds.feel("warn")
		elif what:
			Sounds.play("calm", 0.7)
	_now = what
	on = not what.is_empty()
	visible = on


func _process(delta: float) -> void:
	if on:
		_since += delta
		refresh([_now, minf(_since, 0.3), 0 if Look.still else Time.get_ticks_msec() / 33, fight.info.get_global_rect(), size])


func _draw() -> void:
	if not on:
		return
	var beat := 0.5 if Look.still else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
	if _now.kind in ["dead", "last"]:
		_draw_edges(Color(Look.HOT, 0.3 + 0.35 * beat))
	var room := Rect2(fight.info.global_position - global_position, fight.info.size)
	var side: bool = room.size.x < 300
	if side: # a column at the side, on a wide screen, so it lies along the foot of the room
		room = Rect2(fight.scene.global_position - global_position, fight.scene.size)
		room = Rect2(room.position.x, room.end.y - 62, room.size.x, 62)
	var middle := Vector2(size.x / 2, room.position.y + 29)
	var land := 1.0 if Look.still else clampf(_since / 0.12, 0, 1)
	var k := lerpf(1.5, 1, land * land) + (0.012 * beat if _now.kind != "saved" else 0.0)
	var fill: Color = FILL[_now.kind]
	if _now.kind in ["dead", "last"]:
		fill = fill.lerp(Look.HOT, beat * 0.6)
	draw_set_transform(middle, -0.012, Vector2(k, k))
	var far := size.x / 2 + 40
	Look.draw_shape(self, PackedVector2Array([Vector2(-far, -30), Vector2(far, -30), Vector2(far, 30), Vector2(-far, 30)]), Look.INK)
	draw_rect(Rect2(-far, -24, far * 2, 48), fill)
	var drift := 0.0 if Look.still else fmod(Time.get_ticks_msec() / 1000.0 * 22, 22)
	if _now.kind != "saved":
		for y: float in [-30.0, 24.0]: # hazard tape
			for n in range(-1, ceili(far * 2 / 22)):
				var x := -far + n * 22 + drift
				draw_colored_polygon(PackedVector2Array([Vector2(x + 6, y), Vector2(x + 17, y), Vector2(x + 11, y + 6), Vector2(x, y + 6)]), Look.GOLD)
	var ink: bool = _now.kind in ["break", "saved"]
	var wide := minf(size.x, fight._safe.size.x) - 40
	var big := mini(32, int(32 * wide / Look.measure(_now.title, 32, true)))
	Look.text(self, Vector2(0, -8), _now.title, big, Look.INK if ink else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 0.0 if ink else 2.0, true)
	var small := mini(18, int(18 * wide / Look.measure(_now.words, 18)))
	Look.text(self, Vector2(0, 15), _now.words, small, Look.INK if ink else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 0.0 if ink else 1.0)
	draw_set_transform(Vector2.ZERO)


func _draw_edges(colour: Color) -> void:
	var none := Color(colour, 0)
	var a := size
	for part: Array in [[Vector2.ZERO, Vector2(0, a.y), Vector2(EDGE, a.y), Vector2(EDGE, 0)], [Vector2(a.x, 0), a, Vector2(a.x - EDGE, a.y), Vector2(a.x - EDGE, 0)],
			[Vector2.ZERO, Vector2(a.x, 0), Vector2(a.x, EDGE), Vector2(0, EDGE)], [Vector2(0, a.y), a, Vector2(a.x, a.y - EDGE), Vector2(0, a.y - EDGE)]]:
		draw_polygon(PackedVector2Array(part), PackedColorArray([colour, colour, none, none]))
