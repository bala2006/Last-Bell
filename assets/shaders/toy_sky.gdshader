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
void sky() {
    float elevation = max(EYEDIR.y,0.0);
    vec3 color = mix(horizon,zenith,pow(elevation,0.65));
    float sun = pow(max(dot(EYEDIR,normalize(sun_direction)),0.0),256.0);
    color += glow * sun * 0.45;
    if (EYEDIR.y < 0.0) color = mix(horizon,ground,smoothstep(0.0,0.18,-EYEDIR.y));
    COLOR = color;
}
