shader_type sky;
uniform vec3 zenith : source_color = vec3(0.16, 0.44, 0.86);
uniform vec3 horizon : source_color = vec3(0.70, 0.86, 1.0);
uniform vec3 glow : source_color = vec3(1.0, 0.74, 0.46);
uniform vec3 ground : source_color = vec3(0.36, 0.46, 0.30);
uniform float cloud_cover = 0.55;
uniform float stars = 0.0;
uniform vec3 sun_direction = vec3(0.4, 0.6, 0.5);
uniform vec3 sun_colour : source_color = vec3(1.0);
uniform float sun_energy = 1.85;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += noise(p) * a; p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 sun = normalize(sun_direction);
	float mu = dot(d, sun);
	float sd = max(mu, 0.0);
	if (!AT_CUBEMAP_PASS) {
		COLOR = textureLod(RADIANCE, d, 0.0).rgb;
		COLOR += sun_colour * sun_energy * smoothstep(0.99955, 0.99985, sd) * 6.0;
	} else {
	float lift = clamp(h, 0.0, 1.0);
	// Rayleigh-style gradient with a bright horizon band and Mie forward scattering.
	vec3 col = mix(horizon, zenith, pow(lift, 0.45));
	float band = pow(1.0 - lift, 8.0);
	col = mix(col, mix(horizon, glow, 0.35 + 0.4 * pow(sd, 2.0)) * 1.08, band * 0.75);
	float mie = (1.0 - 0.76 * 0.76) / pow(1.0 + 0.76 * 0.76 - 2.0 * 0.76 * mu, 1.5);
	col += glow * mie * 0.035 * (1.0 - lift * 0.7);
	col += glow * pow(sd, 6.0) * 0.28 * (1.0 - clamp(h * 1.4, 0.0, 1.0));
	// Sun disk with soft limb.
	col += sun_colour * sun_energy * (pow(sd, 900.0) * 3.0 + pow(sd, 48.0) * 0.25);
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.1) * 0.55;
		float n = fbm(uv * 1.3 + vec2(4.0, 1.0));
		float detail = fbm(uv * 4.1 + vec2(9.0, 3.0));
		float c = smoothstep(0.62 - cloud_cover * 0.25, 0.86, n + (detail - 0.5) * 0.12) * smoothstep(0.02, 0.22, h);
		float shade = smoothstep(0.5, 0.95, n);
		vec3 cloud = mix(mix(horizon, vec3(0.62, 0.66, 0.78), 0.55), vec3(1.0, 0.98, 0.95), shade);
		cloud = mix(cloud, glow * 1.2, pow(sd, 3.0) * 0.6 * (1.0 - shade * 0.4));
		float twinkle = step(0.9975, hash(floor(d.xz / (h + 0.25) * 260.0))) * smoothstep(0.08, 0.5, h);
		col += vec3(0.9, 0.95, 1.0) * twinkle * stars * (1.0 - c);
		col = mix(col, cloud, c * 0.94);
	} else {
		col = mix(mix(horizon, glow, 0.15) * 0.92, ground, clamp(-h * 5.0, 0.0, 1.0));
	}
	COLOR = col;
	}
}
