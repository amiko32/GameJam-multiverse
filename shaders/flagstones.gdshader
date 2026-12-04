shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float gain = 1.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// A cut-stone border contains the large pavers under the central aisle.
	float aisle_edge = abs(world_position.x) - 3.15;
	bool in_aisle = aisle_edge < 0.0;
	vec2 period = in_aisle ? vec2(2.10, 1.38) : vec2(2.82, 1.08);
	vec2 p = vec2(in_aisle ? world_position.x + 3.15 : aisle_edge, world_position.z) / period;
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 course = floor(p);
	// Integer arithmetic keeps the same stone underfoot when the camera moves.
	float sample_id = mod(dot(course, vec2(7.0, 3.0)) + mod(row, 3.0) * 5.0, 16.0);
	vec2 tile = vec2(mod(sample_id, 4.0), floor(sample_id / 4.0));
	vec2 flip = vec2(mod(course.x + course.y, 2.0) == 0.0 ? -1.0 : 1.0, 1.0);
	vec2 face = (fract(p) - 0.5) * flip * 0.988 + 0.5;
	vec2 uv = (tile + face) * 0.25;
	vec2 deriv_x = dFdx(world_position.xz) / period;
	vec2 deriv_y = dFdy(world_position.xz) / period;
	float x_sign = !in_aisle && world_position.x < 0.0 ? -1.0 : 1.0;
	vec2 uv_scale = vec2(x_sign, 1.0) * flip * 0.247;
	vec3 stone = textureGrad(slate, uv, deriv_x * uv_scale, deriv_y * uv_scale).rgb;
	stone *= 0.92 + sample_id * 0.010;
	float distance_to_band = abs(aisle_edge);
	float aa = max(fwidth(world_position.x), 0.003);
	float band = 1.0 - smoothstep(0.10 - aa, 0.10 + aa, distance_to_band);
	float inlay = 1.0 - smoothstep(0.019 - aa * 0.5, 0.019 + aa * 0.5, abs(distance_to_band - 0.105));
	vec3 slate_border = stone * vec3(0.68, 0.77, 0.84);
	ALBEDO = mix(mix(stone, slate_border, band) * tint.rgb * gain, vec3(0.16, 0.115, 0.066), inlay);
	METALLIC = 0.22 * inlay;
	ROUGHNESS = mix(0.92, 0.64, inlay);
}
