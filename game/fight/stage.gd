extends Part
## The room behind the threats, and what closes in in front of them as panic climbs.

var setting := "corridor"
var hazard := ""
var alarm := 0.0 ## how red the light is
var reach := 1.0 ## how far the dark at the edges leaves clear
var drained := false ## the last breath
var shade := 0.0 ## how near the Matron is: 0 when she isn't coming, 1 when she is here
var target := Vector2.ZERO ## where the rays meet
var front := Control.new() ## goes over the threats
var _impact := 0.0
var _colour := Color.WHITE
var _front := [] # what the front last drew


func _init() -> void:
	front.mouse_filter = MOUSE_FILTER_IGNORE
	front.draw.connect(_draw_front)


func _process(delta: float) -> void:
	_impact = maxf(0, _impact - delta)
	refresh([setting, hazard, snappedf(alarm, 0.04), size, drained, _impact > 0, target, snappedf(shade, 0.01)])
	var now := [snappedf(reach, 0.015), size, _impact > 0]
	if now != _front:
		_front = now
		front.queue_redraw()


## For a moment the whole room is nothing but light and lines, bursting from a place on the screen.
func impact(at: Vector2, colour: Color, time: float) -> void:
	if Look.still:
		return
	target = at - global_position
	_colour = colour
	_impact = time


func _draw() -> void:
	var box := Rect2(Vector2(-60, -60), size + Vector2(120, 60))
	if _impact > 0:
		draw_rect(box, _colour)
		for i in 26: # thick lines rushing at the place that was hit
			var a := TAU * i / 26 + sin(i * 7.3) * 0.1
			var w := 0.025 + 0.035 * absf(sin(i * 3.1))
			var far := size.length()
			var near := 70.0 + 50 * absf(sin(i * 5.7))
			var line := PackedVector2Array([target + Vector2.from_angle(a) * near, target + Vector2.from_angle(a - w) * far, target + Vector2.from_angle(a + w) * far])
			for piece in Geometry2D.intersect_polygons(line, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])):
				draw_colored_polygon(piece, Look.INK)
		return
	var shades: Array = Page.LIGHT[setting]
	var halfway: Color = shades[1].darkened(0.35)
	var light: Color = shades[0].lerp(halfway, alarm * 2) if alarm < 0.5 else halfway.lerp(shades[1], alarm * 2 - 1)
	if drained:
		light = Look.BLOOD
	draw_rect(box, light)
	var wide := size.length() * 1.3
	draw_texture_rect(Look.picture("rays"), Rect2(size * Vector2(0.5, 0.45) - Vector2(wide, wide) / 2, Vector2(wide, wide)), false, Color(1, 1, 1, 0.25 + alarm * 0.75))
	# The picture is as big as it takes to fill the room.
	var k := maxf(box.size.x / 600, box.size.y / 340)
	for name_: String in [setting, hazard]:
		if name_:
			Page.through(self, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), Look.picture("scene-" + name_), Rect2(box.get_center() - Vector2(300, 170) * k, Vector2(600, 340) * k))
	if shade > 0: # she rises behind the eggs as time runs out
		var big := size.y * lerpf(0.5, 1.5, shade) / 390
		draw_texture_rect(Look.picture("shade"), Rect2(Vector2(size.x / 2 - 140 * big, size.y * lerpf(0.42, 0.3, shade) - 128 * big), Vector2(280, 390) * big), false, Color(1, 1, 1, lerpf(0.35, 0.95, shade)))
	# Dark towards the floor, so what stands there comes forward.
	var y := size.y * 0.55
	draw_polygon(PackedVector2Array([Vector2(box.position.x, y), Vector2(box.end.x, y), box.end, Vector2(box.position.x, box.end.y)]), PackedColorArray([Color(Look.INK, 0), Color(Look.INK, 0), Color(Look.INK, 0.75), Color(Look.INK, 0.75)]))


func _draw_front() -> void:
	if _impact > 0:
		return
	for spike in Page.spikes(Rect2(Vector2(-30, -30), size + Vector2(60, 60)), reach, 3):
		front.draw_colored_polygon(spike, Look.INK)
