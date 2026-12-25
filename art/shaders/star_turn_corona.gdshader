shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The Star Turn's light cards (scripts/weapons/views/star_turn_view.gd): a
// camera-facing glow round the sun (with slow rays) and round each planet.
// It is drawn, not left to the glow effect, so the sun reads as a light on
// the Low preset too.
//   rays      1 = the sun's slow rays, 0 = a plain halo (a planet)
//   eclipse   0-1: the glow thins to a corona ring round the dark moon
//   diamond   0-1: the diamond-ring flash at the ring's edge
uniform vec3 tint : source_color = vec3(1.0, 0.84, 0.37);
uniform float strength = 1.0;
uniform float rays = 0.0;
uniform float eclipse = 0.0;
uniform float diamond = 0.0;

void vertex() {
	// Face the camera, keeping the node's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float edge = smoothstep(1.0, 0.7, r);
	// The glow: bright at the body, falling away fast.
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.6);
	float beams = pow(abs(cos(angle * 6.0 + TIME * 0.12)), 10.0) * 0.5 + pow(abs(cos(angle * 3.0 - TIME * 0.07 + 0.6)), 24.0) * 0.5;
	float sun = halo * (1.0 + rays * beams * 1.6 * smoothstep(0.2, 0.45, r));
	// The corona ring of an eclipse, with fine streamers.
	float ring = exp(-pow((r - 0.43) / 0.05, 2.0)) * (0.75 + 0.25 * sin(angle * 18.0 + TIME * 0.4));
	ring += exp(-pow((r - 0.5) / 0.16, 2.0)) * 0.22;
	// The diamond: one bright bead on the ring with a cross of light.
	vec2 bead = p - vec2(0.31, 0.3);
	float gem = exp(-dot(bead, bead) / 0.012) * 2.4 + exp(-abs(bead.x) / 0.02 - abs(bead.y) / 0.25) * 0.8 + exp(-abs(bead.y) / 0.02 - abs(bead.x) / 0.25) * 0.8;
	float v = mix(sun, ring, eclipse) * strength + gem * diamond;
	ALBEDO = mix(tint, vec3(1.0), clamp(diamond * gem * 0.4 + halo * 0.25, 0.0, 0.8)) * v * edge;
}
