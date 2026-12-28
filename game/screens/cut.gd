class_name Cut
extends StyleBox
## The box from Look.bands, for buttons and panels.

var fill := Look.PANEL
var top := Look.NONE
var bottom := Look.NONE
var sink := 0.0 ## how far a pressed button moves down


func _init() -> void:
	content_margin_bottom = 5


func _draw(to: RID, rect: Rect2) -> void:
	rect.position.y += sink
	var list := [[0.0, top if top.a else fill], [3.0, fill]]
	if bottom.a:
		list.append([rect.size.y - 6, bottom])
	Look.bands(to, rect, list)
