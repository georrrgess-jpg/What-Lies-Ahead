// Locker / Shop icon of an energy cell (CosmeticIcon): the glass tube between
// its caps, seen side on. Liquid light fills it up to a curved meniscus, with
// the cell's moving pattern (params.fx, cell_fx.gdshaderinc) in the liquid,
// rising bubbles, a cylinder's shading, glass reflections and the empty glass
// above the liquid. `clock` is the icon's animation time (0 = still).
shader_type canvas_item;

#include "res://art/shaders/cell_fx.gdshaderinc"

uniform int fx = 0;
uniform vec4 color_a : source_color = vec4(0.3, 0.95, 1.0, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Height over width of the rect.
uniform float aspect = 2.6;
uniform float clock = 0.0;
// The liquid's surface, from the bottom (0) to the top (1).
uniform float level = 0.8;

// Bubbles rising through the liquid (with a highlight each).
float bubbles(vec2 q, float t) {
	float acc = 0.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float x = fract(sin(fi * 37.1) * 91.7) * 1.3 - 0.65;
		float y = fract(fi * 0.237 + 0.1 + t * (0.08 + 0.03 * fract(fi * 0.61)));
		vec2 c = vec2(x + sin(t * 2.0 + fi) * 0.05, y * 2.0 - 1.0);
		float r = 0.09 + 0.07 * fract(fi * 0.73);
		vec2 d = (q - c) * vec2(1.0, aspect);
		float ring = smoothstep(r, r * 0.8, length(d)) - smoothstep(r * 0.75, r * 0.5, length(d)) * 0.7;
		float spot = smoothstep(r * 0.35, r * 0.1, length(d + vec2(r * 0.35, -r * 0.35)));
		acc += ring * 0.7 + spot;
	}
	return clamp(acc, 0.0, 1.0);
}

void fragment() {
	// x across the tube -1..1, y up -1..1.
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float round_x = sqrt(max(1.0 - q.x * q.x, 0.0));
	float slosh = clock > 0.0 ? sin(clock * 1.7) * 0.05 * q.x + sin(clock * 2.3 + q.x * 3.0) * 0.012 : 0.0;
	float surface = level * 2.0 - 1.0 + 0.06 * q.x * q.x + slosh;
	float px = max(fwidth(q.y), 1e-4);
	float liquid = smoothstep(surface + px, surface - px, q.y);

	// The liquid: glowing colour, brighter in the core, the pattern laid over it.
	vec3 a = color_a.rgb;
	vec3 glow = mix(a * 0.5, a, round_x) + pow(round_x, 8.0) * 0.3 * (a + 0.4);
	glow *= mix(1.15, 0.85, smoothstep(-1.0, 1.0, q.y));
	if (fx > 0) {
		vec2 span = vec2(1.0, aspect);
		vec2 pp = vec2(UV.x, 1.0 - UV.y) * span;
		vec4 o = cell_fx_over(fx, pp, span, clock, a, color_b.rgb);
		glow = mix(glow, o.rgb * (0.75 + 0.35 * round_x), clamp(o.a, 0.0, 1.0));
	} else {
		glow = mix(glow, mix(a, vec3(1.0), 0.6), bubbles(q, clock) * 0.6);
	}
	// The meniscus: a bright rim of light along the surface.
	float rim = smoothstep(0.05, 0.0, abs(q.y - surface)) * liquid;
	glow += rim * 0.5;

	// The empty glass above: dark, faintly tinted, with the far wall lit.
	vec3 empty = mix(vec3(0.05, 0.04, 0.12), a * 0.3, 0.35 + 0.35 * (1.0 - round_x));
	vec3 c = mix(empty, glow, liquid);
	// Cylinder edges darken, the glass catches a broad streak and a thin one.
	c *= 0.5 + 0.5 * pow(round_x, 0.6);
	float streak = smoothstep(0.17, 0.02, abs(q.x + 0.52)) * 0.6 + smoothstep(0.06, 0.0, abs(q.x - 0.64)) * 0.35;
	c = mix(c, vec3(1.0), streak * (0.6 + 0.4 * smoothstep(-1.0, 1.0, q.y)));
	// A soft reflection of the room crossing the glass.
	c += vec3(0.9, 0.95, 1.0) * smoothstep(0.05, 0.0, abs(q.y - 0.62 + q.x * 0.18)) * 0.14;
	COLOR = vec4(c, 1.0);
}
