extends ColorRect
## The backdrop: rays that turn slowly behind everything, in the colour of the panic.

const INKS := {
	1: [Color("121a2a"), Color("1a2a3e")],
	2: [Color("221529"), Color("38202f")],
	3: [Color("35121f"), Color("571c22")],
	5: [Color("550c1e"), Color("861a2a")],
}

var mood := 1
var _dark: Color = INKS[1][0]
var _light: Color = INKS[1][1]
var _turn := 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_dark = _dark.lerp(INKS[mood][0], 1 - exp(-delta * 5))
	_light = _light.lerp(INKS[mood][1], 1 - exp(-delta * 5))
	if not Look.still:
		_turn = fmod(_turn + delta * (0.01 + 0.012 * mood), TAU)
	var rays: ShaderMaterial = material
	rays.set_shader_parameter("dark", _dark)
	rays.set_shader_parameter("light", _light)
	rays.set_shader_parameter("turn", _turn)
	rays.set_shader_parameter("size", size)
