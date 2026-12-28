class_name Page
## How a fight is laid out on the page: a slanted panel for each threat, and one for each of
## the crew. Every kind of room has its own setting, its own paper and its own edges.

const GAP := 11.0
const BIG := ["captain", "matron", "choir"] ## these get a wider panel
const SMALL := ["egg", "hatchling", "runner"]

const PAPER := {"corridor": Look.PAPER, "nest": Color("2c1838"), "cargo": Color("1c1408"), "quarters": Color("1a1030"), "command": Color("0c1424")}
## What is behind each threat when calm, and at the top of the panic meter.
const COLOURS := {
	"stalker": [Color("1c5a62"), Color("c8301c")],
	"screamer": [Color("43306a"), Color("8c1024")],
	"crawler": [Color("7a5a1c"), Color("d8781a")],
	"bloom": [Color("24506e"), Color("e09422")],
	"runner": [Color("2a3a62"), Color("6e1430")],
	"egg": [Color("3a2a5a"), Color("8c1024")],
	"hatchling": [Color("24506e"), Color("a82418")],
	"matron": [Color("7a5a1c"), Color("e08a1a")],
	"choir": [Color("1c5a62"), Color("d8641a")],
	"captain": [Color("6e4a1c"), Color("c8301c")],
}


## The setting for the room a run is in.
static func setting(s: Dictionary) -> String:
	if not s.at: # still outside
		return "corridor"
	var type: String = Rules.room(s).type
	if type == "bridge":
		return ["cargo", "quarters", "command"][s.floor - 1]
	return "nest" if type == "nest" else "corridor"


static func weight(id: String) -> float:
	return 1.7 if id in BIG else 0.8 if id in SMALL else 1.0


## Cuts a strip into panels that lean the same way. The first and last have straight outer sides.
static func strip(area: Rect2, weights: Array, torn := false) -> Array[PackedVector2Array]:
	var list: Array[PackedVector2Array] = []
	var lean := minf(12, area.size.y * 0.042)
	var total: float = weights.reduce(func(sum: float, w: float) -> float: return sum + w, 0.0)
	var from := area.position.x
	for i in weights.size():
		var to: float = from + area.size.x * weights[i] / total
		var left := 0.0 if i == 0 else lean
		var right := 0.0 if i == weights.size() - 1 else lean
		var gap_left := GAP / 2 if left else 0.0
		var gap_right := GAP / 2 if right else 0.0
		var corners := PackedVector2Array([Vector2(from + left + gap_left, area.position.y), Vector2(to + right - gap_right, area.position.y),
			Vector2(to - right - gap_right, area.end.y), Vector2(from - left + gap_left, area.end.y)])
		list.append(_tear(corners, i) if torn else corners)
		from = to
	return list


## Gives a panel the uneven edge of something torn, always the same way for the same panel.
static func _tear(corners: PackedVector2Array, seed_: int) -> PackedVector2Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ + 5
	var middle := (corners[0] + corners[2]) / 2
	var points := PackedVector2Array()
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var steps := maxi(3, int(a.distance_to(b) / 26))
		for k in steps:
			var at := a.lerp(b, (k + (dice.randf_range(-0.25, 0.25) if k else 0.0)) / steps)
			points.append(at.move_toward(middle, dice.randf_range(0, 7)))
	return points


## Black spikes that close in from a panel's edges. reach is how far they leave clear.
static func spikes(panel: PackedVector2Array, box: Rect2, reach: float, seed_: int) -> Array[PackedVector2Array]:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ + 1
	var list: Array[PackedVector2Array] = []
	var middle := box.get_center()
	var far := box.size.length()
	for i in 20:
		var a := TAU * i / 20 + dice.randf_range(-0.09, 0.09)
		var w := dice.randf_range(0.03, 0.1)
		var tip := middle + Vector2.from_angle(a) * box.size / 2 * reach * dice.randf_range(0.92, 1.35)
		for piece in Geometry2D.intersect_polygons(panel, PackedVector2Array([tip, middle + Vector2.from_angle(a - w) * far, middle + Vector2.from_angle(a + w) * far])):
			if not Geometry2D.triangulate_polygon(piece).is_empty(): # a sliver can be too thin to draw
				list.append(piece)
	return list


## The part of a picture that shows through a panel, when the picture fills frame.
static func through(on: CanvasItem, panel: PackedVector2Array, picture: Texture2D, frame: Rect2, tint := Color.WHITE) -> void:
	var at := PackedVector2Array()
	for p in panel:
		at.append((p - frame.position) / frame.size)
	on.draw_colored_polygon(panel, tint, at, picture)
