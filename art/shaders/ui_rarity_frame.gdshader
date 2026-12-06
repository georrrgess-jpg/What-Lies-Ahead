shader_type canvas_item;
// The rarity art behind a cosmetic's picture (scripts/cosmetics/rarity_frame.gd):
// a backdrop gradient and a soft glow in the rarity colour, the rarity's
// motif, and its edge. One shared material per rarity; what differs per card
// comes in through the vertex colour of the drawn rect:
//   r  hover / focus (0-1): a stronger edge and glow
//   g  the picture's centre, as a fraction of the height
//   b  what is drawn: 0 a card, 0.5 the showcase backdrop (bigger motifs,
//      no edge), 1 the aura outside a card (drawn AURA px beyond it, behind it)
//   a  opacity
// Motifs: Common plain slate; Rare fine diagonal pinstripes and a silver
// edge; Epic twinkling sparkle points; Legendary a turning gold sunburst,
// gold corner filigree and a foil sweep every few seconds; Mastery cyan
// circuit chevrons; Mythic the red-gold flow with rising embers.
// `motion` 0 stops everything that moves (Reduce motion).

uniform int rarity = 0;
uniform vec3 tint : source_color = vec3(0.79, 0.78, 0.82);
uniform float motion = 1.0;

const float AURA = 14.0;
const float RADIUS = 9.0;
const vec3 NAVY = vec3(0.075, 0.06, 0.16);
const vec3 SLATE = vec3(0.17, 0.18, 0.23);
const vec3 GOLD = vec3(1.0, 0.76, 0.24);
const vec3 GOLD_LIGHT = vec3(1.0, 0.93, 0.62);
const vec3 RED = vec3(1.0, 0.16, 0.26);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Signed distance to a rounded box of half size `b` centred on 0.
float rbox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// A four-pointed sparkle around 0, `s` px across.
float sparkle(vec2 q, float s) {
	q /= s;
	float cr = 0.012 / (abs(q.x * q.y) + 0.004);
	return clamp(cr * exp(-dot(q, q) * 9.0), 0.0, 1.0);
}

// The Mythic flow at pixel p.
vec3 mythic(vec2 p, float t) {
	float flow = 0.5 + 0.5 * sin((p.x + p.y * 0.5) * 0.03 - t * 1.5);
	return mix(RED, GOLD, smoothstep(0.15, 0.85, flow));
}

// The motif's light at p (px in the card), `glow` the backdrop glow there.
vec3 motif(vec2 p, vec2 sz, vec2 centre, float t, float scale) {
	vec3 add = vec3(0.0);
	vec2 d = p - centre;
	if (rarity == 1) {
		float s = fract((p.x + p.y) / (6.0 * scale));
		add += tint * smoothstep(0.78, 0.9, s) * smoothstep(1.0, 0.92, s) * 0.16;
	} else if (rarity == 2) {
		float cell = 26.0 * scale;
		for (int k = 0; k < 2; k++) {
			vec2 o = vec2(float(k) * 0.5) * cell;
			vec2 id = floor((p + o) / cell);
			float h = hash(id + float(k) * 17.0);
			if (h > 0.45) {
				vec2 at = (id + 0.2 + 0.6 * vec2(hash(id + 3.7), hash(id + 9.1))) * cell - o;
				float tw = pow(0.5 + 0.5 * sin(t * 2.6 + h * 60.0), 5.0);
				tw = mix(0.55, tw, motion);
				add += mix(tint, vec3(1.0), 0.55) * sparkle(p - at, (7.0 + 6.0 * h) * scale) * tw * 0.9;
			}
		}
	} else if (rarity == 3) {
		float a = atan(d.y, d.x);
		float rays = smoothstep(0.35, 0.95, 0.5 + 0.5 * sin(a * 18.0 + t * 0.25));
		float fall = exp(-length(d) / (0.55 * max(sz.x, sz.y)));
		add += GOLD * rays * fall * 0.27;
	} else if (rarity == 4) {
		float c = 15.0 * scale;
		float v = fract((p.y + abs(p.x - sz.x * 0.5) * 0.7) / c + t * 0.25);
		add += tint * smoothstep(0.0, 0.08, v) * smoothstep(0.22, 0.1, v) * 0.2;
		vec2 id = floor(p / (11.0 * scale));
		vec2 f = fract(p / (11.0 * scale)) - 0.5;
		float node = step(0.86, hash(id)) * smoothstep(0.22, 0.1, length(f));
		add += tint * node * (0.35 + 0.35 * sin(t * 3.0 + hash(id + 2.0) * 30.0));
	} else if (rarity == 5) {
		for (int k = 0; k < 3; k++) {
			float cell = (16.0 + float(k) * 7.0) * scale;
			vec2 q = p + vec2(0.0, t * (22.0 + float(k) * 9.0) * scale);
			vec2 id = floor(q / cell);
			float h = hash(id + float(k) * 31.0);
			if (h > 0.55) {
				vec2 at = (id + 0.5 + 0.35 * vec2(sin(t + h * 20.0), hash(id + 5.0) - 0.5)) * cell;
				float e = smoothstep(2.6 * scale, 0.0, length(q - at));
				float flick = 0.6 + 0.4 * sin(t * 9.0 + h * 50.0);
				add += mix(GOLD, vec3(1.0, 0.95, 0.8), e) * e * flick * smoothstep(sz.y * 1.05, sz.y * 0.2, p.y);
			}
		}
	}
	return add;
}

