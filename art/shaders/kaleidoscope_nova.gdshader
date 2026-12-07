shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The Kaleidoscope's nova (scripts/weapons/kaleidoscope_nova.gd): a stained-
// glass mandala folded into `segments` mirrored wedges, cells of colour
// round the spectrum between bright leading lines, a rim ring at the edge.
// UV 0-1 across the mesh (a floor plane, or a camera-facing quad when
// `billboard` is on). `progress` (0-1 over the nova's life) hollows the
// middle and fades it out, `spin` turns the pattern and `strength` dims it
// (the flashes setting). Additive, so it lights what it lies on without
// covering it.
uniform float progress = 0.0;
uniform float spin = 0.0;
uniform float strength = 1.0;
uniform float segments = 12.0;
uniform bool billboard = false;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	if (billboard) {
		mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		mat4 size = mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * face * size;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float wedge = TAU / segments;
	float a = mod(atan(p.y, p.x) + spin, wedge);
	a = abs(a - wedge * 0.5);
	// Folded point: x out along the wedge's middle, y across it.
	vec2 q = vec2(cos(a), sin(a)) * r;
	// Cells: rings of facets, split across each wedge by a diagonal.
	float band = floor(q.x * 5.0);
	float cut = q.y - (fract(q.x * 5.0) - 0.5) * 0.18 - 0.07;
	float cell = band * 2.0 + step(0.0, cut);
	float fx = fract(q.x * 5.0);
	float edge = max(smoothstep(0.09, 0.0, min(fx, 1.0 - fx)), smoothstep(0.022, 0.0, abs(cut)));
	// The mirror line down each wedge.
	edge = max(edge, smoothstep(0.02, 0.0, q.y) * step(0.15, r));
	vec3 tint = hue(cell * 0.13 + r * 0.35 - progress * 0.6 + spin * 0.05);
	float fill = 0.42 + 0.22 * sin(cell * 2.3 + progress * 9.0);
	// The rim ring and a thinner inner ring.
	float rim = exp(-pow((r - 0.93) / 0.045, 2.0));
	float inner = exp(-pow((r - 0.6) / 0.02, 2.0)) * 0.6;
	// The middle empties as the nova runs out; the whole thing fades.
	float hole = smoothstep(progress * 0.85 - 0.12, progress * 0.85, r);
	float life = pow(1.0 - progress, 1.4);
	vec3 col = tint * fill + mix(tint, vec3(1.0), 0.55) * edge * 0.9 + mix(tint, vec3(1.0), 0.4) * (rim + inner);
	float soft = smoothstep(1.0, 0.9, r);
	ALBEDO = col * hole * life * soft * strength;
}
