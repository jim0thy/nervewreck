class_name Look
## Colours, lettering and boxes. Pictures are pixel art, drawn at two screen units for each pixel.

const FONT := preload("res://fonts/Jersey10-Regular.ttf")
const INK := Color("05080c")
const PANEL := Color("142029")
const RAISE := Color("1f3140")
const TEXT := Color("e4f6ee")
const SOFT := Color("a5cfcd")
const GOLD := Color("ffde7a")
const MINT := Color("93e6c4")
const STEEL := Color("d2dafc")
const RED := Color("f2562b")
const ORANGE := [Color("cf7a24"), Color("ffde7a"), Color("5a2a10")]
const BLUE := [Color("1b8dc0"), Color("4fd2f2"), Color("0e4a6e")]
const GREY := [Color("1f3140"), Color("2f4a58"), Color("0b1219")]
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const MIDDLE := HORIZONTAL_ALIGNMENT_CENTER

## Each crew member's colour, its dark shade and its pale one.
const CREW := {
	"Marine": [Color("cc2f1a"), Color("570f10"), Color("ffc78f")],
	"Medic": [Color("23786a"), Color("0a2420"), Color("93e6c4")],
	"Engineer": [Color("cf7a24"), Color("5a2a10"), Color("ffde7a")],
	"Android": [Color("5a66b4"), Color("1a1d40"), Color("d2dafc")],
}
## What panic looks like in each of its five parts: bright, then dark.
const MOOD := [
	[Color("4fd2f2"), Color("0e4a6e")], [Color("6fd6b4"), Color("14473d")], [Color("f2ae38"), Color("5a2a10")],
	[Color("ff8f52"), Color("95491a")], [Color("f2562b"), Color("8f1a14")],
]

static var still := false ## the phone asks for less movement
static var _pictures := {}


static func picture(id: String) -> Texture2D:
	if not _pictures.has(id):
		_pictures[id] = load("res://art/%s.png" % id)
	return _pictures[id]


static func mood(panic: int) -> Array:
	return MOOD[clampi(panic / Book.PART, 0, 4)]


## A box with stepped corners, a lit top edge and a dark bottom one.
static func box(on: CanvasItem, r: Rect2, fill: Color, top := fill, bottom := fill) -> void:
	on.draw_rect(Rect2(r.position + Vector2(4, 0), Vector2(r.size.x - 8, 3)), top)
	on.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 2)), top if top != fill else fill)
	on.draw_rect(Rect2(r.position + Vector2(0, 4), Vector2(r.size.x, r.size.y - 8)), fill)
	on.draw_rect(Rect2(Vector2(r.position.x + 2, r.end.y - 5), Vector2(r.size.x - 4, 3)), bottom)
	on.draw_rect(Rect2(Vector2(r.position.x + 4, r.end.y - 2), Vector2(r.size.x - 8, 2)), bottom)


## One line with a hard shadow. `at` is the middle of its height, at its left, centre or right. Returns its width.
static func text(on: CanvasItem, at: Vector2, words: String, size: int, colour := TEXT, align := MIDDLE, shadow := 2.0) -> float:
	var width := measure(words, size)
	var x := at.x - (width / 2 if align == MIDDLE else width if align == RIGHT else 0.0)
	var base := Vector2(roundf(x), roundf(at.y + size * 0.27))
	if shadow:
		on.draw_string(FONT, base + Vector2(shadow, shadow), words, LEFT, -1, size, Color(INK, colour.a))
	on.draw_string(FONT, base, words, LEFT, -1, size, colour)
	return width


static func measure(words: String, size: int) -> float:
	return FONT.get_string_size(words, LEFT, -1, size).x


static func split(words: String, size: int, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in words.split(" "):
		var longer := word if line == "" else line + " " + word
		if line and measure(longer, size) > width:
			lines.append(line)
			line = word
		else:
			line = longer
	lines.append(line)
	return lines


## A paragraph from `at` down. Returns where the next line would go.
static func prose(on: CanvasItem, at: Vector2, words: String, size: int, width: float, colour := SOFT, align := LEFT) -> float:
	for line in split(words, size, width):
		text(on, at + Vector2(0, size * 0.5), line, size, colour, align)
		at.y += size * 0.95
	return at.y


static func icon(on: CanvasItem, id: String, at: Vector2, scale := 2.0, tint := Color.WHITE) -> void:
	var p := picture(id)
	on.draw_texture_rect(p, Rect2(at + Vector2(2, 2), p.get_size() * scale), false, INK)
	on.draw_texture_rect(p, Rect2(at, p.get_size() * scale), false, tint)
