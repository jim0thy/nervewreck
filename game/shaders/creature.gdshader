shader_type canvas_item;
// Fades a creature from cold light to red alarm, and draws its shell or the killing flash.
uniform sampler2D alarm : filter_nearest;
uniform float alarmed : hint_range(0, 1) = 0.0;
uniform bool shell = false;
uniform bool white = false;
uniform bool stunned = false;

void fragment() {
	// The shadow on the floor is a plain box, not part of the picture.
	bool picture = TEXTURE_PIXEL_SIZE.x < 0.5;
	vec4 c = COLOR; // already holds the tint
	if (picture) {
		vec4 cold = texture(TEXTURE, UV);
		c = mix(cold, texture(alarm, UV), alarmed);
		if (stunned) c.rgb = mix(vec3(dot(c.rgb, vec3(0.3, 0.6, 0.1))), c.rgb, 0.2) * 0.75;
		if (white) c.rgb = vec3(1.0);
		if (shell && cold.a < 0.5) {
			float near = 0.0;
			for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) near += texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE).a;
			if (near > 0.5) c = vec4(0.647, 0.812, 0.804, 1.0);
		}
	}
	COLOR = c;
}
