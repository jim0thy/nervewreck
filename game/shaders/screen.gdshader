shader_type canvas_item;
// An old screen: faint lines and darker corners.
uniform float height = 844.0;

void fragment() {
	float lines = mod(UV.y * height, 4.0) < 2.0 ? 0.0 : 0.14;
	float corner = smoothstep(0.62, 1.0, length((UV - 0.5) * 2.0) / 1.414) * 0.47;
	COLOR = vec4(0.0, 0.0, 0.0, 1.0 - (1.0 - lines) * (1.0 - corner));
}
