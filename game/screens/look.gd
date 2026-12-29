class_name Look
## The game's look in one place: colours, lettering, and the boxes everything sits in.
## It is an ink comic: flat colour, thick black lines, and boxes cut a little crooked.

const LOUD := preload("res://fonts/Bangers-Regular.ttf") ## names and numbers
const PLAIN := preload("res://fonts/BarlowCondensed-Bold.ttf") ## sentences
const LOUD_FROM := 24 ## lettering this big is always loud
const INK := Color("0b0a10")
const PAPER := Color("efe6cf")
const PANEL := Color("17141f")
const RAISE := Color("2c2834")
const DARK := Color("100e16")
const SLATE := Color("423b5c") ## buttons that aren't the main one
const LINE := Color("6a6478")
const TEXT := Color("fffaf0")
const SOFT := Color("cfc8da")
const RED := Color("d42222")
const GOLD := Color("ffd02e")
const WARN := Color("ff9a4a")
const MINT := Color("dcffe6")
const ORANGE := Color("ffb81e")
const BROWN := Color("8a4a10")
const CREAM := Color("fffaf0") ## numbers over a fight
const AIR := Color("1f86c4")
const AIR_LIGHT := Color("4ab8f0")
const AIR_DARK := Color("0c4a78")
const HOT := Color("ff3b22")
const BLOOD := Color("7a1010")
const STEEL := Color("9a94a8")
const DIM := Color("4a4458")
const GREEN := Color("2fd08c")
const EMBER := Color("93202e")
const TEAL := Color("1c6a4c")
const HEAL := Color("5ae0a8")
const NONE := Color(0, 0, 0, 0)

## Three shades for each crew member's cards: the colour, a dark one for lettering, and a light one.
const CREW := {
	"Marine": [Color("e2452a"), Color("7a1c14"), Color("ff9a5a")],
	"Medic": [Color("62c2a4"), Color("1c6a5c"), Color("d4f6e0")],
	"Engineer": [Color("f0a828"), Color("8a4a10"), Color("ffe48a")],
	"Android": [Color("7c8ae0"), Color("2a2f6a"), Color("dfe6ff")],
	"": [Color("b8ac90"), Color("4a4458"), Color("efe6cf")],
}
## The panic colour and its dark shade, by multiplier. Never green, which is health.
const MOOD := {
	1: [Color("2fa3b0"), Color("0f4a54")], 2: [Color("f0a828"), Color("8a4a10")],
	3: [Color("ff7a2a"), Color("8a3a10")], 5: [HOT, BLOOD],
}

## The shapes of screen the game lays itself out for: a phone, a small tablet or an opened
## foldable held upright, and the same on its side.
enum { PHONE, TALL, WIDE }
const PURSE := 46.0 ## how tall the strip along the top is
const BLEED := 400.0 ## how far strips run on past the safe area, to reach the edge of the screen

static var still := false ## the phone asks for less movement
static var fast := false ## the player has asked for quicker fights
static var worn: Array = [] ## the crew who wear their second suit
static var _pictures := {}
static var _boxes := {}


static func shape(safe: Rect2) -> int:
	return PHONE if safe.size.x <= 480 else TALL if safe.size.x < 800 else WIDE


static func picture(id: String) -> Texture2D:
	if not _pictures.has(id): # kept, because a picture drawn from code is freed once nothing holds it
		_pictures[id] = load("res://art/%s.png" % id)
	return _pictures[id]


## A crew member's face, which shows how frightened they are. The Android never is.
static func face(who: String, panic: int, broken := false) -> Texture2D:
	var fear: int = 3 if broken else {1: 0, 2: 1, 3: 2, 5: 2}[Rules.curve(panic)]
	return picture(who + ("-b" if who in worn else "") + ("" if fear == 0 or Data.CREW[who].immune else "-%d" % fear))


## Rare cards and ones picked up share their picture with the usual one.
static func card_picture(id: String) -> Texture2D:
	return picture("card-" + Data.plain(id))


## The same for anything a goal can earn.
static func prize_picture(id: String) -> Texture2D:
	if Data.SUITS.has(id):
		return picture(Data.SUITS[id].crew + "-b")
	return picture("map-signal") if Data.SIGNALS.has(id) else card_picture(id)


