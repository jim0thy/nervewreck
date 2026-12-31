shader_type canvas_item;
// Rays from below the screen, of uneven widths.
uniform vec4 dark : source_color;
uniform vec4 light : source_color;
uniform vec2 size = vec2(390.0, 844.0);
uniform float turn = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 1.06)) * size;
	float a = atan(p.x, -p.y) + turn;
	float wave = sin(a * 14.0) + 0.55 * sin(a * 9.0 + 1.3);
	float edge = max(fwidth(wave), 0.001);
	COLOR = mix(dark, light, smoothstep(-edge, edge, wave - 0.35));
	COLOR.rgb *= 1.12 - 0.5 * smoothstep(0.15, 0.75, length((UV - vec2(0.5, 0.8)) * vec2(1.0, 1.6)));
}
