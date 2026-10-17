shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Physically based arena surfaces. The native mesher emits axis-aligned faces with the
// block id in UV2.x and baked contact occlusion in COLOR. Textures are projected in world
// space from an analytic tangent frame, so walls, floors and roads tile continuously
// across block seams. Layers come from assets/game/surfaces (ambientCG, CC0).

uniform sampler2DArray albedo_array : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_array : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray orm_array : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// x: layer, y: metres per texture tile, z: side layer (-1 = same), w: special (1 grass, 2 road paint, 3 hazard)
uniform vec4 block_info[45];
// rgb: linear-space multiplier (paint colour for tintable layers); a: roughness floor.
uniform vec4 block_tint[45];

varying vec3 world_position;
varying vec3 world_normal;
varying vec3 world_tangent;
varying vec3 world_binormal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = NORMAL;
	vec3 t;
	vec3 b;
	if (abs(n.y) > 0.5) {
		t = vec3(1.0, 0.0, 0.0);
		b = vec3(0.0, 0.0, -sign(n.y));
	} else if (abs(n.x) > 0.5) {
		t = vec3(0.0, 0.0, -sign(n.x));
		b = vec3(0.0, 1.0, 0.0);
	} else {
		t = vec3(sign(n.z), 0.0, 0.0);
		b = vec3(0.0, 1.0, 0.0);
	}
	world_normal = n;
	world_tangent = t;
	world_binormal = b;
	TANGENT = t;
	BINORMAL = b;
}

void fragment() {
	int block = clamp(int(round(UV2.x)), 0, 44);
	vec4 info = block_info[block];
	float layer = info.x;
	float scale = max(info.y, 0.1);
	bool side = abs(world_normal.y) < 0.5;
	vec2 uv = vec2(dot(world_position, world_tangent), -dot(world_position, world_binormal)) / scale;
	if (side && info.z >= 0.0) layer = info.z;
	// Break visible repetition with a low-frequency tonal field.
	float macro = noise(world_position.xz * 0.11 + world_position.y * 0.07) * 0.6 + noise(world_position.xz * 0.37) * 0.4;
	vec3 albedo = texture(albedo_array, vec3(uv, layer)).rgb;
	vec3 normal_sample = texture(normal_array, vec3(uv, layer)).rgb;
	vec3 orm = texture(orm_array, vec3(uv, layer)).rgb;
	vec3 tint = block_tint[block].rgb;
	if (info.w == 1.0 && side) {
		// Grass blocks: soil walls with a turf lip along the top edge.
		float lip = smoothstep(0.78, 0.9, fract(world_position.y + 0.001)) * step(0.5, fract(world_position.y + 0.001));
		vec2 grass_uv = vec2(dot(world_position, world_tangent), world_position.y) / block_info[1].y;
		vec3 grass = texture(albedo_array, vec3(grass_uv, block_info[1].x)).rgb * block_tint[1].rgb;
		albedo = mix(albedo, grass, lip);
		tint = vec3(1.0);
	} else if (info.w == 2.0) {
		// Road paint: worn thermoplastic over asphalt.
		float wear = smoothstep(0.25, 0.75, noise(world_position.xz * 6.0) * 0.6 + albedo.r);
		albedo = mix(albedo * vec3(0.42, 0.42, 0.44), vec3(0.85, 0.62, 0.06), wear);
		tint = vec3(1.0);
		orm.g = mix(orm.g, 0.55, wear);
	} else if (info.w == 3.0) {
		// Hazard banding on painted steel.
		float band = step(0.5, fract((world_position.x + world_position.y + world_position.z) * 1.6));
		tint = mix(vec3(0.02, 0.02, 0.02), vec3(0.8, 0.55, 0.02), band);
	}
	albedo *= tint * mix(0.9, 1.08, macro);
	// COLOR carries the mesher's contact occlusion multiplied by its legacy face shade.
	float face = mix(0.82, 1.0, max(world_normal.y, 0.0));
	float contact = clamp(COLOR.r / face, 0.0, 1.0);
	ALBEDO = albedo;
	NORMAL_MAP = normal_sample;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = clamp(mix(block_tint[block].a, 1.0, orm.g) * mix(0.95, 1.05, macro), 0.04, 1.0);
	METALLIC = orm.b;
	AO = orm.r * mix(0.55, 1.0, contact);
	AO_LIGHT_AFFECT = 0.35;
}
