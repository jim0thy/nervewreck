shader_type canvas_item;
// The backdrop: slow dark liquid in four flat bands of colour, drawn small and scaled up.
uniform vec3 inks[4] : source_color;
uniform vec2 size = vec2(98.0, 211.0);
uniform float time = 0.0;

void fragment() {
	vec2 at = floor(UV * size);
	float speed = time * 0.22;
	vec2 p = (at - size * vec2(0.5, 0.62)) * 5.5 / max(size.x, size.y);
	float turn = 2.2 / (length(p) + 0.7) + speed * 0.3;
	p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	for (float k = 1.0; k < 4.0; k++) {
		p.x += 0.62 / k * sin(k * 1.7 * p.y + speed + k);
		p.y += 0.62 / k * cos(k * 1.5 * p.x - speed * 1.3);
	}
	float level = (sin(p.x * 1.6 + p.y) + 1.0) * 2.0 + mod(at.x + at.y, 2.0) * 0.22;
	COLOR = vec4(inks[min(3, int(level))], 1.0);
}
