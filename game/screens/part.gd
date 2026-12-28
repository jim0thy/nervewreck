class_name Part
extends Control
## A piece of the screen that draws itself again only when something it shows has changed.

var _drawn: Array = []


## Give it everything the drawing depends on that can change by itself.
func refresh(now: Array, on: Control = self) -> void:
	if now != _drawn:
		_drawn = now
		on.queue_redraw()


## A sheet of the same size to draw some of it on, so the rest can change on its own.
func layer(paint: Callable, behind := false) -> Control:
	var sheet := Control.new()
	sheet.show_behind_parent = behind
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(PRESET_FULL_RECT)
	sheet.draw.connect(paint)
	add_child(sheet)
	return sheet
