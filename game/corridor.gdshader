shader_type canvas_item;
// The corridor, tinted red by panic and lit by gunfire and a failing lamp.
uniform float red : hint_range(0, 1) = 0.0;
uniform float flash : hint_range(0, 1) = 0.0;
uniform float zoom = 1.0;
uniform vec2 size = vec2(390.0, 520.0);

void fragment() {
	// Fill the space without stretching the 4:3 picture.
	vec2 fit = size.x / size.y > 4.0 / 3.0 ? vec2(1.0, size.y / size.x * 4.0 / 3.0) : vec2(size.x / size.y * 0.75, 1.0);
	vec3 c = texture(TEXTURE, (UV - 0.5) * fit / zoom + 0.5).rgb;
	float d = distance(UV, vec2(0.5, 0.45));
	vec3 tint = mix(vec3(1.0, 0.35, 0.28), vec3(0.54, 0.06, 0.11), smoothstep(0.0, 0.7, d));
	float lamp = 1.0 - 0.10 * step(0.93, fract(sin(floor(TIME * 11.0) * 12.9898) * 43758.5453));
	c *= mix(vec3(1.0), tint, red) * lamp;
	COLOR = vec4(c + flash * vec3(0.6, 0.55, 0.45), 1.0);
}
