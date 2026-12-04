shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.82;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float texture_mix : hint_range(0.0, 1.0) = 1.0;
uniform float gain : hint_range(0.0, 4.0) = 1.0;
uniform vec3 repeat_size = vec3(0.0);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 paint;
	if (repeat_size.x > 0.0) {
		vec3 weights = pow(abs(normalize(world_normal)), vec3(8.0));
		weights /= dot(weights, vec3(1.0));
		vec3 p = world_position / repeat_size;
		paint = texture(color_map, vec2(p.z, -p.y)).rgb * weights.x;
		paint += texture(color_map, p.xz).rgb * weights.y;
		paint += texture(color_map, vec2(p.x, -p.y)).rgb * weights.z;
	} else {
		paint = texture(color_map, UV).rgb;
	}
	ALBEDO = tint.rgb * mix(vec3(1.0), paint * gain, texture_mix);
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
