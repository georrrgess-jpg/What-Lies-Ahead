// The view through a weapon sight, drawn for menus (SightPreview): the window
// in a lit metal bezel, a soft dusk backdrop behind coated glass with
// vignetting and reflections, and the sight's reticle in the middle. Uses the
// same patterns as the lens in game. With `iron`, no window: the whole rect is
// the out-of-focus view behind iron sights (SightPreview draws the post).
shader_type canvas_item;

#include "res://art/shaders/sight_reticle.gdshaderinc"

uniform vec4 reticle_color : source_color = vec4(1.0, 0.2, 0.26, 1.0);
uniform vec4 frame_color : source_color = vec4(0.2, 0.16, 0.33, 1.0);
uniform vec4 accent_color : source_color = vec4(0.07, 0.71, 0.64, 1.0);
uniform int pattern = 0;
// 1 = round window, 0 = rectangle with rounded corners.
uniform float lens_round = 0.0;
// Reticle units from the centre to the edge of the window's short side.
uniform float extent = 2.6;
// Dark rim inside the window (tubes and scopes).
uniform float edge_shadow = 0.0;
// The icon's animation time (0 = still): the glass sheen drifts, the reticle breathes.
uniform float clock = 0.0;
// 1 = iron sights: the backdrop alone.
uniform float iron = 0.0;

void fragment() {
	// The control's size divided by its shorter side, from the size of a pixel in UV.
	vec2 texel = abs(vec2(dFdx(UV.x), dFdy(UV.y)));
	vec2 aspect = max(texel.x, texel.y) / max(texel, vec2(1e-7));
	vec2 q = (UV * 2.0 - 1.0) * aspect;
	q.y = -q.y;
	// The window with its frame: signed distance to the outer edge, in units of the short side.
	vec2 half_size = mix(mix(min(aspect, vec2(1.45, 1.0)), vec2(1.0), lens_round) * 0.94, aspect, iron);
	float corner = mix(mix(0.3, 0.94, lens_round), 0.12, iron);
	vec2 d = abs(q) - (half_size - corner);
	float edge = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - corner;
	float px = max(fwidth(edge), 1e-5);
	float shape = clamp(0.5 - edge / px, 0.0, 1.0);
	float border = mix(0.15, 0.0, iron);
	float glass = clamp(0.5 - (edge + border) / px, 0.0, 1.0);

	// Backdrop: dusk sky over a dark deck, with two out-of-focus lights.
	vec3 sky = mix(vec3(1.0, 0.56, 0.42), vec3(0.36, 0.2, 0.62), smoothstep(-0.2, 0.9, q.y));
	vec3 scene = mix(vec3(0.24, 0.1, 0.3), sky, smoothstep(-0.34, -0.26, q.y));
	scene += vec3(1.0, 0.8, 0.4) * smoothstep(0.2, 0.0, length(q - vec2(-0.5, 0.3))) * 0.35;
	scene += vec3(0.3, 0.9, 1.0) * smoothstep(0.16, 0.0, length(q - vec2(0.55, 0.05))) * 0.3;
	scene += vec3(1.0, 0.5, 0.8) * smoothstep(0.1, 0.0, length(q - vec2(0.15, 0.55))) * 0.22;
	float streak = smoothstep(0.09, 0.0, abs(q.x * 0.55 + q.y - 0.45)) * 0.16;
	scene = mix(scene + streak, vec3(0.015, 0.03, 0.07), smoothstep(-0.5, 0.0, edge + border) * edge_shadow);
	// Vignetting toward the rim, and the bezel's shadow on the glass under its top edge.
	float inner = edge + border;
	scene *= mix(1.0, 0.42, smoothstep(-0.55, 0.0, inner));
	scene *= 1.0 - 0.35 * smoothstep(-0.12, 0.0, inner) * smoothstep(-0.2, 0.6, q.y);

	if (iron < 0.5) {
		vec2 p = q * extent / (1.0 - border);
		float rpx = max(length(fwidth(p)) * 0.7071, 1e-5);
		float breathe = clock > 0.0 ? 0.8 + 0.35 * sin(clock * 2.6) : 1.0;
		float mark = sight_reticle(p, pattern, vec2(rpx, 0.0));
		float outline = sight_reticle(p, pattern, vec2(rpx, rpx * 1.6));
		float halo = sight_reticle(p, pattern, vec2(max(rpx * 5.0, 0.3), rpx));
		vec3 lit = mix(reticle_color.rgb * 1.3, vec3(1.0), smoothstep(0.75, 1.0, mark) * 0.45);
		scene = mix(scene, reticle_color.rgb, halo * 0.5 * breathe);
		scene = mix(scene, vec3(0.02, 0.01, 0.05), outline * 0.6);
		scene = mix(scene, lit, mark);

		// Coated glass: a thin tinted ring inside the rim and reflections over everything.
		float coat = smoothstep(0.07, 0.0, abs(inner + 0.05));
		scene += mix(vec3(0.55, 0.25, 0.95), accent_color.rgb, smoothstep(-1.0, 1.0, q.x - q.y)) * coat * 0.35;
		float drift = clock > 0.0 ? sin(clock * 0.5) * 0.18 : 0.0;
		vec2 g = q - vec2(-0.35 + drift, 0.45);
		float sheen = smoothstep(0.16, 0.0, abs(length(g * vec2(0.8, 1.2)) - 0.62)) * smoothstep(0.2, -0.5, g.x + g.y * 0.2) * smoothstep(-0.9, 0.1, g.y);
		scene += vec3(0.85, 0.92, 1.0) * sheen * 0.22;
		float glint = smoothstep(0.035, 0.0, abs(q.x * 0.7 + q.y - 0.75 - drift)) * smoothstep(-0.05, -0.35, inner);
		scene += vec3(1.0) * glint * 0.28;
		scene += vec3(1.0) * smoothstep(0.08, 0.0, length((q - vec2(-0.52 + drift, 0.5)) * vec2(1.0, 1.4))) * 0.5;
	}

	// The bezel: metal lit from above, a bright bevel on its outer edge, a dark
	// lip at the glass, the accent line along its middle and a dark outline.
	float across = clamp(-edge / max(border, 1e-4), 0.0, 1.0);
	vec3 metal = frame_color.rgb * (0.7 + 0.55 * smoothstep(-0.9, 0.9, q.y));
	metal = mix(metal, frame_color.rgb * 1.9 + 0.12, smoothstep(0.3, 0.0, across) * smoothstep(-0.6, 0.9, q.y) * 0.6);
	metal = mix(metal, frame_color.rgb * 0.35, smoothstep(0.7, 1.0, across));
	float mid = smoothstep(0.02, 0.0, abs(edge + border * 0.5) - 0.01);
	vec3 housing = mix(metal, accent_color.rgb, mid * 0.85);
	housing = mix(housing, vec3(0.05, 0.03, 0.12), smoothstep(-px * 2.5, 0.0, edge));
	COLOR = vec4(mix(housing, scene, glass), shape);
}
