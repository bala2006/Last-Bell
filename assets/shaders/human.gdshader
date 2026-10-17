shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Rocketbox characters: albedo + tangent normal + specular intensity. Specular is
// converted to roughness; skin surfaces get subsurface scattering and a soft sheen.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D spec_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float skin = 0.0;
instance uniform float protection_glow = 0.0;

void fragment() {
	vec3 albedo = texture(albedo_tex, UV).rgb;
	float spec = texture(spec_tex, UV).r;
	ALBEDO = albedo;
	ROUGHNESS = clamp(mix(0.88, 0.42, spec) - skin * 0.08, 0.3, 0.95);
	SPECULAR = mix(0.3, 0.5, spec);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	SSS_STRENGTH = skin * 0.35;
	BACKLIGHT = vec3(0.35, 0.12, 0.08) * skin;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = protection_glow * rim * vec3(0.45, 0.85, 1.0) * 2.5;
}
