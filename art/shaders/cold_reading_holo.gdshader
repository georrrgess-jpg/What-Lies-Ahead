shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A hologram card of the Cold Reading's reload
// (scripts/weapons/reloads/cold_reading_reload.gd): a card of light with a
// bright border and a lozenge in its middle, fine scanlines along its length.
// `materialize` (0-1) prints it from one short edge to the other behind a
// bright line. It glows steadily: nothing in it blinks.
uniform vec3 holo_color : source_color = vec3(0.8, 0.62, 1.0);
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
	float border = smoothstep(0.76, 0.9, max(abs(q.x), abs(q.y)));
	float diamond = abs(q.x) * 1.5 + abs(q.y);
	float lozenge = smoothstep(0.5, 0.44, diamond) * smoothstep(0.3, 0.36, diamond);
	float lines = 0.8 + 0.2 * sin(local_pos.z * 1500.0 - TIME * 5.0);
	float print = smoothstep(0.1, 0.0, edge) * 1.6 * step(materialize, 0.999);
	ALBEDO = holo_color * (0.16 + border * 0.7 + lozenge * 0.5 + print) * lines * intensity;
}
