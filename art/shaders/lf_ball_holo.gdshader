shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The Light Fantastic's hologram mirror ball (the reload): it builds tile by
// tile from the top pole down. `materialize` (0-1) is how much of the ball
// is there; the tiles of the row being laid appear one after another round
// it and the newest flare. Rows, cap and density match the model's tiles
// (art/blender/build_weapons_light_fantastic.py).
uniform vec3 holo_color : source_color = vec3(1.0, 0.45, 0.9);
uniform float materialize : hint_range(0.0, 1.0) = 1.0;
uniform float intensity = 1.2;
uniform float rows = 9.0;
uniform float cap_degrees = 12.0;
uniform float density = 3.45;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 d = normalize(local_pos);
	float cap = radians(cap_degrees);
	float band = (3.1415927 - 2.0 * cap) / rows;
	float row = clamp(floor((acos(clamp(d.y, -1.0, 1.0)) - cap) / band), 0.0, rows - 1.0);
	float count = max(6.0, floor(6.2831853 * sin(cap + (row + 0.5) * band) * density + 0.5));
	// The model's azimuth runs from +X toward its forward axis (-Z here).
	float tile = floor(fract(atan(-d.z, d.x) / 6.2831853) * count);
	float order = (row + tile / count) / rows;
	float age = materialize * 1.02 - order;
	if (age < 0.0) {
		discard;
	}
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float fresh = smoothstep(0.07, 0.0, age) * 2.6;
	float flicker = 0.88 + 0.12 * sin(TIME * 61.0) * sin(TIME * 23.0);
	ALBEDO = holo_color * (0.5 + fres * 1.2 + fresh) * flicker * intensity;
}
