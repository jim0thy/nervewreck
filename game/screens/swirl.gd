extends SubViewportContainer
## Draws the backdrop a quarter of the size, twelve times a second, and scales it up.

const INKS := {
	1: [Color("080f15"), Color("0c1a22"), Color("112a35"), Color("173c49")],
	2: [Color("0d0f12"), Color("1c1910"), Color("2f2611"), Color("473711")],
	3: [Color("110c0c"), Color("26120b"), Color("42200c"), Color("63300f")],
	5: [Color("14060a"), Color("33080c"), Color("580f10"), Color("841814")],
}

var mood := 1
var _time := 0.0
var _wait := 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	if not Look.still:
		_time += delta
	_wait -= delta
	if _wait > 0:
		return
	_wait = 0.08
	var liquid: ColorRect = $Small/Liquid
	liquid.material.set_shader_parameter("inks", PackedColorArray(INKS[mood]))
	liquid.material.set_shader_parameter("size", Vector2($Small.size))
	liquid.material.set_shader_parameter("time", _time)
	$Small.render_target_update_mode = SubViewport.UPDATE_ONCE
