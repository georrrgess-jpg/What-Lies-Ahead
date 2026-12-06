shader_type spatial;
render_mode cull_back, shadows_disabled;

// The Night Conservatory's lily pond: opaque dark water (nothing behind it to
// blend, so it costs one opaque draw), a slow interference of ripples in the
// normal, a moonlit sheen and faint green glints where the luminous lilies sit.

uniform vec3 deep_color : source_color = vec3(0.02, 0.07, 0.07);
uniform vec3 glint_color : source_color = vec3(0.35, 1.0, 0.7);
uniform float ripple_scale = 1.6;
uniform float ripple_speed = 0.6;

float wave(vec2 p, vec2 d, float f, float s) {
	return sin(dot(p, d) * f + TIME * s);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = world.xz * ripple_scale;
	float h = wave(p, vec2(0.8, 0.6), 1.3, ripple_speed) + wave(p, vec2(-0.5, 0.9), 1.9, ripple_speed * 1.3)
		+ 0.5 * wave(p, vec2(0.2, -1.0), 3.1, ripple_speed * 1.7);
	float dx = 0.8 * cos(dot(p, vec2(0.8, 0.6)) * 1.3 + TIME * ripple_speed) * 1.3 - 0.5 * 1.9 * cos(dot(p, vec2(-0.5, 0.9)) * 1.9 + TIME * ripple_speed * 1.3);
	float dz = 0.6 * 1.3 * cos(dot(p, vec2(0.8, 0.6)) * 1.3 + TIME * ripple_speed) + 0.9 * 1.9 * cos(dot(p, vec2(-0.5, 0.9)) * 1.9 + TIME * ripple_speed * 1.3);
	vec3 n = normalize(vec3(-dx * 0.04, 1.0, -dz * 0.04));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = deep_color;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.8;
	float glint = smoothstep(2.2, 2.6, h) * 0.25;
	EMISSION = glint_color * glint;
}
