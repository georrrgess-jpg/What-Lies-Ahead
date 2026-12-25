shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A hologram card of the Cold Reading's reload
// (scripts/weapons/reloads/cold_reading_reload.gd): a pane of violet light
// with a pale border and a lozenge in its middle, fine scanlines along its
// length. `materialize` (0-1) prints it from one short edge to the other
// behind a bright line; `intensity` (1-2) thickens it as it turns solid. It is
// blended, not added, so a whole deck of them stays violet instead of burning
// out to white, and it glows steadily: nothing in it blinks.
uniform vec3 holo_color : source_color = vec3(0.72, 0.5, 1.0);
uniform float materialize : hint_range(0.0, 1.0) = 1.0;
uniform float intensity = 1.0;
// Half the card's width (local X) and length (local Z).
uniform vec2 half_size = vec2(0.022, 0.032);

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 q = local_pos.xz / half_size;
	float along = q.y * 0.5 + 0.5;
	float edge = materialize * 1.08 - along;
	if (edge < 0.0) {
		discard;
	}
	float border = smoothstep(0.74, 0.88, max(abs(q.x), abs(q.y)));
	float diamond = abs(q.x) * 1.5 + abs(q.y);
	float lozenge = smoothstep(0.5, 0.44, diamond) * smoothstep(0.3, 0.36, diamond);
	float lines = 0.86 + 0.14 * sin(local_pos.z * 1500.0 - TIME * 5.0);
	float print = smoothstep(0.1, 0.0, edge) * step(materialize, 0.999);
	float bright = clamp(max(border, lozenge * 0.85) + print, 0.0, 1.0);
	float solid = clamp(intensity - 1.0, 0.0, 1.0);
	ALBEDO = mix(holo_color * 0.8, mix(holo_color, vec3(1.0), 0.65), bright) * lines;
	ALPHA = mix(mix(0.26, 0.92, bright), 1.0, solid * 0.7);
}
