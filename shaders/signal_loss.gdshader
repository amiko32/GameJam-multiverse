shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.0;
uniform float frame_step = 0.0;

float noise(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 39.0 + noise(frame_step) * 2.0);
	float gate = step(0.80, noise(band + frame_step * 5.0));
	float torn = strength * gate;
	float shift = (noise(band * 5.0 + frame_step * 2.0) - 0.5) * 0.14 * torn;
	float pixel = SCREEN_PIXEL_SIZE.x;
	uv.x = clamp(uv.x + round(shift / pixel) * pixel, pixel, 1.0 - pixel);
	vec3 col = texture(frame, uv).rgb;
	col.r = texture(frame, uv + vec2(pixel * 3.0 * torn, 0.0)).r;
	col.b = texture(frame, uv - vec2(pixel * 2.0 * torn, 0.0)).b;
	col *= 1.0 - 0.18 * torn;
	COLOR = vec4(col,1.0);
}
