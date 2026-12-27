class_name Card
extends Control
## One card. The hand moves it; this only draws it.

const BOLD := preload("res://fonts/BarlowCondensed-Bold.ttf")
const INK := Color("17110d")
const PAPER := {"Marine": Color("ece4d6"), "Medic": Color("a9d6cb")}

var id := ""
var big := ""
var small := ""
var fatal := false
var picked := false
var glide: Tween ## moving to its place in the hand
var _icon: Texture2D
var _paper := StyleBoxFlat.new()


func _init(card_id: String) -> void:
	id = card_id
	size = Vector2(72, 132)
	pivot_offset = size / 2
	mouse_filter = MOUSE_FILTER_IGNORE
	_icon = load("res://art/%s.svg" % id)
	_paper.bg_color = PAPER[Rules.CARDS[id].crew]
	_paper.set_corner_radius_all(6)
	_paper.border_color = Color.WHITE
	_paper.shadow_color = Color(0, 0, 0, 0.45)


func refresh() -> void:
	_paper.shadow_size = 14 if picked else 3
	_paper.shadow_offset = Vector2(0, 9 if picked else 3)
	queue_redraw()


func _draw() -> void:
	var c: Dictionary = Rules.CARDS[id]
	draw_style_box(_paper, Rect2(Vector2.ZERO, size))
	if picked:
		draw_rect(Rect2(-2, -2, size.x + 4, size.y + 4), Color.WHITE, false, 3)
	draw_circle(Vector2(16, 16), 11, INK, true, -1, true)
	draw_string(BOLD, Vector2(5, 22), str(c.cost), HORIZONTAL_ALIGNMENT_CENTER, 22, 16)
	draw_texture_rect(_icon, Rect2(19, 22, 34, 34), false, INK)
	var words: PackedStringArray = c.name.split(" ")
	var one_line := BOLD.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x < size.x - 6
	var lines := PackedStringArray([c.name]) if one_line else words
	for i in lines.size():
		draw_string(BOLD, Vector2(0, 76 + (0 if one_line else i * 14 - 6)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, INK)
	draw_string(BOLD, Vector2(0, 109), big, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24 if big.length() < 5 else 18, Color("b30d18") if fatal else INK)
	draw_string(BOLD, Vector2(0, 125), small, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, INK)
