shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The Cold Reading's Sun going off (scripts/weapons/cold_reading_fates.gd): a
// carnival sun, always turned to the camera. A cream disc in a gold corona
// with long and short rays that shoot out and thin as it ages. Drawn in plain
// colours with no bloom needed, so it reads the same with glow off.

uniform vec4 color : source_color = vec4(1.0, 0.72, 0.16, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.96, 0.74, 1.0);
// 0 as it bursts, 1 when it is gone.
uniform float age : hint_range(0.0, 1.0) = 0.0;
// The whole flare's opacity (the flashes setting).
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float spin = 0.0;
const float RAYS = 12.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float out_k = 1.0 - (1.0 - age) * (1.0 - age);
	float fade = 1.0 - smoothstep(0.45, 1.0, age);
	// The disc swells a little; the corona round it thins.
	float disc_r = mix(0.2, 0.3, out_k);
	float disc = 1.0 - smoothstep(disc_r - 0.02, disc_r, r);
	float corona = (1.0 - smoothstep(disc_r, disc_r + 0.2, r)) * 0.6;
	// The rays: long and short by turns, tapering to a point.
	float sector = (atan(p.y, p.x) + spin) * RAYS / TAU;
	float long_ray = step(0.5, fract(floor(sector) * 0.5));
	float reach = mix(0.42, mix(0.72, 1.0, long_ray), out_k);
	float taper = clamp(1.0 - (r - disc_r) / max(0.001, reach - disc_r), 0.0, 1.0);
	float across = abs(fract(sector) - 0.5) * 2.0;
	float ray = (1.0 - smoothstep(0.5 * taper, 0.5 * taper + 0.06, across)) * step(disc_r - 0.02, r) * step(r, reach);
	float gold = max(ray * 0.85, corona);
	ALBEDO = mix(color.rgb, core.rgb, disc);
	ALPHA = clamp(max(disc, gold), 0.0, 1.0) * fade * strength;
}
