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
	bool taillight = kind > 6.5 && kind < 7.5;
	bool display_panel = kind > 7.5 && kind < 8.5;
	bool beacon = kind > 8.5 && kind < 9.5;
	bool tiled = kind > 9.5;
	vec2 ground = position_world.xz;
	// Keep the lower floors cool. Roofs and upper glass pick up skylight.
	if (!vehicle && !marking && !asphalt && !water && !fixture && !display_panel) {
		float lift = smoothstep(0.0, 4.5, position_world.y);
		base *= mix(vec3(0.78, 0.81, 0.91), vec3(1.09, 1.05, 1.02), max(lift, upward * 0.75));
		if (window) {
			float band = sin(ground.x * 1.55 + ground.y * 1.22 + position_world.y * 1.4);
			base = mix(base, vec3(0.58, 0.87, 0.99), (0.1 + lift * 0.36 + 0.2 * smoothstep(0.6,0.8,band)) * (1.0-lamps));
		}
		if (tiled && upward > 0.5) {
			base *= 0.91 + 0.09 * step(0.24,fract((ground.x + ground.y)*3.0));
		}
	}
	if (water && upward > 0.5) {
		// Long bands and small broken glints in world space stay attached
		// to the water as the portrait camera slides between cities.
		vec2 wave = vec2(dot(ground,vec2(0.82,0.57)),dot(ground,vec2(-0.57,0.82)));
		float crest = sin(wave.y*3.1 + drift*0.9 + 0.8*sin(wave.x*1.2-drift*0.65));
		float chop = sin(wave.y*10.0 - drift*1.4 + 1.2*sin(wave.x*2.2 + drift*0.4));
		float sheen = smoothstep(1.40,1.57,crest+chop*0.7);
		base = mix(base * vec3(0.58,0.91,1.02), vec3(0.26,0.9,0.80),0.23 + 0.14*crest);
		base += vec3(0.38,0.24,0.16)*sheen;
	}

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
	if (display_panel) {
		float sweep = sin(position_world.y*3.3+dot(ground,vec2(1.2,1.8))-drift*1.6);
		base = mix(base, vec3(1.0,0.96,0.79), 0.28 * smoothstep(0.75,0.87,sweep));
		glow = base;
		glow_strength = 0.18 + lamps * 0.83;
	} else if (beacon) {
		glow = mix(base,vec3(1.0,0.66,0.21),0.23);
		glow_strength = 0.06 + lamps*0.86;
	} else if (lamps > 0.0) {
		if (window && !vehicle) {
			// Vary lit floors and rooms by their original surface color.
			float room = hash(floor(position_world.xz * 1.3) + floor(position_world.y * 1.8));
			float warm = (0.45 + room * 0.50) * smoothstep(room * 0.63, room * 0.63 + 0.18, lamps);
			base = mix(base, vec3(1.0, 0.77, 0.43), lamps * warm);
			glow = mix(vec3(1.0, 0.76, 0.41),vec3(0.40,0.83,1.0),step(0.83,room));
			glow_strength = lamps * warm * 0.63;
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
