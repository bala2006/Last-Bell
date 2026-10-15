shader_type spatial;
// "Ink & Sticker" post-process: depth/normal edge detection draws comic ink lines,
// drawn as an alpha overlay. Drawn on a full-screen quad in front of the camera.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#ifdef USE_NORMALS
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
#endif
uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.13);
uniform float thickness = 1.25;
uniform float depth_strength = 1.0;
uniform float normal_strength = 1.0;
uniform float max_distance = 70.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 view = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -view.z / view.w;
}

#ifdef USE_NORMALS
vec3 normal_at(vec2 uv) {
	return texture(normal_tex, uv).xyz * 2.0 - 1.0;
}
#endif

void fragment() {
	vec2 px = thickness / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float c = linear_depth(uv, INV_PROJECTION_MATRIX);
	float l = linear_depth(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = linear_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = linear_depth(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = linear_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// Relative depth discontinuity so lines stay crisp near and far.
	float depth_edge = (abs(l + r - 2.0 * c) + abs(u + d - 2.0 * c)) / max(c, 0.5);
	depth_edge = smoothstep(0.08, 0.22, depth_edge) * depth_strength;
	float normal_edge = 0.0;
	#ifdef USE_NORMALS
	{
		vec3 n = normal_at(uv);
		float nd = distance(n, normal_at(uv + vec2(px.x, 0.0))) + distance(n, normal_at(uv + vec2(0.0, px.y)))
			+ distance(n, normal_at(uv - vec2(px.x, 0.0))) + distance(n, normal_at(uv - vec2(0.0, px.y)));
		normal_edge = smoothstep(0.75, 1.35, nd) * normal_strength;
	}
	#endif
	float fade = 1.0 - smoothstep(max_distance * 0.55, max_distance, c);
	float edge = clamp(max(depth_edge, normal_edge * 0.85), 0.0, 1.0) * fade;
	// Overlay only: transparent geometry (ice, glass, particles) stays intact underneath.
	ALBEDO = ink;
	ALPHA = edge * 0.9;
}
