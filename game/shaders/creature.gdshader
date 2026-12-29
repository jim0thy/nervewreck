shader_type canvas_item;
// Makes a flat drawing breathe and sway, and draws the rim around it, or turns it black for an impact.
uniform float clock = 0.0;
uniform float sway = 0.008;
uniform vec4 rim : source_color = vec4(0.04, 0.04, 0.06, 1.0);
uniform bool struck = false;
uniform bool stunned = false;

varying vec4 tint;

void vertex() {
	tint = COLOR; // before the picture is mixed in
}

// How solid the picture is at a place, and nothing outside it. The two slopes say how much it
// is scaled. Left to work that out inside a branch, some phones read the smallest, blurred copy
// of the picture along the edge of the drawing, which showed as broken lines round a creature.
float seen(sampler2D picture, vec2 at, vec2 across, vec2 down) {
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	return textureGrad(picture, at, across, down).a * inside.x * inside.y;
}

void fragment() {
	vec2 across = dFdx(UV);
	vec2 down = dFdy(UV);
	vec2 at = UV;
	float up = 1.0 - clamp(at.y, 0.0, 1.0);
	at.x += sin(clock * 1.7 + at.y * 4.0) * sway * up;
	at.y += sin(clock * 2.3) * sway * 0.7 * up;
	vec4 c = textureGrad(TEXTURE, at, across, down);
	c.a = seen(TEXTURE, at, across, down);
	if (stunned) c.rgb = mix(vec3(dot(c.rgb, vec3(0.3, 0.6, 0.1))), c.rgb, 0.2) * 0.85;
	if (struck) c.rgb = vec3(0.04, 0.04, 0.06);
	if (c.a < 0.99) {
		float near = 0.0;
		for (int i = 0; i < 12; i++) near = max(near, seen(TEXTURE, at + vec2(cos(float(i) * 0.5236), sin(float(i) * 0.5236)) * TEXTURE_PIXEL_SIZE * 9.0, across, down));
		c = vec4(mix(rim.rgb, c.rgb, c.a), max(c.a, near));
	}
	COLOR = c * tint;
}
