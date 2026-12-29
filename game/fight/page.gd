class_name Page
## How a fight is staged: every threat in one room that fills the screen. Each kind of room
## has its own picture and its own light, which turns as panic climbs.

const GAP := 5.0 ## between the crew's heads
const BIG := ["captain", "matron", "choir"] ## these take more room
const SMALL := ["egg", "hatchling", "runner"]

## The light in each room when calm, and at the top of the panic meter.
const LIGHT := {
	"corridor": [Color("1f6670"), Color("c8301c")],
	"cabins": [Color("2f4f9c"), Color("a02460")],
	"bridgeway": [Color("565070"), Color("c8401c")],
	"nest": [Color("4a2c72"), Color("a01232")],
	"cargo": [Color("80601c"), Color("dc6a14")],
	"quarters": [Color("24508a"), Color("9a1c5a")],
	"command": [Color("2c3c78"), Color("b81e1e")],
}


## The setting for the room a run is in.
static func setting(s: Dictionary) -> String:
	if not s.at: # still outside
		return "corridor"
	var type: String = Rules.room(s).type
	if type == "bridge":
		return ["cargo", "quarters", "command"][s.floor - 1]
	return "nest" if type == "nest" else ["corridor", "cabins", "bridgeway"][s.floor - 1]


static func weight(id: String) -> float:
	return 1.5 if id in BIG else 0.85 if id in SMALL else 1.0


## Black spikes that close in from the edges of a box. reach is how far they leave clear.
static func spikes(box: Rect2, reach: float, seed_: int) -> Array[PackedVector2Array]:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ + 1
	var list: Array[PackedVector2Array] = []
	var middle := box.get_center()
	var far := box.size.length()
	for i in 30:
		var a := TAU * i / 30 + dice.randf_range(-0.07, 0.07)
		var w := dice.randf_range(0.03, 0.075)
		var tip := middle + Vector2.from_angle(a) * box.size / 2 * reach * dice.randf_range(0.95, 1.35)
		if not box.has_point(tip):
			continue
		list.append(PackedVector2Array([tip, middle + Vector2.from_angle(a - w) * far, middle + Vector2.from_angle(a + w) * far]))
	return list


## The part of a picture that shows through a shape, when the picture fills frame.
static func through(on: CanvasItem, shape: PackedVector2Array, picture: Texture2D, frame: Rect2, tint := Color.WHITE) -> void:
	var at := PackedVector2Array()
	for p in shape:
		at.append((p - frame.position) / frame.size)
	on.draw_colored_polygon(shape, tint, at, picture)
