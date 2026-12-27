shader_type canvas_item;
// Darkness that closes in from the edges as panic climbs.
uniform float close : hint_range(0, 1) = 0.0;
uniform float pulse = 0.0;

void fragment() {
	float d = distance(UV, vec2(0.5, 0.48)) * 1.4;
	float edge = mix(0.78, 0.40, close) - pulse * 0.03;
	float dark = smoothstep(edge, edge + 0.42, d);
	float grain = fract(sin(dot(floor(FRAGCOORD.xy / 3.0) + floor(TIME * 18.0), vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(vec3(0.02, 0.035, 0.035) + grain * 0.03, dark * 0.97 + grain * 0.035);
}
