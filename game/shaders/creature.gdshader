shader_type canvas_item;
// Makes a flat drawing breathe and sway, and draws its shell or the killing flash.
uniform float clock = 0.0;
uniform float sway = 0.008;
uniform bool shell = false;
uniform bool white = false;
uniform bool stunned = false;

varying vec4 tint;

void vertex() {
	tint = COLOR; // before the picture is mixed in
}

float seen(sampler2D picture, vec2 at) {
	return at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0 ? 0.0 : texture(picture, at).a;
}

void fragment() {
	vec2 at = UV;
	float up = 1.0 - clamp(at.y, 0.0, 1.0);
	at.x += sin(clock * 1.7 + at.y * 4.0) * sway * up;
	at.y += sin(clock * 2.3) * sway * 0.7 * up;
	vec4 c = texture(TEXTURE, at);
	c.a = seen(TEXTURE, at);
	if (stunned) c.rgb = mix(vec3(dot(c.rgb, vec3(0.3, 0.6, 0.1))), c.rgb, 0.2) * 0.85;
	if (white) c.rgb = vec3(1.0);
	if (shell && c.a < 0.99) {
		float near = 0.0;
		for (int i = 0; i < 12; i++) near = max(near, seen(TEXTURE, at + vec2(cos(float(i) * 0.5236), sin(float(i) * 0.5236)) * TEXTURE_PIXEL_SIZE * 11.0));
		c = vec4(mix(vec3(0.29, 0.72, 0.94), c.rgb, c.a), max(c.a, near));
	}
	COLOR = c * tint;
}