## Where a picture goes to fill as much of a box as it can.
static func fitted(what: Texture2D, box_: Rect2) -> Rect2:
	var k := minf(box_.size.x / what.get_width(), box_.size.y / what.get_height())
	var big := what.get_size() * k
	return Rect2(box_.get_center() - big / 2, big)


## A flat shape with an outline, and a hard shadow under it if shadow is given.
static func shape_on(item: RID, points: PackedVector2Array, fill: Color, line := NONE, width := 3.0, shadow := 0.0) -> void:
	if shadow:
		var under := Transform2D(0, Vector2(shadow, shadow)) * points
		RenderingServer.canvas_item_add_polygon(item, under, PackedColorArray([INK]))
		RenderingServer.canvas_item_add_polyline(item, _ring(under), PackedColorArray([INK]), width, true)
	if fill.a > 0:
		RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([fill]))
	if line.a > 0:
		RenderingServer.canvas_item_add_polyline(item, _ring(points), PackedColorArray([line]), width, true)
	elif fill.a > 0: # smooths the edge
		RenderingServer.canvas_item_add_polyline(item, _ring(points), PackedColorArray([fill]), 1, true)


## The outline, begun halfway along an edge so that every corner is joined.
static func _ring(points: PackedVector2Array) -> PackedVector2Array:
	var start := (points[0] + points[-1]) / 2
	var ring := PackedVector2Array([start])
	ring.append_array(points)
	ring.append(start)
	return ring


static func draw_shape(on: CanvasItem, points: PackedVector2Array, fill: Color, line := NONE, width := 3.0, shadow := 0.0) -> void:
	shape_on(on.get_canvas_item(), points, fill, line, width, shadow)


## A box cut by hand: its sides lean and its top isn't quite level.
static func cut(rect: Rect2, lean := 4.0) -> PackedVector2Array:
	lean = minf(lean, rect.size.y * 0.16)
	var tilt := minf(lean, rect.size.x * 0.03)
	return PackedVector2Array([rect.position + Vector2(lean, tilt), Vector2(rect.end.x, rect.position.y), rect.end - Vector2(lean, tilt / 2), Vector2(rect.position.x, rect.end.y)])


## A plain cut box. With a top colour it stands out from the page: outlined, with a shadow.
static func box(on: CanvasItem, rect: Rect2, fill: Color, top := NONE, _bottom := NONE) -> void:
	if top.a:
		draw_shape(on, cut(rect), Color(fill, 1), INK, 2.6, 2.0)
	else:
		draw_shape(on, cut(rect, 3), fill)


static func outline(on: CanvasItem, rect: Rect2, line: Color, fill: Color, width := 2.0) -> void:
	draw_shape(on, cut(rect.grow(-width / 2), 3), fill, line, width)


## A slice of a slanted bar, from and to being parts of its width.
static func slab(box_: Rect2, from: float, to: float, lean := 4.0) -> PackedVector2Array:
	var a := box_.position.x + box_.size.x * from
	var b := box_.position.x + box_.size.x * to
	return PackedVector2Array([Vector2(a + lean, box_.position.y), Vector2(b + lean, box_.position.y), Vector2(b - lean, box_.end.y), Vector2(a - lean, box_.end.y)])


## A bar that fills up, lit along its top edge. parts are [how far, colour], the longest first.
static func meter(on: CanvasItem, box_: Rect2, parts: Array, trough := RAISE, line := INK, lean := 4.0) -> void:
	draw_shape(on, slab(box_, 0, 1, lean), trough)
	for part: Array in parts:
		var to := clampf(part[0], 0, 1)
		if to * box_.size.x > 0.8:
			on.draw_colored_polygon(slab(box_, 0, to, lean), part[1])
			var lit := Rect2(box_.position + Vector2(0, box_.size.y * 0.14), Vector2(box_.size.x, box_.size.y * 0.24))
			on.draw_colored_polygon(Transform2D(0, Vector2(lean * 0.5, 0)) * slab(lit, 0, to, lean * 0.24), Color(1, 1, 1, 0.24))
	draw_shape(on, slab(box_, 0, 1, lean), NONE, line, 3)


## A box with round corners.
static func rounded(on: CanvasItem, rect: Rect2, fill: Color, line := NONE, width := 0, radius := 5) -> void:
	var key := [fill, line, width, radius]
	if not _boxes.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = line
		style.set_border_width_all(width)
		style.set_corner_radius_all(radius)
		_boxes[key] = style
	on.draw_style_box(_boxes[key], rect)


