shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The dome of star points the Star Turn's sun throws while its rings whirl
// in the inspect (scripts/weapons/views/star_turn_view.gd): a point mesh,
// each point a small four-rayed star. The vertex colour's alpha sets the
// star's size and the pace of its slow twinkle.
uniform float strength = 1.0;
// A full-size star in pixels on a 1080-line screen.
uniform float point_size = 13.0;

varying vec4 star;

void vertex() {
	star = COLOR;
	POINT_SIZE = point_size * (0.45 + 0.55 * COLOR.a) * VIEWPORT_SIZE.y / 1080.0;
}

void fragment() {
	vec2 p = POINT_COORD * 2.0 - 1.0;
	float core = exp(-dot(p, p) / 0.05);
	float cross = exp(-abs(p.x) / 0.05 - abs(p.y) / 0.45) + exp(-abs(p.y) / 0.05 - abs(p.x) / 0.45);
	float twinkle = 0.7 + 0.3 * sin(TIME * (1.5 + star.a * 2.5) + star.a * 40.0);
	ALBEDO = star.rgb * (core + cross * 0.55) * strength * twinkle * smoothstep(1.0, 0.8, max(abs(p.x), abs(p.y)));
}
