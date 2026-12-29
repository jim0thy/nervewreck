class_name GoalRow
extends Part
## One goal: its prize in the dark, what to do, and how close this run has come.

var _goal := {}
var _have := 0
var _shown := 0.0 # the bar, on its way there
var _wait := 0.35


func _init(goal: Dictionary, have: int) -> void:
	_goal = goal
	_have = mini(have, goal.need)
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 52
	accessibility_name = "%s %d of %d" % [goal.text, _have, goal.need]


func _process(delta: float) -> void:
	_wait -= delta
	if Look.still:
		_shown = _have
	elif _wait < 0 and _shown < _have:
		_shown = minf(_have, _shown + delta * maxf(_goal.need * 0.15, (_have - _shown) * 6))
	refresh([_shown, _wait < 0])


func _draw() -> void:
	if size.x < 90:
		return
	var picture := Look.prize_picture(_goal.id)
	Look.draw_shape(self, Look.cut(Rect2(0, 2, 56, 46)), Look.RAISE, Look.INK, 2.6)
	draw_texture_rect(picture, Look.fitted(picture, Rect2(5, 5, 46, 40)), false, Color(0.04, 0.03, 0.06))
	Look.text(self, Vector2(28, 25), "?", 25, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 2, true)
	var size_ := mini(19, int(19 * (size.x - 70) / Look.measure(_goal.text, 19)))
	var counted: bool = _goal.need > 1 and not _goal.stat in ["won", "boarded"] # some are done or not done
	Look.text(self, Vector2(66, 13 if counted else 25), _goal.text, size_, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	if not counted:
		return
	var bar := Rect2(66, 27, size.x - 68, 19)
	Look.meter(self, bar, [[_shown / _goal.need, Look.ORANGE.lerp(Look.GOLD, _shown / _goal.need)]], Look.RAISE, Look.INK, 3)
	Look.inked(self, bar.get_center(), "%d of %d" % [roundi(_shown), _goal.need], 16, Look.TEXT, 5)
