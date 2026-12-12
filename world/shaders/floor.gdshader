shader_type spatial;
// Parquet a doghe: colore, venatura e fughe generati proceduralmente.

uniform vec3 wood_a : source_color = vec3(0.47, 0.30, 0.18);
uniform vec3 wood_b : source_color = vec3(0.58, 0.39, 0.24);
uniform float plank_w = 0.18;
uniform float plank_l = 1.1;

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float row = floor(p.x / plank_w);
	float off = hash(vec2(row, 3.0)) * plank_l;
	float col = floor((p.y + off) / plank_l);
	vec2 local = vec2(fract(p.x / plank_w), fract((p.y + off) / plank_l));
	float id = hash(vec2(row, col));
	float grain = noise(vec2(local.x * 6.0 + id * 10.0, local.y * 60.0)) * 0.5 + noise(vec2(local.x * 20.0, local.y * 180.0 + id)) * 0.25;
	vec3 c = mix(wood_a, wood_b, id * 0.7 + grain * 0.5);
	float gx = smoothstep(0.0, 0.025, local.x) * smoothstep(1.0, 0.975, local.x);
	float gy = smoothstep(0.0, 0.006, local.y) * smoothstep(1.0, 0.994, local.y);
	float groove = gx * gy;
	ALBEDO = c * mix(0.55, 1.0, groove);
	ROUGHNESS = mix(0.85, 0.48 + grain * 0.15, groove);
	SPECULAR = 0.4;
}
