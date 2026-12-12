shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Cielo al tramonto visto dalla finestra: gradiente con sole basso e nuvole sfumate.

uniform vec3 top : source_color = vec3(0.20, 0.22, 0.45);
uniform vec3 mid : source_color = vec3(0.95, 0.52, 0.36);
uniform vec3 low : source_color = vec3(1.0, 0.78, 0.48);
uniform vec2 sun_pos = vec2(0.32, 0.30);
uniform float energy = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 uv = UV;
	float h = 1.0 - uv.y;
	vec3 c = mix(low, mid, smoothstep(0.0, 0.45, h));
	c = mix(c, top, smoothstep(0.45, 1.0, h));
	float d = distance(uv * vec2(1.6, 1.0), sun_pos * vec2(1.6, 1.0));
	c += vec3(1.0, 0.85, 0.6) * (smoothstep(0.09, 0.0, d) * 1.5 + smoothstep(0.5, 0.0, d) * 0.25);
	float cl = noise(vec2(uv.x * 5.0 + TIME * 0.005, uv.y * 14.0)) * noise(vec2(uv.x * 11.0, uv.y * 30.0));
	c = mix(c, vec3(0.98, 0.70, 0.58), smoothstep(0.35, 0.6, cl) * 0.35 * smoothstep(0.2, 0.6, h));
	// Profilo di tetti lontani
	float roof = 0.18 + 0.05 * step(0.5, fract(uv.x * 3.7)) + 0.03 * step(0.6, fract(uv.x * 9.1));
	c = mix(c, vec3(0.22, 0.16, 0.24), step(h, roof) * 0.9);
	ALBEDO = c * energy;
}
