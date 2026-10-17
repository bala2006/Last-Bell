shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 skin_key : source_color = vec3(0.96, 0.8, 0.6);
uniform vec3 hair_key : source_color = vec3(0.3, 0.3, 0.35);
instance uniform vec4 shirt_color : source_color = vec4(0.2, 0.7, 0.6, 1.0);
instance uniform vec4 pants_color : source_color = vec4(0.2, 0.3, 0.5, 1.0);
instance uniform vec4 skin_color : source_color = vec4(0.96, 0.8, 0.6, 1.0);
instance uniform vec4 hair_color : source_color = vec4(0.2, 0.15, 0.1, 1.0);
instance uniform int part = 0;
instance uniform float protection_glow = 0.0;
void fragment() {
    vec3 source = texture(atlas, UV).rgb;
    int region = part == 4 ? int(round(COLOR.r * 3.0)) : part;
    float lightness = dot(source, vec3(0.2126, 0.7152, 0.0722));
    vec3 result = source;
    if (region == 0 || region == 1) {
        vec3 tint = region == 0 ? shirt_color.rgb : pants_color.rgb;
        result = mix(source * 0.5, tint * (0.65 + lightness * 0.5), smoothstep(0.08, 0.28, lightness));
    } else {
        float skin_distance = distance(source, skin_key);
        float hair_distance = distance(source, hair_key);
        float skin_mask = 1.0 - smoothstep(0.12, 0.4, skin_distance);
        float hair_mask = region == 3 ? 1.0 - smoothstep(0.15, 0.35, hair_distance) : 0.0;
        result = mix(result, skin_color.rgb * (0.8 + lightness * 0.2), skin_mask);
        result = mix(result, hair_color.rgb * (0.7 + lightness * 0.4), hair_mask);
        if (region == 2 && skin_mask < 0.3) result = shirt_color.rgb * (0.65 + lightness * 0.4);
    }
    ALBEDO = result;
    ROUGHNESS = 0.9;
    EMISSION = result * protection_glow * 0.2;
}
