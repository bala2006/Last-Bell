shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 world_position;
varying vec3 face_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face_normal = NORMAL;
	if (!OUTPUT_IS_SRGB) {
		vec3 low = COLOR.rgb / 12.92;
		vec3 high = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
		COLOR.rgb = mix(low, high, step(vec3(0.04045), COLOR.rgb));
	}
}

void fragment() {
	float roughness = 0.92;
	vec3 color = COLOR.rgb;
	#ifndef SIMPLE_SURFACE
	float block = round(UV2.x);
	vec3 n = abs(face_normal);
	vec2 p = n.y > 0.5 ? world_position.xz : (n.x > 0.5 ? world_position.zy : world_position.xy);
	float grain = hash(floor(p * 20.0));
	float shade = mix(0.96, 1.04, grain);
	// Brick bond, paving joints and timber follow world units across chunk seams.
	if (block == 11.0 || block == 5.0) {
		vec2 brick = vec2(p.x * 2.0 + mod(floor(p.y * 4.0), 2.0) * 0.5, p.y * 4.0);
		vec2 edge = min(fract(brick), 1.0 - fract(brick));
		float mortar = 1.0 - smoothstep(0.018, 0.045, min(edge.x, edge.y));
		shade *= mix(0.88, 1.08, hash(floor(brick)));
		color = mix(color * shade, color * 0.58 + vec3(0.12), mortar * 0.7);
	} else if (block == 6.0 || block == 7.0 || block == 13.0) {
		float seam = 1.0 - smoothstep(0.015, 0.035, min(fract(p.x * 4.0), 1.0 - fract(p.x * 4.0)));
		float wood = sin(p.x * 82.0 + sin(p.y * 3.0) * 2.0) * 0.035;
		color *= shade + wood - seam * 0.24;
	} else if (block == 4.0 || block == 15.0 || block == 43.0) {
		vec2 paving = vec2(p.x * 2.0 + mod(floor(p.y * 2.0), 2.0) * 0.5, p.y * 2.0);
		vec2 edge = min(fract(paving), 1.0 - fract(paving));
		float joint = 1.0 - smoothstep(0.012, 0.035, min(edge.x, edge.y));
		color *= shade * mix(0.94, 1.04, hash(floor(paving))) - joint * 0.18;
	} else if (block == 1.0 || block == 38.0 || block == 39.0) {
		float fleck = step(0.83, grain);
		float patch = hash(floor(p * 2.0));
		color *= mix(0.94, 1.06, patch) + fleck * 0.07;
	} else if (block == 9.0 || block == 10.0 || block == 29.0 || block == 2.0) {
		color *= mix(0.86, 1.08, grain);
	} else if (block == 16.0 || block == 34.0 || block == 28.0) {
		float rivet = 1.0 - smoothstep(0.022, 0.045, length(fract(p) - vec2(0.09)));
		color *= shade - rivet * 0.2;
		roughness = 0.6;
	} else if (block == 33.0) {
		float vein = 1.0 - smoothstep(0.0, 0.09, abs(sin(p.x * 2.2 + p.y * 3.4 + sin(p.x * 4.0))));
		color *= shade - vein * 0.09;
		roughness = 0.48;
	} else {
		color *= shade;
	}
	// Fade texel-sized detail with distance to keep running surfaces calm and stable.
	float distance_fade = smoothstep(28.0, 65.0, length(VERTEX));
	color = mix(color, COLOR.rgb, distance_fade * 0.85);
	#endif
	ALBEDO = color;
	ROUGHNESS = roughness;
	SPECULAR = 0.22;
}