// Gold corner filigree: a double bracket, a scroll and a diamond in each
// corner. q: px from the nearest corner along each edge.
float filigree(vec2 q) {
	float w = 0.8;
	float l1 = smoothstep(w + 0.7, w, abs(q.x - 6.0)) * step(q.y, 30.0) * step(5.3, q.y);
	l1 = max(l1, smoothstep(w + 0.7, w, abs(q.y - 6.0)) * step(q.x, 30.0) * step(5.3, q.x));
	float l2 = smoothstep(0.9, 0.4, abs(q.x - 9.5)) * step(q.y, 18.0) * step(9.0, q.y);
	l2 = max(l2, smoothstep(0.9, 0.4, abs(q.y - 9.5)) * step(q.x, 18.0) * step(9.0, q.x));
	float scroll = smoothstep(1.3, 0.6, abs(length(q - vec2(14.0, 14.0)) - 3.2)) * step(q.x + q.y, 30.0);
	vec2 dq = abs(q - vec2(31.0, 6.0));
	float gem = smoothstep(1.0, 0.0, dq.x + dq.y * 1.6 - 2.6);
	dq = abs(q - vec2(6.0, 31.0));
	gem = max(gem, smoothstep(1.0, 0.0, dq.y + dq.x * 1.6 - 2.6));
	return max(max(l1, l2 * 0.8), max(scroll, gem));
}

