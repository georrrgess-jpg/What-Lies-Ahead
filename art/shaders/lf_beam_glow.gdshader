shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The soft additive halo round the Light Fantastic's beams and spots
// (scripts/weapons/light_fantastic_beams.gd; the solid cores are
// lf_beam.gdshader). COLOR carries the tint and fade; UV.y runs across a
// ribbon (0-1); with UV2.x = 1 the quad is a round glow (both UVs 0-1).

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	if (UV2.x > 0.5) {
		across = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	}
	ALBEDO = COLOR.rgb * (across * across * COLOR.a);
}
