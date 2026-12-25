shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The Jester of the Cold Reading's rare inspect
// (scripts/weapons/views/cold_reading_view.gd): a grinning face under a
// three-pointed cap with bells. As a card (card = 1) it is cut out of the quad
// like the fortune cards (art/shaders/aura_fortune_card.gdshader: the same
// rounded rectangle, gold edge and lattice back); on the disc inside the
// crystal ball (card = 0) the face stands alone. `grin` (0-1) spreads the smile.
uniform float strength = 1.0;
uniform float card = 1.0;
uniform float grin = 1.0;
uniform vec3 face : source_color = vec3(0.12, 0.08, 0.3);
uniform vec3 back : source_color = vec3(0.26, 0.09, 0.5);
uniform vec3 gold : source_color = vec3(1.0, 0.8, 0.32);
uniform vec3 glow : source_color = vec3(1.0, 0.45, 0.8);

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float segment(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}

// The Jester: a wide grin, two laughing eyes and the cap's three horns, each with a bell.
float jester(vec2 p) {
	float smile = max(length(p - vec2(0.0, -0.02)) - 0.42, -(length(p - vec2(0.0, 0.2)) - 0.5));
	smile = max(smile, abs(p.x) - mix(0.16, 0.4, grin));
	vec2 e = vec2(abs(p.x) - 0.2, p.y - 0.2);
	float eyes = max(length(e) - 0.105, -(length(e + vec2(0.0, 0.06)) - 0.105));
	float cap = segment(p, vec2(0.0, 0.5), vec2(0.0, 0.9), 0.05);
	cap = min(cap, segment(vec2(abs(p.x), p.y), vec2(0.16, 0.47), vec2(0.46, 0.72), 0.05));
	cap = min(cap, segment(vec2(abs(p.x), p.y), vec2(0.0, 0.46), vec2(0.3, 0.46), 0.035));
	float bells = min(length(p - vec2(0.0, 0.95)) - 0.075, length(vec2(abs(p.x), p.y) - vec2(0.5, 0.76)) - 0.075);
	return min(min(smile, eyes), min(cap, bells));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * vec2(1.0, 1.6) * 2.0;
	float d = box(p, vec2(0.92, 1.52), 0.18);
	if (card > 0.5 && d > 0.0) {
		discard;
	}
	vec3 col;
	if (FRONT_FACING) {
		float s = jester(p - vec2(0.0, -0.2));
		float halo = exp(-max(s, 0.0) * 9.0) * 0.6;
		col = face + glow * halo * 0.5;
		col = mix(col, mix(glow, vec3(1.0), 0.35), smoothstep(0.02, -0.01, s));
	} else {
		vec2 g = abs(fract(vec2(p.x + p.y, p.x - p.y) * 2.2) - 0.5);
		col = mix(back, gold, smoothstep(0.06, 0.0, min(g.x, g.y)) * 0.8);
	}
	if (card > 0.5) {
		float edge = smoothstep(-0.1, -0.06, d);
		float inner = smoothstep(-0.16, -0.14, d) * (1.0 - smoothstep(-0.13, -0.11, d));
		col = mix(col, gold, max(edge, inner));
	}
	ALBEDO = col * strength;
}
