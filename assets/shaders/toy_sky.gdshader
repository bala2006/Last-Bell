shader_type sky;
render_mode use_debanding;
uniform vec3 zenith : source_color = vec3(0.2,0.5,0.8);
uniform vec3 horizon : source_color = vec3(0.75,0.9,1.0);
uniform vec3 glow : source_color = vec3(1.0,0.8,0.5);
uniform vec3 ground : source_color = vec3(0.4,0.5,0.4);
uniform vec3 sun_direction = vec3(0.3,0.7,0.2);
uniform vec3 sun_colour : source_color = vec3(1.0,0.9,0.7);
uniform float sun_energy = 1.0;
uniform float cloud_cover = 0.0;
uniform float stars = 0.0;
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void sky() {
    float elevation = max(EYEDIR.y,0.0);
    vec3 color = mix(horizon,zenith,pow(elevation,0.65));
    float sun_dot = max(dot(EYEDIR,normalize(sun_direction)),0.0);
    float sun = pow(sun_dot,256.0);
    color += glow * pow(sun_dot, 12.0) * 0.08;
    color += sun_colour * sun * sun_energy * 0.35;
    vec2 star_uv = EYEDIR.xz / max(abs(EYEDIR.y), 0.08) * 180.0;
    float star = step(0.9975, hash(floor(star_uv))) * (1.0 - smoothstep(0.08, 0.22, length(fract(star_uv) - vec2(0.5))));
    color += vec3(0.85, 0.92, 1.0) * star * stars * smoothstep(0.04, 0.22, EYEDIR.y);
    if (EYEDIR.y < 0.0) color = mix(horizon,ground,smoothstep(0.0,0.18,-EYEDIR.y));
    COLOR = color;
}
