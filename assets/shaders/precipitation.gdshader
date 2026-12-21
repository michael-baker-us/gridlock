shader_type canvas_item;
render_mode unshaded;

uniform int weather = 1;
uniform float elapsed = 0.0;
uniform vec2 viewport_size = vec2(390.0, 844.0);

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float rain_layer(vec2 p, float clock, vec2 spacing, float speed, float length_px) {
	p.x += p.y * 0.32;
	p.y -= clock * speed;
	vec2 id = floor(p / spacing);
	vec2 local = fract(p / spacing) * spacing;
	float x = mix(4.0, spacing.x - 4.0, hash(id));
	float y = mix(length_px, spacing.y - length_px, hash(id + vec2(17.0, 4.0)));
	float width = 1.0 - smoothstep(0.45, 1.15, abs(local.x - x));
	float tail = smoothstep(-length_px, -length_px * 0.65, local.y - y) * (1.0 - smoothstep(length_px * 0.45, length_px, local.y - y));
	return width * tail * mix(0.35, 0.9, hash(id + vec2(3.0, 9.0)));
}

float snow_layer(vec2 p, float clock, vec2 spacing, float speed, float radius) {
	p.y -= clock * speed;
	p.x -= sin(p.y * 0.018 + clock * 0.8) * 7.0 + clock * 7.0;
	vec2 id = floor(p / spacing);
	vec2 local = fract(p / spacing) * spacing;
	vec2 center = vec2(mix(4.0, spacing.x - 4.0, hash(id)), mix(4.0, spacing.y - 4.0, hash(id + vec2(7.0, 12.0))));
	float r = radius * mix(0.55, 1.15, hash(id + vec2(3.0, 8.0)));
	return (1.0 - smoothstep(r * 0.6, r + 0.75, length(local - center))) * 0.85;
}

void fragment() {
	vec2 p = UV * viewport_size;
	float alpha = 0.0;
	vec3 color = vec3(0.78, 0.89, 0.98);
	if (weather == 3) {
		alpha = 0.30 * rain_layer(p, elapsed, vec2(38.0, 100.0), 620.0, 12.0);
		alpha += 0.22 * rain_layer(p + vec2(15.0, 27.0), elapsed, vec2(53.0, 127.0), 420.0, 8.0);
	} else if (weather == 4) {
		color = vec3(0.98, 0.99, 1.0);
		alpha = 0.68 * snow_layer(p, elapsed, vec2(49.0, 58.0), 70.0, 2.5);
		alpha += 0.50 * snow_layer(p + vec2(21.0, 15.0), elapsed, vec2(67.0, 81.0), 38.0, 1.55);
	} else if (weather == 5) {
		// Low-contrast ribbons of mist with no hard occlusion.
		float drift = sin(UV.y * 18.0 + sin(UV.x * 6.0 + elapsed * 0.08));
		float wisps = smoothstep(0.12, 0.88, drift);
		alpha = 0.045 + wisps * 0.13 + pow(abs(UV.y - 0.5) * 2.0, 2.0) * 0.045;
		color = vec3(0.84, 0.91, 0.95);
	}
	COLOR = vec4(color, clamp(alpha, 0.0, 0.8));
}
