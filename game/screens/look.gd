class_name Look
## The game's look in one place: colours, lettering, and the boxes with cut corners.
## Pictures are pixel art, drawn at two screen units for each drawn pixel.

const FONT := preload("res://fonts/Jersey10-Regular.ttf")
const INK := Color("05080c")
const PANEL := Color("142029")
const RAISE := Color("1f3140")
const DARK := Color("0b1219")
const LINE := Color("47707c")
const TEXT := Color("e4f6ee")
const SOFT := Color("a5cfcd")
const RED := Color("cc2f1a")
const GOLD := Color("ffde7a")
const WARN := Color("ff8f52")
const MINT := Color("b8f5dc")
const ORANGE := Color("cf7a24")
const BROWN := Color("5a2a10")
const CREAM := Color("fff7d0") ## numbers over a fight
const AIR := Color("1b8dc0")
const AIR_LIGHT := Color("4fd2f2")
const AIR_DARK := Color("0e4a6e")
const HOT := Color("f2562b")
const BLOOD := Color("570f10")
const STEEL := Color("6fa0a6")
const DIM := Color("2f4a58")
const GREEN := Color("46b096")
const EMBER := Color("8f1a14")
const TEAL := Color("23786a")
const HEAL := Color("93e6c4")
const NONE := Color(0, 0, 0, 0)

## Three shades for each crew member's cards.
const CREW := {
	"Marine": [Color("cc2f1a"), BLOOD, Color("ffc78f")],
	"Medic": [TEAL, Color("0a2420"), HEAL],
	"Engineer": [Color("cf7a24"), Color("5a2a10"), Color("ffde7a")],
	"Android": [Color("5a66b4"), Color("1a1d40"), Color("d2dafc")],
	"": [DIM, Color("0b1219"), Color("a5cfcd")],
}
## The panic colour and its dark shade, by multiplier.
const MOOD := {
	1: [AIR_LIGHT, AIR_DARK], 2: [Color("f2ae38"), Color("5a2a10")],
	3: [Color("ff8f52"), Color("95491a")], 5: [HOT, EMBER],
}

## The shapes of screen the game lays itself out for: a phone, a small tablet or an opened
## foldable held upright, and the same on its side.
enum { PHONE, TALL, WIDE }
const BLEED := 400.0 ## how far strips run on past the safe area, to reach the edge of the screen

static var still := false ## the phone asks for less movement
static var _pictures := {}


static func shape(safe: Rect2) -> int:
	return PHONE if safe.size.x <= 480 else TALL if safe.size.x < 800 else WIDE


static func picture(id: String) -> Texture2D:
	if not _pictures.has(id): # kept, because a picture drawn from code is freed once nothing holds it
		_pictures[id] = load("res://art/%s.png" % id)
	return _pictures[id]


## A rare card shares its picture with the usual one.
static func card_picture(id: String) -> Texture2D:
	return picture("card-" + id.trim_suffix("+"))


## A box with stepped corners, in bands of colour from the top: [[start, colour], ...].
static func bands(item: RID, rect: Rect2, list: Array) -> void:
	var h := rect.size.y
	for strip: Array in [[0.0, 2.0, 4.0], [2.0, 4.0, 2.0], [4.0, h - 4, 0.0], [h - 4, h - 2, 2.0], [h - 2, h, 4.0]]:
		for i in list.size():
			var from := maxf(strip[0], list[i][0])
			var to := minf(strip[1], list[i + 1][0] if i + 1 < list.size() else h)
			if to > from and list[i][1].a > 0:
				RenderingServer.canvas_item_add_rect(item, Rect2(rect.position + Vector2(strip[2], from), Vector2(rect.size.x - strip[2] * 2, to - from)), list[i][1])


static func box(on: CanvasItem, rect: Rect2, fill: Color, top := NONE, bottom := NONE, top_h := 3.0, bottom_h := 6.0) -> void:
	var list := [[0.0, top if top.a else fill], [top_h, fill]]
	if bottom.a:
		list.append([rect.size.y - bottom_h, bottom])
	bands(on.get_canvas_item(), rect, list)


static func outline(on: CanvasItem, rect: Rect2, line: Color, fill: Color, width := 2.0) -> void:
	box(on, rect, line)
	box(on, rect.grow(-width), fill)


