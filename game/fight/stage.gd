extends Part
## The corridor behind a fight, which turns red as panic climbs.

const COLD := preload("res://art/corridor-cold.png")
const ALARM := preload("res://art/corridor-alarm.png")

var red := 0.0
var pulse := 0.0
var floor_at := 0.0 ## where the panels begin, if the corridor goes on behind them


func _process(_delta: float) -> void:
	refresh([snappedf(red, 0.05), pulse, floor_at])


func _draw() -> void:
	var behind := floor_at < size.y - 1 # the panels too
	var k := maxf(2, size.x / 300)
	if behind:
		k = ceilf(maxf(k, size.y / 306))
	var box := Rect2(Vector2((size.x - 300 * k) / 2, (size.y - 306 * k) * 0.42).round(), Vector2(300, 306) * k)
	var dim := 0.75 + pulse * 0.3
	draw_rect(Rect2(Vector2.ZERO, size), Look.INK)
	draw_texture_rect(COLD, box, false, Color(dim, dim, dim))
	draw_texture_rect(ALARM, box, false, Color(dim, dim, dim, snappedf(red, 0.05)))
	if behind:
		draw_rect(Rect2(0, floor_at, size.x, size.y - floor_at), Color(Look.INK, 0.7))
	for band: Array in [[0, 48, 0.69], [48, 48, 0.5], [96, 34, 0.25]]: # so the words over the threats stay readable
		draw_rect(Rect2(0, band[0], size.x, band[1]), Color(Look.INK, band[2]))
