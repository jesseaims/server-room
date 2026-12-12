shader_type sky;
// Fondo blu profondo sfumato dietro il diorama (dipende dallo schermo, non dalla direzione).

uniform vec3 top_color : source_color = vec3(0.055, 0.09, 0.17);
uniform vec3 bottom_color : source_color = vec3(0.10, 0.16, 0.29);

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(bottom_color, top_color, 0.5);
	} else {
		vec2 uv = SCREEN_UV;
		float v = smoothstep(0.0, 1.0, uv.y);
		vec3 c = mix(top_color, bottom_color, v);
		float d = distance(uv, vec2(0.5, 0.55));
		c *= 1.0 - smoothstep(0.35, 1.0, d) * 0.45;
		COLOR = c;
	}
}
