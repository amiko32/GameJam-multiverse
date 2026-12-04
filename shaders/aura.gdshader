shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.35, 0.9, 0.78, 1.0);
uniform float power = 0.48;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float halo = exp(-radius * radius * 7.5) * (1.0 - smoothstep(0.40, 1.0, radius));
	float rays = exp(-abs(p.x) * 42.0 - abs(p.y) * 6.0);
	rays += exp(-abs(p.y) * 42.0 - abs(p.x) * 6.0);
	float breath = 0.87 + sin(TIME * 2.2 + p.x * 4.0) * 0.13;
	ALBEDO = tint.rgb;
	ALPHA = (halo * 0.83 + rays * 0.16) * power * breath;
}
