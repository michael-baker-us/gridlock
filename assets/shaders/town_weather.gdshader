shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float snow = 0.0;
uniform float wet = 0.0;
uniform float cloud = 0.0;
uniform float drift = 0.0;
uniform float lamps = 0.0;
uniform bool vehicle = false;
uniform sampler2D district : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float district_scale = 0.0;
uniform vec2 banks = vec2(0.0);
uniform vec4 channel = vec4(0.0);
uniform float skyline_height = 0.0;
uniform bool urban = false;

varying vec3 position_world;
varying vec3 normal_world;
varying flat float surface_kind;

vec3 linear_color(vec3 color) {
	return mix(color / 12.92, pow((color + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), color));
}

float hash(vec2 cell) {
	vec3 q = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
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
	bool tiled = kind > 9.5 && kind < 10.5;
	bool paving = kind > 10.5 && kind < 11.5;
	bool terrain = kind > 11.5 && kind < 12.5;
	bool foliage = kind > 12.5 && kind < 13.5;
	bool sand = kind > 13.5 && kind < 14.5;
	bool uplit = kind > 14.5;
	vec2 ground = position_world.xz;
	// Static fields are baked once per board. Mip levels give the curb,
	// shopfront and block different radii without a screen-space blur.
	vec2 map_uv = ground*district_scale+0.5;
	float y = position_world.y;
	float contact = 0.0;
	vec3 bounce = vec3(0.0);
	if (!vehicle && !marking && !window && !fixture && !display_panel) {
		// Read the skyline from outside a wall, so it cannot shade itself.
		vec2 outward = normal_world.xz * district_scale;
		vec4 near_field = textureLod(district,map_uv + outward*0.32,1.25);
		vec4 block = textureLod(district,map_uv + outward*0.84,3.12);
		float street = 1.0-smoothstep(0.12,1.6,y);
		float shelter = smoothstep(0.04,1.2,near_field.a*skyline_height-y)*0.52
			+ smoothstep(0.10,1.85,block.a*skyline_height-y)*0.48;
		contact = (near_field.r*0.51+block.r*0.30)*street;
		if (water) {
			// Bridge piers and boatside walls reflect down the viewing axis.
			vec2 ray = vec2(0.6428,-0.7660)*district_scale;
			float shimmer = sin(dot(ground,vec2(-9.0,10.7))+drift*2.7);
			float reflected = textureLod(district,map_uv+ray*(1.04+0.20*shimmer),1.25).a;
			contact += min(0.50,reflected*0.94);
		} else {
			contact = min(0.94,contact + shelter * (asphalt ? 0.24 : 0.60));
		}
		if (lamps > 0.0) {
			vec2 pools = near_field.gb*0.24 + block.gb*0.85;
			vec2 reflected = vec2(0.0);
			if (upward>0.5 && (wet>0.0 || water)) {
				// Sample toward the far side of the street along the view axis.
				vec2 ray = vec2(0.6428,-0.7660)*district_scale;
				vec2 grain = vec2(dot(ground,vec2(0.766,0.643)),dot(ground,vec2(-0.643,0.766)));
				float ripple = soft_noise(grain*vec2(4.6,1.1));
				reflected = textureLod(district,map_uv+ray*(0.88+0.24*ripple),1.65).gb;
				reflected += textureLod(district,map_uv+ray*(1.92+0.25*ripple),2.05).gb*0.72;
				reflected *= (water ? 1.16 : wet*0.52) * (0.54+0.45*ripple);
			}
			pools += reflected;
			bounce = (vec3(1.0,0.48,0.16)*pools.x + vec3(0.31,0.48,1.0)*pools.y)*lamps*street;
		}
	}
	if (!vehicle && !marking && !asphalt && !water && !fixture && !display_panel) {
		float lift = smoothstep(0.0,4.8,y);
		base *= mix(vec3(0.74,0.78,0.92),vec3(1.06,1.02,1.01),max(lift,upward*0.68));
		if (window) {
			float band = dot(ground,vec2(0.35,0.25))+y*0.29;
			float sky = smoothstep(0.0,0.28,fract(band))*(1.0-smoothstep(0.30,0.50,fract(band)));
			vec3 glass = mix(vec3(0.14,0.29,0.40), vec3(0.44,0.81,0.87),lift);
			base = mix(base,glass,0.56);
			base = mix(base,vec3(0.82,0.97,1.0),(0.06+lift*0.22+0.26*sky)*(1.0-lamps));
		}
		if (tiled && upward > 0.5) {
			float course = fract(dot(ground,normalize(normal_world.xz+vec2(0.001)))*3.4);
			base *= 0.83+0.17*smoothstep(0.0,0.44,course);
		}
		if (foliage) {
			base *= mix(vec3(0.53,0.77,0.92),vec3(1.29,1.17,0.78),upward);
		}
		if (upward>0.5 && (paving || (terrain && urban))) {
			// Staggered stone courses. Fade the joints on small distant slabs.
			vec2 p = ground*vec2(0.96,1.55);
			p.x += mod(floor(p.y),2.0)*0.5;
			vec2 edge = abs(fract(p)-0.5);
			float joint = smoothstep(0.425,0.50,max(edge.x,edge.y));
			base *= 0.91 + 0.072*hash(floor(p))-joint*0.087;
			base = min(base,vec3(0.78,0.78,0.76));
		} else if (upward>0.5 && (terrain || sand)) {
			float field = soft_noise(ground*0.29)+0.24*soft_noise(ground*1.3);
			field = mix(field,floor(field*5.0)*0.2,0.45);
			base *= mix(vec3(0.57,0.79,0.86),vec3(1.18,1.10,0.90),smoothstep(0.25,1.07,field));
		}
	}
	if (asphalt) {
		base = mix(base,vec3(0.215,0.284,0.365),0.44);
		base *= 0.968+soft_noise(ground*4.3)*0.057;
		float lateral = abs(UV.y);
		float gutter = smoothstep(0.71,0.93,lateral);
		// The signed ribbon coordinate tapers away at crossings.
		float path = 1.0-smoothstep(0.02,0.24,abs(lateral-0.36));
		base *= vec3(0.88,0.90,0.93) + path*0.053;
		float lip = smoothstep(0.92,1.0,lateral);
		base = mix(base,base*vec3(0.60,0.66,0.71),gutter);
		base = mix(base,vec3(0.74,0.72,0.61),lip*0.84);
	}
	if (water && upward > 0.5) {
		float distance_to_bank = 2.25;
		if (banks.y > 0.0 && abs(ground.y-banks.x) < banks.y) distance_to_bank = banks.y-abs(ground.y-banks.x);
		if (banks.y == -1.0 && ground.y < banks.x) distance_to_bank = banks.x-ground.y;
		if (banks.y == -2.0 && ground.x>8.4 && ground.y < -6.9) distance_to_bank = min(ground.x-8.65,-ground.y-7.1);
		// Distance to either bank of a playable bridge. At a waterfront
		// mouth the two corners recede into open sea instead of a false beach.
		if (channel.z > channel.x) {
			vec2 across = min(ground-channel.xy,channel.zw-ground);
			if (channel.z-channel.x > channel.w-channel.y && across.y>0.0) {
				distance_to_bank = length(vec2(across.y,min(0.0,across.x)));
			} else if (across.x>0.0 && channel.z-channel.x < channel.w-channel.y) {
				distance_to_bank = length(vec2(across.x,min(0.0,across.y)));
			}
		}
		vec2 wave = vec2(dot(ground,vec2(0.766,0.643)),dot(ground,vec2(-0.643,0.766)));
		float curl = sin(wave.x*1.13+drift*0.48);
		float rolling = sin(wave.y*2.4+drift*0.73+curl);
		float chop = soft_noise(wave*vec2(1.2,8.0)+vec2(drift*0.12,drift*0.75+curl));
		float depth = smoothstep(0.0,3.95,distance_to_bank+0.19*rolling);
		vec3 sea = mix(vec3(0.25,0.735,0.665),vec3(0.075,0.36,0.52),depth);
		float shelf = 1.0-smoothstep(0.03,0.84,distance_to_bank);
		sea += (chop-0.5)*0.075 + rolling*0.016;
		sea *= 1.0 - shelf*vec3(0.58,0.44,0.34);
		float surf = (1.0-smoothstep(0.015,0.18,abs(distance_to_bank-0.38+0.16*rolling)))*smoothstep(0.28,0.75,chop);
		float glitter = smoothstep(0.875,0.99,chop+rolling*0.082)*0.87;
		float foam = max(glitter,max(surf*0.84,smoothstep(0.82,0.97,base.r)));
		base = mix(sea,vec3(0.78,0.94,0.88),foam);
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
	if (uplit) {
		// Piers catch the warmest light at their foot. Keep the silhouette
		// visible after sunset without lighting the whole street.
		glow = mix(base,vec3(1.0,0.66,0.31),0.12);
		glow_strength = lamps * mix(0.48,0.18,smoothstep(0.0,3.8,y));
	} else if (display_panel) {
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
			vec2 bay = floor(position_world.xz * 1.8);
			float room = hash(bay + floor(position_world.y * 1.8) * vec2(1.0,7.0));
			float warm = (0.42+room*0.48) * smoothstep(0.27,0.38,room) * smoothstep(room*0.62,room*0.62+0.15,lamps);
			base = mix(base, vec3(1.0, 0.77, 0.43), lamps * warm);
			glow = mix(vec3(1.0, 0.76, 0.41),vec3(0.40,0.83,1.0),step(0.83,room));
			glow_strength = lamps * warm * 0.94;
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
			glow_strength = lamps * (marking ? 0.19 : 0.35);
		}
	}
	// Keep the darkest color at contact, with a cooler penumbra.
	base *= 1.0-contact*vec3(0.51,0.39,0.24);
	// Warm skylit planes, cool sheltered faces. Preserve the traffic palette.
	if (!vehicle && !marking && !asphalt && !water && !window && !display_panel && !fixture && !beacon) {
		float sun = upward * (1.0-cloud*0.7) * (1.0-lamps);
		base *= mix(vec3(0.94,0.95,1.01),vec3(1.045,1.015,0.94),sun);
		base = mix(vec3(dot(base,vec3(0.299,0.587,0.114))),base,1.12);
	}
	// Soft shoulder for pale sunlit roofs on the sRGB web renderer.
	if (OUTPUT_IS_SRGB && !vehicle && !marking && !fixture && !display_panel) {
		vec3 bright = max(base-vec3(0.55),vec3(0.0));
		base -= bright*bright*0.93;
	}
	ALBEDO = OUTPUT_IS_SRGB ? base : linear_color(base);
	EMISSION = (OUTPUT_IS_SRGB ? glow : linear_color(glow)) * glow_strength;
	EMISSION += OUTPUT_IS_SRGB ? bounce*0.44 : bounce*0.18;
}
