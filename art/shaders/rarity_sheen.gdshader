// A light pass drawn over a cosmetic (scripts/cosmetics/rarity_code.gd):
//   - the passive sheen of an Epic item that is otherwise a still print
//     (finish params.sheen, arm looks with params.flow): narrow bands of
//     light that travel along the part every few seconds;
//   - the Legendary kill reaction (RarityReaction): one bright band in the
//     rarity's gold sweeps from the back of the weapon (or the hands) to the
//     front, with a flash of the whole surface (`flash`).
// Added on top of the real material (next_pass, or material_overlay), so it
// works on every finish shader and on plain materials alike.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.85, 0.5);
// Overall brightness of the bands (0 = off).
uniform float strength = 0.6;
// Passive bands: how many per model unit along `axis`, their half width (0-0.5,
// as a share of the spacing), and how fast they travel (spacings a second).
uniform float density = 1.6;
uniform float width = 0.06;
uniform float speed = 0.22;
// Seconds of dark between two passes of a band, as extra spacing.
uniform float gap = 2.5;
uniform vec3 axis = vec3(0.25, 0.35, -1.0);
// Kill sweep (world space): 0-1 along from -> to; below 0 there is none.
uniform float sweep = -1.0;
uniform vec3 sweep_from = vec3(0.0);
uniform vec3 sweep_to = vec3(0.0, 0.0, -1.0);
// A flash of the whole surface, 0-1 (the kill reaction's first frames).
uniform float flash = 0.0;
// 1 holds the passive bands still (Settings "Reduce motion").
uniform float still = 0.0;

varying vec3 lp;
varying vec3 wp;

void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float light = 0.0;
	if (sweep >= 0.0) {
		vec3 d = sweep_to - sweep_from;
		float t = dot(wp - sweep_from, d) / max(dot(d, d), 1e-6);
		float band = 1.0 - smoothstep(0.0, 0.11, abs(t - sweep));
		float trail = smoothstep(0.35, 0.0, sweep - t) * step(t, sweep) * 0.35;
		light = (band + trail) * (0.75 + 0.5 * fres);
	} else if (strength > 0.0 && still < 0.5) {
		// One band per (1 + gap) spacings: travels, then a pause.
		float x = dot(lp, normalize(axis)) * density - TIME * speed;
		float cell = 1.0 + gap;
		float f = mod(x, cell);
		light = (1.0 - smoothstep(0.0, width, abs(f - 0.5))) * (0.6 + 0.6 * fres);
	}
	light = light * strength + flash * (0.25 + 0.75 * fres);
	ALBEDO = color * light;
	ALPHA = 1.0;
}
