shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// One of the Star Turn's six glass planets in the world (scripts/weapons/star_turn_body.gd):
// a bright glass body with its own markings, drawn in the ball's own space
// so they turn with its spin, a pale rim like light through glass and a
// fixed glint. Unshaded, so it reads the same with the glow effect off.
//   pattern 0  belts (the banded giant)      3  one bright equator line (the haloed world)
//           1  swirls of cloud (the ocean)   4  a polar cap and a belt (the jade world)
//           2  glowing cracks (the lava)     5  crater rims (the pearl)
// `fade` below 1 thins the body out with a screen-door pattern (near the camera).
uniform vec3 base : source_color = vec3(1.0, 0.76, 0.42);
uniform vec3 accent : source_color = vec3(0.78, 0.39, 0.18);
uniform int pattern = 0;
uniform float glow = 1.0;
uniform float fade = 1.0;

varying vec3 obj;

float band(float y, float centre, float width) {
	return smoothstep(width, width * 0.45, abs(y - centre));
}

float crater(vec3 p, vec3 at, float size) {
	return smoothstep(0.09, 0.02, abs(distance(p, normalize(at)) - size));
}

float marks(vec3 p) {
	float around = atan(p.z, p.x);
	if (pattern == 0) {
		return max(band(p.y, 0.38, 0.1), max(band(p.y, -0.2, 0.14), band(p.y, -0.64, 0.09)));
	}
	if (pattern == 1) {
		float a = smoothstep(0.13, 0.03, abs(p.y - 0.34 * sin(around * 2.0 + p.y * 3.0)));
		float b = smoothstep(0.09, 0.02, abs(p.y + 0.55 - 0.16 * sin(around * 3.0 + 1.0)));
		return max(a, b);
	}
	if (pattern == 2) {
		float web = abs(sin(p.x * 5.0 + sin(p.y * 4.0) * 1.6) * cos(p.z * 4.0 + p.x * 2.0));
		return smoothstep(0.1, 0.0, web);
	}
	if (pattern == 3) {
		return band(p.y, 0.0, 0.07);
	}
	if (pattern == 4) {
		return max(smoothstep(0.6, 0.72, p.y), band(p.y, -0.22, 0.08) * 0.6);
	}
	float m = crater(p, vec3(0.3, 0.3, 0.9), 0.3);
	m = max(m, crater(p, vec3(-0.6, -0.5, 0.6), 0.22));
	m = max(m, crater(p, vec3(0.8, -0.56, 0.2), 0.2));
	m = max(m, crater(p, vec3(-0.2, 0.84, -0.5), 0.26));
	m = max(m, crater(p, vec3(-0.9, 0.2, -0.4), 0.2));
	return max(m, crater(p, vec3(0.4, -0.3, -0.87), 0.28));
}

void vertex() {
	obj = normalize(VERTEX);
}

void fragment() {
	if (fade < 0.999) {
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (fade <= grain) {
			discard;
		}
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.4);
	float m = marks(obj);
	vec3 body = mix(base, accent, m) * (0.62 + 0.38 * facing);
	// The lava's cracks glow on a dark crust.
	if (pattern == 2) {
		body = base * (0.6 + 0.4 * facing) + accent * m * 1.6;
	}
	float glint = smoothstep(0.93, 0.985, dot(NORMAL, normalize(vec3(-0.45, 0.55, 0.7))));
	ALBEDO = (body + mix(base, vec3(1.0), 0.6) * rim * 0.7 + vec3(glint) * 0.8) * glow;
}
