shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The Light Fantastic's show-laser beams (scripts/weapons/light_fantastic_beams.gd):
// a solid, saturated core with a white-hot centre line, so a thin beam reads
// against a bright sky as well as in the dark and does not depend on glow.
// COLOR carries the tint and fade. On a ribbon UV.x runs along it in metres
// and UV.y across it (0-1); with UV2.x = 1 the quad is a round spot (the dot
// a beam leaves where it lands) and both UVs run 0-1 across it.
uniform float scroll_speed = 0.0;
uniform float band_scale = 0.0;

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float bands = 1.0;
	if (UV2.x > 0.5) {
		across = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	} else if (band_scale > 0.0) {
		bands = 0.84 + 0.16 * sin(UV.x * band_scale - TIME * scroll_speed);
	}
	float body = smoothstep(0.0, 0.5, across);
	float hot = smoothstep(0.42, 0.95, across);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), hot * 0.9);
	ALPHA = body * bands * COLOR.a;
}