void fragment() {
	vec4 v = COLOR;
	float hover = v.r;
	float mode = v.b;
	float t = TIME * motion;
	vec2 sz = 1.0 / max(fwidth(UV), vec2(1e-5));
	vec2 p = UV * sz;
	vec3 col;
	float alpha = 1.0;
	if (mode > 0.75) {
		// The aura around the card, behind it.
		vec2 inner = sz - 2.0 * AURA;
		float dist = rbox(p - sz * 0.5, inner * 0.5, RADIUS);
		float strength = (rarity == 0 ? 0.0 : rarity == 1 ? 0.18 : rarity == 2 ? 0.45 : rarity == 3 ? 0.7 : rarity == 4 ? 0.45 : 0.8);
		strength += hover * 0.35;
		vec3 c = rarity == 5 ? mythic(p, t) : rarity == 3 ? mix(GOLD, GOLD_LIGHT, 0.3) : mix(tint, vec3(1.0), 0.15);
		if (rarity == 0)
			c = vec3(0.85, 0.85, 0.95);
		float pulse = rarity >= 2 ? 0.85 + 0.15 * sin(t * 2.0) : 1.0;
		float g = exp(-max(dist, 0.0) / 5.0) * step(-1.0, dist) * strength * pulse;
		COLOR = vec4(c, clamp(g, 0.0, 1.0) * v.a);
	} else {
		bool showcase = mode > 0.25;
		float scale = showcase ? 2.2 : 1.0;
		vec2 centre = vec2(sz.x * 0.5, sz.y * v.g);
		vec2 d = (p - centre) / vec2(sz.x * 0.62, sz.y * v.g * 1.25);
		// Backdrop: the rarity colour over navy, lighter at the top.
		float k = rarity == 0 ? 0.0 : rarity == 1 ? 0.24 : rarity == 2 ? 0.3 : rarity == 3 ? 0.24 : rarity == 4 ? 0.24 : 0.3;
		vec3 base = rarity == 0 ? SLATE : NAVY;
		vec3 hue = rarity == 5 ? mythic(p, t) : rarity == 3 ? GOLD * 0.85 : tint;
		vec3 top = mix(base, hue, k);
		vec3 bottom = mix(base * 0.7, hue, k * 0.35);
		col = mix(top, bottom, smoothstep(0.0, 1.0, UV.y));
		// The soft glow behind the picture.
		float glow_k = rarity == 0 ? 0.1 : rarity == 1 ? 0.3 : rarity == 2 ? 0.45 : rarity == 3 ? 0.55 : rarity == 4 ? 0.4 : 0.6;
		float glow = exp(-dot(d, d) * 2.2);
		col += mix(hue, vec3(1.0), 0.15) * glow * (glow_k + hover * 0.12);
		col += motif(p, sz, centre, t, scale) * (0.55 + 0.45 * glow);
		if (!showcase) {
			// A pedestal glow and contact shadow under the picture.
			vec2 e = (p - vec2(sz.x * 0.5, sz.y * v.g * 1.72)) / vec2(sz.x * 0.36, sz.y * 0.035);
			float ped = exp(-dot(e, e));
			col = mix(col, col * 0.45, ped * 0.55);
			col += mix(hue, vec3(1.0), 0.4) * exp(-dot(e * vec2(1.0, 0.5), e * vec2(1.0, 0.5)) * 0.7) * glow_k * 0.35;
			// Corner vignette.
			col *= 1.0 - 0.3 * smoothstep(0.55, 1.1, length((UV - 0.5) * vec2(1.6, 1.3)));
		} else {
			col *= 1.0 - 0.4 * smoothstep(0.35, 0.8, abs(UV.y - 0.5) * 1.5);
			col *= 1.0 - 0.25 * smoothstep(0.3, 0.75, abs(UV.x - 0.5));
		}
		if (rarity == 3) {
			// The foil sweep: a bright diagonal band crossing every 4.5 s.
			float s = (UV.x - UV.y * 0.45) * 1.4;
			float at = fract(TIME / 4.5) * 3.2 - 1.0;
			float band = exp(-pow((s - at) * 9.0, 2.0)) * motion;
			col += GOLD_LIGHT * band * (showcase ? 0.18 : 0.4);
		}
		if (!showcase) {
			float dist = rbox(p - sz * 0.5, sz * 0.5, RADIUS);
			alpha = clamp(0.5 - dist, 0.0, 1.0);
			// The edge: width and look per rarity, brighter on hover.
			float bw = rarity == 0 ? 1.5 : rarity == 3 || rarity == 5 ? 3.0 : 2.0;
			float edge = smoothstep(-bw - 1.0, -bw, dist);
			vec3 ec = tint;
			if (rarity == 0) {
				ec = vec3(0.45, 0.46, 0.55);
			} else if (rarity == 1) {
				ec = mix(vec3(0.62, 0.66, 0.78), vec3(0.97, 0.98, 1.0), smoothstep(0.7, 0.0, UV.y));
				ec = mix(ec, tint, 0.25);
			} else if (rarity == 3) {
				float bevel = smoothstep(-bw, -bw * 0.4, dist);
				ec = mix(GOLD_LIGHT, GOLD * 0.75, bevel * 0.6 + UV.y * 0.4);
			} else if (rarity == 5) {
				ec = mythic(p, t);
			}
			ec *= 0.85 + hover * 0.45;
			col = mix(col, ec, edge);
			// An inner line a few px in on Rare and above.
			if (rarity >= 1) {
				float inner = smoothstep(1.0, 0.0, abs(dist + bw + 3.5));
				col = mix(col, ec, inner * (rarity == 3 ? 0.5 : 0.25));
			}
			if (rarity == 3) {
				vec2 q = sz * 0.5 - abs(p - sz * 0.5);
				float f = filigree(q / clamp(min(sz.x, sz.y) / 150.0, 0.45, 1.0));
				vec3 fc = mix(GOLD_LIGHT, GOLD, smoothstep(0.0, 1.0, UV.y));
				col = mix(col, fc, f * 0.95);
			}
		}
	}
	if (mode <= 0.75)
		COLOR = vec4(col, alpha * v.a);
}
