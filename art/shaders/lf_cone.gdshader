shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// A little cone of light out of one of the Light Fantastic's lamps while it
// is inspected (scripts/weapons/views/light_fantastic_view.gd): brightest at
// the lens, fading along its length (the cone mesh runs along its local Y,
// `length` long) and soft at its edges.
uniform vec4 color : source_color = vec4(1.0);
uniform float length = 0.3;

varying float along;

void vertex() {
	along = clamp(VERTEX.y / length + 0.5, 0.0, 1.0);
}

void fragment() {
	float body = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.3);
	float fade = pow(1.0 - along, 1.5);
	ALBEDO = color.rgb * (body * fade * color.a);
}
