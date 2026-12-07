shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// The Kaleidoscope's glass marble in flight (scripts/weapons/kaleidoscope_marble.gd):
// a pale ice-glass ball with a twisted cat's-eye ribbon of colour inside it
// (in the ball's own space, so it tumbles with the spin), a rim that runs
// round the spectrum like light bent through glass, and a fixed glint.
uniform float glow = 1.0;

varying vec3 obj;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	obj = normalize(VERTEX);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.2);
	float around = atan(obj.z, obj.x);
	// The cat's-eye ribbon: a twisted band through the middle of the ball.
	float ribbon = smoothstep(0.32, 0.12, abs(obj.y - 0.45 * sin(around * 2.0)));
	vec3 eye = hue(around / TAU + obj.y * 0.25 + TIME * 0.4);
	vec3 glass = vec3(0.62, 0.86, 1.0) * (0.35 + 0.35 * facing);
	vec3 bent = hue(rim * 0.8 + around / TAU * 2.0 - TIME * 0.7);
	float glint = smoothstep(0.93, 0.985, dot(NORMAL, normalize(vec3(-0.45, 0.55, 0.7))));
	ALBEDO = (mix(glass, eye * 1.25, ribbon * 0.85) + bent * rim * 1.5 + vec3(glint)) * glow;
}
