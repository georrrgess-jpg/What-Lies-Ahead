shader_type canvas_item;
// The lettering of an Epic or Legendary title (scripts/cosmetics/rarity_fx.gd,
// RarityFx.dress_title; the Rarity Code): a glint that sweeps across the
// letters every few seconds. Legendary also turns the letters to gold foil.
// Dark pixels (the outline and shadow) keep their colour.
uniform vec3 shine : source_color = vec3(1.0, 0.98, 0.9);
// 1 turns the lettering to gold foil (Legendary).
uniform float foil = 0.0;
uniform vec3 gold : source_color = vec3(1.0, 0.8, 0.32);
// 1 holds the glint still (Settings "Reduce motion").
uniform float still = 0.0;

void fragment() {
	vec2 px = FRAGCOORD.xy;
	float lum = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
	float letter = smoothstep(0.22, 0.32, lum);
	vec3 col = COLOR.rgb;
	if (foil > 0.5) {
		float ripple = 0.85 + 0.15 * sin(px.y * 0.35 + px.x * 0.05);
		col = mix(col, gold * ripple, 0.85);
	}
	float t = still > 0.5 ? 0.6 : TIME;
	float glint = exp(-pow(fract((px.x - px.y * 0.4) * 0.0018 - t * 0.28) * 7.0 - 3.5, 2.0) * 3.0);
	col = mix(col, shine, glint * 0.85);
	COLOR.rgb = mix(COLOR.rgb, col, letter);
}
