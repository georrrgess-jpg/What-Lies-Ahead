shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// The Light Fantastic's mirror-ball specks: little dots of light thrown from
// the ball over the weapon and the hands, turning with it. Worn as a
// material_overlay (scripts/weapons/views/light_fantastic_view.gd), so any
// finish, glove or print underneath keeps them. `ball_inv` takes a world
// point into the ball's own space (it spins, so the specks sweep); a speck
// is brightest where a surface is turned toward the ball and fades with
// distance from it; surfaces turned away keep a share (FAR_SIDE): the specks
// are a show, not a light study, and the player looks down on the weapon
// from the side the ball does not light.
uniform mat4 ball_inv;
uniform float amount = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
// Speck cells from pole to pole (twice as many round the ball).
uniform float cells = 13.0;
// The ball's radius and how far its light carries (the ball's units).
uniform float ball_radius = 0.042;
uniform float carry = 0.75;

const float FAR_SIDE = 0.45;

varying vec3 ball_pos;
varying vec3 ball_normal;

void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	ball_pos = (ball_inv * world).xyz;
	ball_normal = (ball_inv * vec4((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz, 0.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float dist = length(ball_pos);
	vec3 d = ball_pos / max(dist, 0.0001);
	float facing = mix(FAR_SIDE, 1.0, smoothstep(-0.7, 0.45, dot(normalize(ball_normal), -d)));
	vec2 uv = vec2(atan(d.z, d.x) / 6.2831853 * cells * 2.0, asin(clamp(d.y, -1.0, 1.0)) / 3.1415927 * cells);
	vec2 cell = floor(uv);
	vec2 jitter = (vec2(hash(cell + 7.1), hash(cell + 3.7)) - 0.5) * 0.5;
	float spot = smoothstep(0.2, 0.09, length(fract(uv) - 0.5 - jitter));
	float lit = step(0.4, hash(cell)) * (0.55 + 0.45 * hash(cell + 1.3));
	float reach = smoothstep(carry, ball_radius * 2.0, dist) * step(ball_radius * 1.08, dist);
	ALBEDO = tint * (spot * lit * facing * reach * amount);
}
