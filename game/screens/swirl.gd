extends ColorRect
## The backdrop: rays that turn slowly behind everything, in the colour of the panic.

const INKS := {
	1: [Color("1f4650"), Color("285863")],
	2: [Color("5a4016"), Color("6c4e1c")],
	3: [Color("6e3014"), Color("843c18")],
	5: [Color("7a1626"), Color("93202e")],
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
