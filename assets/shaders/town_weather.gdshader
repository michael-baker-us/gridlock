shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float snow = 0.0;
uniform float wet = 0.0;
uniform float cloud = 0.0;
uniform float drift = 0.0;
uniform float lamps = 0.0;
uniform bool vehicle = false;

varying vec3 position_world;
varying vec3 normal_world;
varying flat float surface_kind;

vec3 linear_color(vec3 color) {
	return mix(color / 12.92, pow((color + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), color));
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	surface_kind = UV.x;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float upward = smoothstep(0.38, 0.82, normalize(normal_world).y);
	float kind = surface_kind;
	bool asphalt = kind > 0.5 && kind < 1.5;
	bool marking = kind > 1.5 && kind < 2.5;
	bool water = kind > 2.5 && kind < 3.5;
	bool window = kind > 3.5 && kind < 4.5;
	bool fixture = kind > 4.5 && kind < 5.5;
	bool headlight = kind > 5.5 && kind < 6.5;
	bool taillight = kind > 6.5;

	float gray = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(base, vec3(gray), cloud * 0.12);
	if (cloud > 0.0 && !vehicle && !marking && !asphalt && !window && !fixture) {
		float shade = sin(dot(position_world.xz, vec2(0.31, 0.16)) + drift * 0.34);
		base *= 1.0 - 0.085 * smoothstep(-0.45, 0.8, shade) * upward;
	}
	if (snow > 0.0) {
		// Cleared asphalt, paint and water retain their distinct colors.
		if (!asphalt && !marking && !water && !window && !fixture && !headlight && !taillight) {
			float cover = snow * upward * (vehicle ? 0.13 : 0.91);
			base = mix(base, vec3(0.91, 0.95, 0.98), cover);
		} else if (asphalt) {
			base = mix(base, vec3(0.36, 0.43, 0.49), snow * 0.24);
		}
	}
	ROUGHNESS = 0.8;
	if (wet > 0.0) {
		base *= 1.0 - wet * (asphalt ? 0.24 : 0.10);
		if (asphalt) {
			// Subtle irregular wet patches across the existing roadway.
			float pattern = soft_noise(position_world.xz * 2.3 + soft_noise(position_world.xz * 5.1) * 0.6);
			float puddle = smoothstep(0.57, 0.86, pattern);
			base = mix(base, vec3(0.31, 0.39, 0.46), puddle * wet * 0.19);
			ROUGHNESS = mix(0.8, 0.29, wet);
		}
	}
	vec3 glow = vec3(0.0);
	float glow_strength = 0.0;
	if (lamps > 0.0) {
		if (window && !vehicle) {
			// Vary lit floors and rooms by their original surface color.
			float room = hash(floor(position_world.xz * 1.3) + floor(position_world.y * 1.8));
			float warm = (0.45 + room * 0.50) * smoothstep(room * 0.63, room * 0.63 + 0.18, lamps);
			base = mix(base, vec3(1.0, 0.77, 0.43), lamps * warm);
			glow = vec3(1.0, 0.75, 0.38);
			glow_strength = lamps * warm * 0.38;
		} else if (fixture || headlight) {
			base = mix(base, vec3(1.0, 0.94, 0.74), lamps);
			glow = vec3(1.0, 0.89, 0.63);
			glow_strength = lamps * 0.72;
		} else if (taillight) {
			glow = vec3(0.85, 0.22, 0.11);
			glow_strength = lamps * 0.35;
		} else if (marking || vehicle) {
			// Retain the direction paint and vehicle colors after dark.
			glow = base;
			glow_strength = lamps * (marking ? 0.12 : 0.22);
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? base : linear_color(base);
	EMISSION = (OUTPUT_IS_SRGB ? glow : linear_color(glow)) * glow_strength;
}
