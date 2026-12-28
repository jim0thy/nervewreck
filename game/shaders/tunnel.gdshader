shader_type canvas_item;
// Darkness that closes in from the edges in steps as panic climbs.
uniform float reach = 1.25;

void fragment() {
	float d = length((UV - 0.5) / 1.1) / reach;
	COLOR = vec4(0.02, 0.031, 0.047, d > 0.72 ? 0.88 : d > 0.6 ? 0.63 : d > 0.5 ? 0.376 : 0.0);
}
