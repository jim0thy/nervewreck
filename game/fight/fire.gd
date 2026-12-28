extends Control
## Flames behind the cards, from ×3 up.

## Each layer burns inside the one before it: colour, how tall, how wide.
const LAYERS := [[Look.INK, 1.0, 1.0], [Color("e2452a"), 0.9, 0.86], [Color("ff8a2a"), 0.62, 0.62], [Look.GOLD, 0.36, 0.4]]
const TONGUE := 23.0 ## how wide one tongue of flame is

var want := 0.0 ## how strongly it burns
var heat := 0.0
var hand: Control
var _spans: Array = []
var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	if _clock < 0.08:
		return
	_clock = 0
	var was := heat
	heat += (want - heat) * 0.15
	_spans = hand.spans()
	if was > 0.05 or heat > 0.05:
		queue_redraw()


func _draw() -> void:
	if heat < 0.05 or Look.still:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for layer: Array in LAYERS:
		for span: Vector2 in _spans:
			var n := maxi(2, roundi((span.y - span.x) / TONGUE))
			var wide := (span.y - span.x) / n
			for i in n:
				var x := span.x + (i + 0.5) * wide
				var tall: float = heat * layer[1] * (34 + 11 * sin(x * 0.31 + t * 7) + 8 * sin(x * 0.17 - t * 11))
				var half: float = wide * 0.72 * layer[2]
				var lean := 6 * sin(x * 0.2 + t * 5)
				var foot := size.y + 8
				draw_colored_polygon(PackedVector2Array([Vector2(x - half, foot), Vector2(x - half * 1.05, size.y - tall * 0.15), Vector2(x - half * 0.45 + lean * 0.3, size.y - tall * 0.6),
					Vector2(x + lean, size.y - tall), Vector2(x + half * 0.6 + lean * 0.3, size.y - tall * 0.5), Vector2(x + half * 1.05, size.y - tall * 0.1), Vector2(x + half, foot)]), layer[0])
