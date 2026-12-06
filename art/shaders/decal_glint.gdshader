shader_type spatial;
// Sticker fill of an Epic emblem decal (params.shader on a decal item): the
// item's fill colour, lit like enamel, with a bright glint that sweeps across
// the sticker every couple of seconds (the Rarity Code: an Epic moves).
// Contract: scripts/player/weapon_cosmetics.gd (sticker_material).
uniform vec3 shell_color : source_color = vec3(1.0, 0.76, 0.24);
uniform vec3 trim_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float speed = 0.45;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	// The sticker spans about one unit: the glint crosses it, then rests.
	float x = (lp.y + lp.z * 0.6) - (mod(TIME * speed, 1.0) * 3.0 - 1.2);
	float glint = 1.0 - smoothstep(0.0, 0.09, abs(x));
	vec3 shine = mix(vec3(1.0), trim_color, 0.35);
	ALBEDO = shell_color;
	ROUGHNESS = 0.28;
	METALLIC = 0.25;
	EMISSION = shell_color * 0.25 + shine * glint * 1.4 + shell_color * fres * 0.2;
}