## One line of text with a hard shadow. at is the middle of the line's left edge, centre or right edge.
static func text(on: CanvasItem, at: Vector2, words: String, size: int, colour := TEXT, align := HORIZONTAL_ALIGNMENT_CENTER, shadow := 2.0) -> float:
	var width := measure(words, size)
	var x := at.x - (width / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else width if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
	var base := Vector2(roundf(x), at.y + size * 0.27)
	if shadow:
		on.draw_string(FONT, base + Vector2(shadow, shadow), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, colour.a))
	on.draw_string(FONT, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
	return width


static func measure(words: String, size: int) -> float:
	return FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Splits text into lines that fit.
static func wrap(words: String, size: int, width: float) -> PackedStringArray:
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


## A card's body: a pale border, a dark window down to split, then the crew's colour.
static func card(on: CanvasItem, rect: Rect2, crew: String, split: float, border: Color, grow := 0.0, rare := false) -> void:
	var item := on.get_canvas_item()
	var c: Array = CREW[crew]
	box(on, rect.grow(grow), border)
	var inside := rect.grow(-3)
	var h := inside.size.y
	var list := [[0.0, c[1]]]
	if rare:
		list = range(ceili(split / 8)).map(func(i: int) -> Array: return [i * 8.0, BROWN.lerp(ORANGE, i * 8 / split)])
	bands(item, inside, list + [[split, c[0]], [h - 5, c[1]]])
	for x in range(0, int(inside.size.x) - 1, 4): # a dithered edge
		for y in 2:
			on.draw_rect(Rect2(inside.position + Vector2(x + y * 2, split + y * 2), Vector2(2, 2)), c[1])
	if rare and not still:
		# A band of light crosses it every few seconds.
		var t := shine()
		var frame := PackedVector2Array([inside.position + Vector2(4, 2), Vector2(inside.end.x - 4, inside.position.y + 2), inside.end - Vector2(4, 2), Vector2(inside.position.x + 4, inside.end.y - 2)])
		for part: Array in [[0.0, 6.0], [10.0, 20.0]]:
			var x := inside.position.x - 60 + t * (inside.size.x + 110)
			var beam := PackedVector2Array([Vector2(x + part[0] + 40, inside.position.y), Vector2(x + part[1] + 40, inside.position.y), Vector2(x + part[1], inside.end.y), Vector2(x + part[0], inside.end.y)])
			for piece in Geometry2D.intersect_polygons(frame, beam):
				on.draw_colored_polygon(piece, Color(1, 1, 1, 0.35))


## How far the band of light over the rare cards has come.
static func shine() -> float:
	return 0.0 if still else fmod(Time.get_ticks_msec() / 1560.0, 1.67)


## True for the first part of every period, so things that blink do it together.
static func blink(period: int, lit: int) -> bool:
	return Time.get_ticks_msec() % period < lit


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 19
	for type: String in ["Label", "RichTextLabel"]:
		t.set_color("font_shadow_color", type, INK)
		t.set_constant("shadow_offset_x", type, 2)
		t.set_constant("shadow_offset_y", type, 2)
	t.set_color("default_color", "RichTextLabel", SOFT)
	t.set_color("font_color", "Label", TEXT)
	t.set_constant("line_spacing", "Label", 0)
	t.set_constant("shadow_outline_size", "Label", 0)
	t.set_constant("shadow_outline_size", "RichTextLabel", 0)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", TEXT)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		t.set_stylebox(state, "Button", StyleBoxEmpty.new())
	return t


static func label(words: String, size := 19, colour := TEXT) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A paragraph. **Words** between double stars stand out.
static func prose(words: String, size := 19) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", size)
	var parts := words.split("**")
	for i in range(1, parts.size(), 2):
		parts[i] = "[color=#e4f6ee]%s[/color]" % parts[i]
	l.text = "".join(parts)
	return l


## kind is "go" for the main button, "end" for End turn, or "alt" for a plain one.
static func button(words: String, kind: String) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size.y = 48 if kind == "alt" else 52
	b.add_theme_font_size_override("font_size", 23 if kind == "alt" else 30)
	if kind == "alt":
		for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(state, SOFT)
		return b
	var shades: Array = [ORANGE, GOLD, BROWN] if kind == "end" else [AIR, AIR_LIGHT, AIR_DARK]
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := Cut.new()
		style.fill = shades[0]
		style.top = shades[1]
		style.bottom = shades[2]
		if state == "pressed":
			style.fill = shades[0].lightened(0.15)
			style.sink = 3
		if state == "disabled" and kind == "go":
			style.fill = RAISE
			style.top = DIM
			style.bottom = DARK
		b.add_theme_stylebox_override(state, style)
	b.add_theme_color_override("font_disabled_color", STEEL if kind == "go" else TEXT)
	b.add_theme_color_override("font_shadow_color", INK)
	return b
