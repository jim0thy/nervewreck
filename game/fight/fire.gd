extends Control
## Flames behind the cards that would kill something, and higher ones behind a card that would
## clear the room. When the multiplier steps up, all of them flare for a moment. From ×3 up
## there is a glow behind the whole hand.

## Each layer burns inside the one before it: colour, how tall, how wide.
const LAYERS := [[Look.INK, 1.0, 1.0], [Color("e2452a"), 0.9, 0.86], [Color("ff8a2a"), 0.62, 0.62], [Look.GOLD, 0.36, 0.4]]
const TONGUE := 23.0 ## how wide one tongue of flame is

var glow := 0.0 ## how strongly panic lights the table
var flare := 0.0 ## the multiplier has just stepped up
var hand: Control
var _spans: Array = []
var _clock := 0.0
var _lit := false


func _process(delta: float) -> void:
	flare = move_toward(flare, 0, delta * 1.4)
	_clock += delta
	if _clock < 0.08:
		return
	_clock = 0
	_spans = hand.spans()
	var now := glow > 0.02 or flare > 0.05 or _spans.any(func(span: Vector3) -> bool: return span.z > 0.05)
	if now or _lit:
		queue_redraw()
	_lit = now


func _draw() -> void:
	if glow > 0.02:
		var hot := Color(Look.HOT, 0.5 * glow)
		draw_polygon(PackedVector2Array([Vector2(-Look.BLEED, -14), Vector2(size.x + Look.BLEED, -14), Vector2(size.x + Look.BLEED, size.y + 30), Vector2(-Look.BLEED, size.y + 30)]), PackedColorArray([Color(hot, 0), Color(hot, 0), hot, hot]))
		draw_polygon(PackedVector2Array([Vector2(-Look.BLEED, size.y + 30), Vector2(size.x + Look.BLEED, size.y + 30), Vector2(size.x + Look.BLEED, size.y + 170), Vector2(-Look.BLEED, size.y + 170)]), PackedColorArray([hot, hot, Color(hot, 0), Color(hot, 0)]))
	var t := 0.0 if Look.still else Time.get_ticks_msec() / 1000.0
	for layer: Array in LAYERS:
		for span: Vector3 in _spans:
			var heat := maxf(span.z, 0.0 if Look.still else flare)
			heat /= scale.y # on a wide screen the bars are just above
			if heat < 0.05:
				continue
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