## One line of text with a hard shadow, unless it is black itself. at is the middle of the
## line's left edge, centre or right edge.
static func text(on: CanvasItem, at: Vector2, words: String, size: int, colour := TEXT, align := HORIZONTAL_ALIGNMENT_CENTER, shadow := 1.5, loud := false) -> float:
	var font := lettering(size, loud)
	var width := measure(words, size, loud)
	var x := at.x - (width / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else width if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
	var base := Vector2(x, at.y + size * (0.36 if font == LOUD else 0.33))
	if shadow and colour.get_luminance() > 0.2:
		on.draw_string(font, base + Vector2(shadow, shadow), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, colour.a))
	on.draw_string(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
	return width


## The same, with a black line around every letter.
static func inked(on: CanvasItem, at: Vector2, words: String, size: int, colour: Color, line := 4) -> void:
	var base := Vector2(at.x - measure(words, size, true) / 2, at.y + size * 0.36)
	on.draw_string_outline(LOUD, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, line, INK)
	on.draw_string(LOUD, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


static func lettering(size: int, loud := false) -> Font:
	return LOUD if loud or size >= LOUD_FROM else PLAIN


static func measure(words: String, size: int, loud := false) -> float:
	return lettering(size, loud).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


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


## A card's body: white, with a coloured window for the picture down to split.
static func card(on: CanvasItem, rect: Rect2, crew: String, split: float, border: Color, grow := 0.0, rare := false) -> void:
	rounded(on, Rect2(rect.position + Vector2(0, 3), rect.size).grow(grow), INK, NONE, 0, 7)
	rounded(on, rect.grow(grow), border, INK, 2, 7)
	rounded(on, rect.grow(-2.0 if border == TEXT else -4.0), GOLD.lerp(TEXT, 0.6) if rare else TEXT, NONE, 0, 4)
	var window := Rect2(rect.position + Vector2(6, 6), Vector2(rect.size.x - 12, split - 8))
	on.draw_rect(window, GOLD if rare else CREW[crew][0])
	_rays(on, window)
	on.draw_rect(window, INK, false, 2.6, true)
	if rare and not still:
		# A band of light crosses it every few seconds.
		var frame := PackedVector2Array([window.position, Vector2(window.end.x, window.position.y), window.end, Vector2(window.position.x, window.end.y)])
		for part: Array in [[0.0, 6.0], [10.0, 20.0]]:
			var x := window.position.x - 60 + shine() * (window.size.x + 110)
			var beam := PackedVector2Array([Vector2(x + part[0] + 24, window.position.y), Vector2(x + part[1] + 24, window.position.y), Vector2(x + part[1], window.end.y), Vector2(x + part[0], window.end.y)])
			for piece in Geometry2D.intersect_polygons(frame, beam):
				on.draw_colored_polygon(piece, Color(1, 1, 1, 0.6))


## Health, scrap or panic, and the deck: the strip along the top of every screen between fights.
## bumps make a number jump. Returns nothing; see purse_spot() for where things fly to.
static func purse(on: CanvasItem, safe: Rect2, wide: float, health: float, most: int, scrap: int, cards: int, bumps := {}, panic := -1) -> void:
	var foot := safe.position.y + PURSE
	on.draw_rect(Rect2(-20, -20, wide + 40, foot + 20), INK)
	on.draw_line(Vector2(-20, foot + 2), Vector2(wide + 20, foot + 2), GOLD, 3)
	var y := safe.position.y + PURSE / 2 + 1
	var x := safe.position.x + 16
	var k: float = 1 + 0.4 * bumps.get("health", 0.0)
	for part: Rect2 in [Rect2(x + 7, y - 11, 8, 22), Rect2(x, y - 4, 22, 8)]:
		on.draw_rect(part, GREEN)
	text(on, Vector2(x + 30, y), "%d/%d" % [roundi(health), most], int(26 * k), MINT, HORIZONTAL_ALIGNMENT_LEFT, 0)
	if scrap >= 0:
		var at := purse_spot(safe, "scrap")
		k = 1 + 0.4 * bumps.get("scrap", 0.0)
		on.draw_texture_rect(picture("mark-haul-scrap"), Rect2(at - Vector2(14, 14) * k, Vector2(28, 28) * k), false)
		x = at.x + 20 + text(on, at + Vector2(20, 0), str(scrap), int(30 * k), GOLD, HORIZONTAL_ALIGNMENT_LEFT, 0)
	if panic >= 0:
		on.draw_texture_rect(picture("mark-panic"), Rect2(x + 16, y - 12, 24, 24), false)
		text(on, Vector2(x + 43, y), str(panic), 26, WARN, HORIZONTAL_ALIGNMENT_LEFT, 0)
	if cards >= 0:
		k = 1 + 0.5 * bumps.get("cards", 0.0)
		on.draw_set_transform(purse_spot(safe, "cards"), 0, Vector2(k, k))
		for i in 3:
			rounded(on, Rect2(-16 + i * 3, -14 - i * 2, 24, 32), EMBER if i == 2 else TEXT, INK, 2, 4)
		inked(on, Vector2(2, -1), str(cards), 24, GOLD, 6)
		on.draw_set_transform(Vector2.ZERO)


static func purse_spot(safe: Rect2, what: String) -> Vector2:
	return Vector2(safe.position.x + safe.size.x * 0.4, safe.position.y + PURSE / 2 + 1) if what == "scrap" else Vector2(safe.end.x - 36, safe.position.y + PURSE / 2 + 3)


## Lines bursting out from the middle of a window.
static func _rays(on: CanvasItem, window: Rect2) -> void:
	var k := maxf(window.size.x, window.size.y) / 200
	on.draw_texture_rect_region(picture("rays"), window, Rect2(Vector2(200, 200) - window.size / k / 2, window.size / k))


## How far the band of light over the rare cards has come.
static func shine() -> float:
	return 0.0 if still else fmod(Time.get_ticks_msec() / 1560.0, 1.67)


## True for the first part of every period, so things that blink do it together.
static func blink(period: int, lit: int) -> bool:
	return Time.get_ticks_msec() % period < lit


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = PLAIN
	t.default_font_size = 17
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


static func label(words: String, size := 17, colour := TEXT) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", lettering(size))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A paragraph. **Words** between double stars stand out.
static func prose(words: String, size := 17) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", size)
	var parts := words.split("**")
	for i in range(1, parts.size(), 2):
		parts[i] = "[color=#fffaf0]%s[/color]" % parts[i]
	l.text = "".join(parts)
	return l


## Words in the loud lettering, for the middle of a paragraph.
static func loud(words: String, size: int, colour := TEXT) -> String:
	return "[font=res://fonts/Bangers-Regular.ttf][font_size=%d][color=#%s]%s[/color][/font_size][/font]" % [size, colour.to_html(false), words]


## kind is "go" for the main button, "end" for End turn, "tab" for one of a set, or "alt" for a
## plain one. All of them give way under the thumb and spring back.
static func button(words: String, kind: String) -> Button:
	var main := kind in ["go", "end"]
	var b := Button.new()
	b.text = words
	b.custom_minimum_size.y = 58 if main else 48
	b.add_theme_font_override("font", LOUD)
	b.add_theme_font_size_override("font_size", 32 if main else 23)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := Cut.new()
		style.fill = ORANGE if main else SLATE
		style.width = 3.6 if main else 3.0
		style.shadow = 6.0 if main else 4.0
		if state == "pressed":
			style.fill = style.fill.lightened(0.25)
			style.sink = style.shadow - 1
		if state == "disabled" and kind != "end":
			style.fill = RAISE
			style.flat = true
			style.shadow = 0
		b.add_theme_stylebox_override(state, style)
	# The words sit on the face of the button, not in the middle of its shadow.
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style: Cut = b.get_theme_stylebox(state)
		style.content_margin_bottom = style.shadow - style.sink * 2
	if main:
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, INK)
		b.add_theme_color_override("font_disabled_color", INK if kind == "end" else STEEL)
	else:
		b.add_theme_color_override("font_disabled_color", STEEL)
		b.add_theme_color_override("font_shadow_color", INK)
		b.add_theme_constant_override("shadow_offset_x", 2)
		b.add_theme_constant_override("shadow_offset_y", 2)
	if kind == "go":
		b.add_child(Shine.new())
	b.button_down.connect(func() -> void:
		# Not `Sounds.play`: tests/rules.gd loads this script before the autoloads exist.
		var sounds := b.get_node("/root/Sounds")
		sounds.play("tap")
		sounds.feel("tap")
		Motion.press(b, true))
	b.button_up.connect(func() -> void: Motion.press(b, false))
	return b
